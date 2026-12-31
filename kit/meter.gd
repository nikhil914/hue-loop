class_name Meter
extends Control
## Thick rounded progress bar with a lit fill and an optional centred label.

var max_value: float = 1.0:
	set(v):
		max_value = maxf(v, 0.001)
		queue_redraw()
var value: float = 0.0:
	set(v):
		if value != v:
			value = v
			queue_redraw()
var text: String = "":
	set(v):
		if text != v:
			text = v
			queue_redraw()
var fill: Color = Ui.GOOD
var font_size: int = Ui.FONT_TINY
## The bar glides to a new value instead of jumping.
var glide: bool = false
var _shown: float = -1.0


static func make(have: float, need: float, color: Color, height: float = 40.0, label: String = "") -> Meter:
	var m: Meter = Meter.new()
	m.max_value = need
	m.value = have
	m.fill = color
	m.text = label
	m.custom_minimum_size = Vector2(0, height)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return m


func _process(delta: float) -> void:
	if not glide or is_equal_approx(_shown, value):
		return
	_shown = lerpf(_shown, value, 1.0 - exp(-delta * 7.0)) if _shown >= 0.0 else value
	if absf(_shown - value) < max_value * 0.002:
		_shown = value
	queue_redraw()


func _draw() -> void:
	var r: int = int(size.y * 0.5)
	draw_style_box(Ui.scratch(Color(0.06, 0.03, 0.2, 0.55), r), Rect2(Vector2.ZERO, size))
	var inner: Rect2 = Rect2(Vector2.ZERO, size).grow(-4.0)
	var k: float = clampf((_shown if glide and _shown >= 0.0 else value) / max_value, 0.0, 1.0)
	if k > 0.0:
		var w: float = maxf(inner.size.y, inner.size.x * k)
		draw_style_box(Ui.scratch(fill, int(inner.size.y * 0.5)), Rect2(inner.position, Vector2(w, inner.size.y)))
		draw_style_box(Ui.scratch(Color(1, 1, 1, 0.3), int(inner.size.y * 0.2)), Rect2(inner.position + Vector2(inner.size.y * 0.3, inner.size.y * 0.14), Vector2(w - inner.size.y * 0.6, inner.size.y * 0.24)))
	if text != "":
		var f: Font = Ui.bold()
		var at: Vector2 = Vector2(0, size.y * 0.5 + font_size * 0.35)
		draw_string_outline(f, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, 10, Ui.INK)
		draw_string(f, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Ui.TEXT)
