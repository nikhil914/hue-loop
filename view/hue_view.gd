class_name HueView
extends Control
## Draws the board, conveyor, tray and lanes, and forwards taps to HueGame.

signal finished(won: bool, stars: int, text: String)

const RING_PAD_CELLS: float = 1.6
const BOARD_SHARE: float = 0.6
const ROLLER_FRONT: float = 140.0
const ROLLER_BACK: float = 100.0
const LANE_SHOW: int = 4
const POP_TIME: float = 0.3
const END_DELAY: float = 0.6

var game: HueGame
var colors: PackedColorArray
var pin_color: Color
var step_seconds: float = 0.07

var _acc: float = 0.0
var _cell: float = 40.0
var _origin: Vector2 = Vector2.ZERO
var _belt_off: float = 40.0
var _tray_rects: Array[Rect2] = []
var _lane_rects: Array[Rect2] = []
var _pops: Array[Dictionary] = []
var _ended: bool = false
var _end_timer: float = 0.0


func setup(level: HueLevel, set: HueLevelSet) -> void:
	game = HueGame.new(level, set.letters)
	colors = set.colors
	pin_color = set.pin_color
	step_seconds = set.step_seconds
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	var b: HueBoard = game.board
	var board_h: float = size.y * BOARD_SHARE
	_cell = minf(size.x / (b.w + RING_PAD_CELLS * 2.0), board_h / (b.h + RING_PAD_CELLS * 2.0))
	_belt_off = _cell * 0.85
	var bw: float = _cell * b.w
	_origin = Vector2((size.x - bw) * 0.5, _cell * RING_PAD_CELLS)
	var below: float = _origin.y + _cell * (b.h + RING_PAD_CELLS)
	var slot: float = minf(ROLLER_FRONT, (size.x - Ui.GAP * (game.tray_size + 1)) / game.tray_size)
	_tray_rects.clear()
	var tray_w: float = slot * game.tray_size + Ui.GAP * (game.tray_size - 1)
	for i: int in game.tray_size:
		_tray_rects.append(Rect2(Vector2((size.x - tray_w) * 0.5 + i * (slot + Ui.GAP), below + 70.0), Vector2(slot, slot)))
	_lane_rects.clear()
	var lane_w: float = size.x / game.lanes.size()
	var lane_top: float = below + 70.0 + slot + 110.0
	for i: int in game.lanes.size():
		_lane_rects.append(Rect2(Vector2(lane_w * i + (lane_w - ROLLER_FRONT) * 0.5, lane_top), Vector2(ROLLER_FRONT, ROLLER_FRONT)))
	queue_redraw()


func _process(delta: float) -> void:
	if _ended:
		_end_timer -= delta
		if _end_timer <= 0.0 and _end_timer > -1.0:
			_end_timer = -2.0
			var won: bool = game.state == HueGame.State.WON
			finished.emit(won, game.stars(), "Tray peaked at %d of %d." % [game.most_in_tray, game.tray_size] if won else "The tray overflowed.")
		return
	if not game.belt.is_empty():
		_acc += delta
		while _acc >= step_seconds:
			_acc -= step_seconds
			game.step()
			_collect_hits()
			if game.state != HueGame.State.PLAYING:
				break
	else:
		_acc = 0.0
	for p: Dictionary in _pops:
		p["t"] = float(p["t"]) - delta
	_pops = _pops.filter(func(p: Dictionary) -> bool: return float(p["t"]) > 0.0)
	if game.state != HueGame.State.PLAYING:
		_ended = true
		_end_timer = END_DELAY
	queue_redraw()


func _collect_hits() -> void:
	for c: Vector2i in game.hits:
		_pops.append({"cell": c, "t": POP_TIME})
	if not game.hits.is_empty():
		Sfx.play("good")


func _gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or game.state != HueGame.State.PLAYING:
		return
	for i: int in _tray_rects.size():
		if i < game.tray.size() and _tray_rects[i].grow(Ui.GAP * 0.5).has_point(mb.position):
			_launched(game.launch_tray(i))
			return
	for i: int in _lane_rects.size():
		if _lane_rects[i].grow(Ui.GAP).has_point(mb.position) and not game.lanes[i].is_empty():
			_launched(game.launch_lane(i))
			return


func _launched(ok: bool) -> void:
	if ok:
		Sfx.play("tap")
		Sfx.buzz()
		_collect_hits()
		_acc = 0.0
	else:
		Sfx.play("bad")
	queue_redraw()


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


