class_name HueStage2D
extends HueStage
## Flat board: the canvas, the belt with its riding rollers, aim lines and effects.
## Used for the Simple board setting and as the fallback on weak phones.

const RING_PAD_CELLS: float = 1.35
const WIPE_TIME: float = 0.28
const PIN_TIME: float = 0.35
const STAMP_TIME: float = 1.2
const MAX_PARTICLES: int = 120

var stamp_text: String = ""

var _cell: float = 40.0
var _origin: Vector2 = Vector2.ZERO
var _belt_off: float = 40.0
var _wipes: Array[Dictionary] = []
var _pins: Array[Dictionary] = []
var _parts: Array[Dictionary] = []
var _tread: float = 0.0
var _stamp: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = 7
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	if game == null:
		return
	var b: HueBoard = game.board
	_cell = minf(size.x / (b.w + RING_PAD_CELLS * 2.0), size.y / (b.h + RING_PAD_CELLS * 2.0))
	_belt_off = _cell * 0.78
	_origin = (size - Vector2(b.w, b.h) * _cell) * 0.5
	queue_redraw()


func cell_rect(c: Vector2i) -> Rect2:
	return Rect2(_origin + Vector2(c) * _cell, Vector2(_cell, _cell))


func cell_center(c: Vector2i) -> Vector2:
	return _origin + (Vector2(c) + Vector2(0.5, 0.5)) * _cell


func is_busy() -> bool:
	return not (_wipes.is_empty() and _pins.is_empty() and _parts.is_empty()) or _stamp > 0.0


func reset_game(g: HueGame) -> void:
	game = g
	_layout()


func stop_point(stop: int) -> Vector2:
	var b: HueBoard = game.board
	var s: int = posmod(stop, b.stop_count())
	if s < b.w:
		return _origin + Vector2((s + 0.5) * _cell, b.h * _cell + _belt_off)
	if s < b.w + b.h:
		return _origin + Vector2(b.w * _cell + _belt_off, (b.h - 1 - (s - b.w) + 0.5) * _cell)
	if s < 2 * b.w + b.h:
		return _origin + Vector2((b.w - 1 - (s - b.w - b.h) + 0.5) * _cell, -_belt_off)
	return _origin + Vector2(-_belt_off, (s - 2 * b.w - b.h + 0.5) * _cell)


## True when the stop sits on the left or right side, so rollers there stand upright.
func stop_upright(stop: int) -> bool:
	var b: HueBoard = game.board
	var s: int = posmod(stop, b.stop_count())
	return (s >= b.w and s < b.w + b.h) or s >= 2 * b.w + b.h


func add_wipe(c: Vector2i, colour: int) -> void:
	_wipes.append({"cell": c, "colour": colour, "t": WIPE_TIME})
	if reduce_motion:
		return
	var col: Color = colors[colour]
	for k: int in 7:
		if _parts.size() >= MAX_PARTICLES:
			break
		var a: float = _rng.randf() * TAU
		var sp: float = _cell * _rng.randf_range(2.0, 4.5)
		_parts.append({"p": cell_center(c), "v": Vector2(cos(a), sin(a)) * sp, "c": col, "t": 0.45, "r": _cell * _rng.randf_range(0.07, 0.14)})


func add_pin_pop(c: Vector2i) -> void:
	_pins.append({"cell": c, "t": PIN_TIME})


func win_burst(text: String) -> void:
	stamp_text = text
	_stamp = STAMP_TIME
	if reduce_motion:
		return
	var center: Vector2 = _origin + Vector2(game.board.w, game.board.h) * _cell * 0.5
	for k: int in 60:
		if _parts.size() >= MAX_PARTICLES:
			break
		var a: float = _rng.randf() * TAU
		var sp: float = _cell * _rng.randf_range(3.0, 9.0)
		var col: Color = colors[_rng.randi_range(0, colors.size() - 1)]
		_parts.append({"p": center, "v": Vector2(cos(a), sin(a)) * sp, "c": col, "t": _rng.randf_range(0.6, 1.1), "r": _cell * _rng.randf_range(0.08, 0.16)})


func _process(delta: float) -> void:
	if game == null:
		return
	if not reduce_motion and not game.belt.is_empty() and game.state == HueGame.State.PLAYING:
		_tread = frac
	for w: Dictionary in _wipes:
		w["t"] = float(w["t"]) - delta
	_wipes = _wipes.filter(func(w: Dictionary) -> bool: return float(w["t"]) > 0.0)
	for p: Dictionary in _pins:
		p["t"] = float(p["t"]) - delta
	_pins = _pins.filter(func(p: Dictionary) -> bool: return float(p["t"]) > 0.0)
	for p: Dictionary in _parts:
		p["t"] = float(p["t"]) - delta
		var v: Vector2 = p["v"]
		p["p"] = (p["p"] as Vector2) + v * delta
		p["v"] = v * (1.0 - 3.0 * delta) + Vector2(0, _cell * 6.0 * delta)
	_parts = _parts.filter(func(p: Dictionary) -> bool: return float(p["t"]) > 0.0)
	_stamp = maxf(0.0, _stamp - delta)
	queue_redraw()


