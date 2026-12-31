class_name LevelMap
extends Control
## Winding path that climbs from the first picture. One button per level and a banner per pack.

const NODE: float = 196.0
const STEP: float = 222.0
const BANNER: float = 230.0
const EDGE: float = 60.0
const SWING: float = 0.29

var _stops: Array[Stop] = []
var _banners: Array[Control] = []
## From the bottom: y of every stop and banner.
var _stop_y: PackedFloat32Array = PackedFloat32Array()
var _banner_y: PackedFloat32Array = PackedFloat32Array()
var _reached: int = 0
var _tall: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_place)


func add_banner(c: Control) -> void:
	_banner_y.append(_tall + BANNER * 0.5)
	_tall += BANNER
	_banners.append(c)
	add_child(c)
	_grow()


func add_stop(s: Stop) -> void:
	_stop_y.append(_tall + STEP * 0.5)
	_tall += STEP
	_stops.append(s)
	if s.kind != Stop.Kind.LOCKED:
		_reached = _stops.size() - 1
	add_child(s)
	_grow()


func stop(i: int) -> Stop:
	return _stops[i]


func _grow() -> void:
	custom_minimum_size = Vector2(0, _tall + EDGE * 2.0)


func _at(i: int) -> Vector2:
	return Vector2(size.x * (0.5 + SWING * sin(i * 0.92)), size.y - EDGE - _stop_y[i])


func _place() -> void:
	for i: int in _stops.size():
		_stops[i].size = Vector2(NODE, NODE)
		_stops[i].position = _at(i) - _stops[i].size * 0.5
	for i: int in _banners.size():
		_banners[i].size = Vector2(size.x, BANNER - 60.0)
		_banners[i].position = Vector2(0, size.y - EDGE - _banner_y[i] - _banners[i].size.y * 0.5)
	queue_redraw()


func _draw() -> void:
	for i: int in _stops.size() - 1:
		var a: Vector2 = _at(i)
		var b: Vector2 = _at(i + 1)
		var walked: bool = i < _reached
		var n: int = maxi(3, int(a.distance_to(b) / 46.0))
		for k: int in range(1, n):
			var p: Vector2 = a.lerp(b, float(k) / n)
			draw_circle(p + Vector2(0, 5), 15.0, Color(Ui.INK, 0.4), true, -1.0, true)
			draw_circle(p, 15.0, Ui.GOLD if walked else Color(Ui.LINE, 0.7), true, -1.0, true)


class Stop:
	extends Button
	## One level on the path.
	enum Kind { LOCKED, OPEN, CURRENT, CLEARED }

	var kind: Kind = Kind.LOCKED
	var number: int = 1
	var stars: int = 0
	var tag: String = ""
	var still: bool = false
	var _t: float = 0.0

	func _init() -> void:
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	func _process(delta: float) -> void:
		if kind == Kind.CURRENT and not still:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var sunk: bool = get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
		var faces: Array[Color] = [Ui.PANEL_LOW, Color("#2f8fff"), Ui.GO, Ui.PANEL_HI]
		var face: Color = faces[kind]
		var box: Rect2 = Rect2(Vector2(10, 4), size - Vector2(20, 24))
		if kind == Kind.CURRENT:
			var k: float = 0.5 + 0.5 * sin(_t * 3.4)
			draw_style_box(Ui.scratch(Color(1, 1, 1, 0.16 + 0.16 * k), 70), box.grow(8.0 + 12.0 * k))
		if has_focus():
			draw_style_box(Ui.scratch(Color(1, 1, 1, 0.85), 60), box.grow(7.0))
		draw_style_box(Ui.scratch(face.darkened(0.45), 52), Rect2(box.position, box.size + Vector2(0, 14)))
		if sunk:
			box.position.y += 11.0
		draw_style_box(Ui.scratch(face, 52), box)
		if kind != Kind.LOCKED:
			draw_style_box(Ui.scratch(Color(1, 1, 1, 0.13), 44), Rect2(box.position + Vector2(8, 6), Vector2(box.size.x - 16, box.size.y * 0.42)))
		var mid: Vector2 = box.get_center()
		var f: Font = Ui.font(700)
		match kind:
			Kind.LOCKED:
				IconButton.draw_icon(self, "lock", mid + Vector2(0, -14), 34.0, Color(Ui.MUTED, 0.75), 8.0)
				draw_string(f, Vector2(0, mid.y + 66), str(number), HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, Color(Ui.MUTED, 0.85))
			Kind.CLEARED:
				pass
			_:
				draw_string_outline(f, Vector2(0, mid.y + 32), str(number), HORIZONTAL_ALIGNMENT_CENTER, size.x, 92, 18, Color(Ui.INK, 0.6))
				draw_string(f, Vector2(0, mid.y + 32), str(number), HORIZONTAL_ALIGNMENT_CENTER, size.x, 92, Ui.TEXT)


	## Stars, number and tag sit over the picture, so they are drawn by a child on top.
	func add_top() -> void:
		var top: Control = Control.new()
		top.set_anchors_preset(Control.PRESET_FULL_RECT)
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.draw.connect(func() -> void:
			var f: Font = Ui.font(700)
			if kind == Kind.CLEARED:
				for i: int in 3:
					var c: Vector2 = Vector2(size.x * 0.5 + (i - 1) * 50.0, size.y - (16.0 if i != 1 else 8.0))
					top.draw_colored_polygon(StarRow.star_points(c, 32.0), Ui.INK)
					top.draw_colored_polygon(StarRow.star_points(c, 24.0), Ui.GOLD if i < stars else Color(Ui.LINE, 0.8))
				top.draw_circle(Vector2(26, 24), 30.0, Ui.INK, true, -1.0, true)
				top.draw_string(f, Vector2(-14, 36), str(number), HORIZONTAL_ALIGNMENT_CENTER, 80, 32, Ui.TEXT)
			elif tag != "":
				var w: float = f.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 36.0
				var plate: Rect2 = Rect2(size.x * 0.5 - w * 0.5, size.y - 30.0, w, 48.0)
				top.draw_style_box(Ui.scratch(Ui.INK, 24), plate.grow(4.0))
				top.draw_style_box(Ui.scratch(Shell.tag_color(tag), 24), plate)
				top.draw_string(f, Vector2(plate.position.x, plate.position.y + 35.0), tag, HORIZONTAL_ALIGNMENT_CENTER, w, 30, Ui.INK))
		add_child(top)