func _draw() -> void:
	var b: HueBoard = game.board
	var font: Font = get_theme_default_font()
	var board_rect: Rect2 = Rect2(_origin, Vector2(b.w, b.h) * _cell)
	var ring: Rect2 = board_rect.grow(_belt_off)
	draw_style_box(Ui.box(Ui.PANEL, int(_belt_off)), ring.grow(_cell * 0.55))
	draw_rect(ring, Ui.PANEL_HI, false, _cell * 0.18)
	draw_rect(board_rect.grow(_cell * 0.1), Ui.BG)
	for y: int in b.h:
		for x: int in b.w:
			var v: int = b.at(Vector2i(x, y))
			var r: Rect2 = Rect2(_origin + Vector2(x, y) * _cell, Vector2(_cell, _cell)).grow(-_cell * 0.06)
			if v >= 0:
				draw_rect(r, colors[v])
			elif v == HueBoard.PIN:
				draw_rect(r, pin_color)
				draw_circle(r.get_center(), _cell * 0.16, Ui.BG)
	for p: Dictionary in _pops:
		var k: float = float(p["t"]) / POP_TIME
		var c: Vector2i = p["cell"]
		var center: Vector2 = _origin + (Vector2(c) + Vector2(0.5, 0.5)) * _cell
		draw_circle(center, _cell * (0.9 - 0.5 * k), Color(1, 1, 1, 0.5 * k))
	var frac: float = clampf(_acc / step_seconds, 0.0, 1.0)
	for r: HueGame.Roller in game.belt:
		var at: Vector2 = stop_point(r.stop).lerp(stop_point(r.stop + 1), frac)
		var c: Vector2i = b.first_visible(r.stop)
		if c.x >= 0 and r.charge > 0:
			var target: Vector2 = _origin + (Vector2(c) + Vector2(0.5, 0.5)) * _cell
			draw_line(stop_point(r.stop), target, Color(colors[r.colour], 0.25), _cell * 0.2)
		_draw_roller(font, at, _cell * 0.62, r)
	if not _tray_rects.is_empty():
		draw_string(font, Vector2(0, _tray_rects[0].position.y - 22.0), "%d tiles left   Belt %d/%d   Tray" % [b.tiles_left(), game.belt.size(), game.belt_size], HORIZONTAL_ALIGNMENT_CENTER, size.x, Ui.FONT_SMALL, Ui.MUTED)
	for i: int in _tray_rects.size():
		var tr: Rect2 = _tray_rects[i]
		draw_style_box(Ui.box(Ui.PANEL, 24), tr)
		if i < game.tray.size():
			_draw_roller(font, tr.get_center(), tr.size.x * 0.42, game.tray[i])
	if not _lane_rects.is_empty():
		draw_string(font, Vector2(0, _lane_rects[0].position.y - 30.0), "Tap a roller to send it round", HORIZONTAL_ALIGNMENT_CENTER, size.x, Ui.FONT_SMALL, Ui.MUTED)
	for i: int in _lane_rects.size():
		var lane: Array = game.lanes[i]
		var base: Rect2 = _lane_rects[i]
		for k: int in range(mini(LANE_SHOW, lane.size()) - 1, -1, -1):
			var rad: float = (ROLLER_FRONT if k == 0 else ROLLER_BACK) * 0.5
			var center: Vector2 = base.get_center() + Vector2(0, k * ROLLER_BACK * 0.95 + (0.0 if k == 0 else ROLLER_FRONT * 0.1))
			_draw_roller(font, center, rad, lane[k], 1.0 if k == 0 else 0.55)
		if lane.size() > LANE_SHOW:
			draw_string(font, base.position + Vector2(-20, base.size.y + ROLLER_BACK * LANE_SHOW), "+%d" % (lane.size() - LANE_SHOW), HORIZONTAL_ALIGNMENT_CENTER, base.size.x + 40, Ui.FONT_SMALL, Ui.MUTED)


func _draw_roller(font: Font, center: Vector2, radius: float, r: HueGame.Roller, alpha: float = 1.0) -> void:
	var col: Color = colors[r.colour]
	draw_circle(center, radius, Color(Ui.BG, alpha))
	draw_circle(center, radius * 0.88, Color(col, alpha))
	var fs: int = int(radius * 0.9)
	draw_string(font, center + Vector2(-radius, fs * 0.35), str(r.charge), HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, fs, Color(Ui.BG, alpha))