func _draw() -> void:
	if game == null:
		return
	var b: HueBoard = game.board
	var font: Font = get_theme_default_font()
	var board_rect: Rect2 = Rect2(_origin, Vector2(b.w, b.h) * _cell)
	var ring: Rect2 = board_rect.grow(_belt_off)
	var frame: StyleBoxFlat = Ui.box(Color("#1d212d"), int(_belt_off * 1.1))
	frame.border_color = Ui.LINE
	frame.set_border_width_all(3)
	draw_style_box(frame, ring.grow(_cell * 0.5))
	_draw_treads(ring)
	draw_style_box(Ui.box(Color("#2a3042"), int(_cell * 0.3)), board_rect.grow(_cell * 0.22))
	var gap: float = _cell * 0.06
	var rad: int = int(_cell * 0.18)
	for y: int in b.h:
		for x: int in b.w:
			var cell: Vector2i = Vector2i(x, y)
			var v: int = b.at(cell)
			var r: Rect2 = Rect2(_origin + Vector2(x, y) * _cell, Vector2(_cell, _cell)).grow(-gap)
			if v >= 0:
				_draw_tile(r, colors[v], rad)
				if symbols_on_tiles:
					HueArt.draw_symbol(self, v, r.get_center(), _cell * 0.18, HueArt.ink_for(colors[v]))
			elif v == HueBoard.PIN:
				_draw_tile(r, pin_color, rad)
				draw_circle(r.get_center(), _cell * 0.17, pin_color.darkened(0.45))
				draw_circle(r.get_center() - Vector2(_cell, _cell) * 0.04, _cell * 0.07, pin_color.lightened(0.35))
			else:
				draw_circle(r.get_center(), _cell * 0.035, Color(Ui.LINE, 0.7))
	for w: Dictionary in _wipes:
		var k: float = float(w["t"]) / WIPE_TIME
		var c: Vector2i = w["cell"]
		var r: Rect2 = Rect2(_origin + Vector2(c) * _cell, Vector2(_cell, _cell)).grow(-gap)
		var sc: float = k if not reduce_motion else 1.0
		var col: Color = colors[int(w["colour"])]
		_draw_tile(Rect2(r.get_center() - r.size * 0.5 * sc, r.size * sc), Color(col, k), rad)
	for p: Dictionary in _pins:
		var k: float = float(p["t"]) / PIN_TIME
		var c: Vector2i = p["cell"]
		var center: Vector2 = cell_center(c)
		draw_arc(center, _cell * (0.5 + (0.0 if reduce_motion else 0.4 * (1.0 - k))), 0.0, TAU, 24, Color(pin_color.lightened(0.3), k), _cell * 0.08, true)
	if aim_lines:
		for r: HueGame.Roller in game.belt:
			var t: Vector2i = b.first_visible(r.stop)
			if r.charge > 0 and t.x >= 0 and b.at(t) == r.colour:
				draw_line(stop_point(r.stop), cell_center(t), Color(colors[r.colour], 0.45), _cell * 0.14, true)
				draw_arc(cell_center(t), _cell * 0.5, 0.0, TAU, 20, Color(colors[r.colour], 0.9), _cell * 0.07, true)
	var arrow: Vector2 = stop_point(0) + Vector2(-_cell * 0.95, 0)
	draw_colored_polygon(PackedVector2Array([arrow + Vector2(-_cell * 0.22, -_cell * 0.26), arrow + Vector2(_cell * 0.22, 0), arrow + Vector2(-_cell * 0.22, _cell * 0.26)]), Ui.MUTED)
	for r: HueGame.Roller in game.belt:
		var at: Vector2 = stop_point(r.stop).lerp(stop_point(r.stop + 1), frac if game.state == HueGame.State.PLAYING else 0.0)
		var sz: Vector2 = Vector2(_cell * 0.95, _cell * 0.6)
		if stop_upright(r.stop):
			sz = Vector2(sz.y, sz.x)
		var fade: float = 1.0
		if r.charge <= 0:
			fade = clampf(1.0 - float(r.travelled) / float(b.stop_count()), 0.3, 1.0)
		HueArt.draw_roller(self, font, at, sz, r.colour, colors[r.colour], r.charge, fade, false)
	for p: Dictionary in _parts:
		draw_circle(p["p"], float(p["r"]), Color(p["c"], clampf(float(p["t"]) * 2.5, 0.0, 1.0)))
	if _stamp > 0.0 and stamp_text != "":
		var k: float = _stamp / STAMP_TIME
		var fs: int = int(minf(board_rect.size.x / 7.0, Ui.FONT_HUGE))
		var grow: float = 1.0 if reduce_motion else 1.0 + 0.15 * clampf((k - 0.8) * 5.0, 0.0, 1.0)
		fs = int(fs * grow)
		var center: Vector2 = board_rect.get_center()
		var plate: Rect2 = Rect2(center - Vector2(board_rect.size.x * 0.45, fs * 0.8), Vector2(board_rect.size.x * 0.9, fs * 1.6))
		draw_style_box(Ui.box(Color(Ui.BG, 0.85 * minf(1.0, k * 3.0)), Ui.RADIUS), plate)
		draw_string(font, Vector2(plate.position.x, center.y + fs * 0.35), stamp_text, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, fs, Color(Ui.GOOD, minf(1.0, k * 3.0)))


func _draw_tile(r: Rect2, col: Color, rad: int) -> void:
	draw_style_box(Ui.box(col, rad), r)
	draw_rect(Rect2(r.position + Vector2(r.size.x * 0.15, r.size.y * 0.1), Vector2(r.size.x * 0.7, r.size.y * 0.1)), Color(1, 1, 1, 0.22 * col.a))


func _draw_treads(ring: Rect2) -> void:
	var n: int = game.board.stop_count()
	var col: Color = Color(Ui.LINE, 0.9)
	for s: int in n:
		var u: float = s + 0.5 + _tread
		var si: int = floori(u)
		var a: Vector2 = stop_point(si).lerp(stop_point(si + 1), u - si)
		if not ring.grow(_cell * 0.2).has_point(a):
			continue
		var upright: bool = stop_upright(si)
		var d: Vector2 = Vector2(_cell * 0.06, _cell * 0.28) if not upright else Vector2(_cell * 0.28, _cell * 0.06)
		draw_rect(Rect2(a - d, d * 2.0), col)
