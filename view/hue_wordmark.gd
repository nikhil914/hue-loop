class_name HueWordmark
extends Control
## The game's name as bouncing painted letters.

const TEXT: String = "Hue Loop"
const COLORS: Array[Color] = [Color("#ff5d6c"), Color("#ffa040"), Color("#ffd23f"), Color("#ffffff"), Color("#4fdc7c"), Color("#4fb4ff"), Color("#c07bff"), Color("#ff7ac0")]

var font_size: int = 168
var still: bool = false
var _t: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(0, 190)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	accessibility_name = TEXT


func _process(delta: float) -> void:
	if not still:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var f: Font = Ui.font(700)
	var widths: PackedFloat32Array = PackedFloat32Array()
	var total: float = 0.0
	for ch: String in TEXT:
		var w: float = f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 6.0
		widths.append(w * (0.8 if ch == " " else 1.0))
		total += widths[-1]
	# Outlines first, so no letter's edge covers its neighbour.
	for layer: int in 3:
		var x: float = (size.x - total) * 0.5
		for i: int in TEXT.length():
			var lift: float = sin(_t * 2.0 - i * 0.55) * 5.0
			var tilt: float = 0.05 * sin(i * 2.1)
			draw_set_transform(Vector2(x + widths[i] * 0.5, size.y * 0.5 + font_size * 0.35 + lift), tilt)
			var at: Vector2 = Vector2(-widths[i] * 0.5, 0)
			match layer:
				0:
					draw_string_outline(f, at + Vector2(0, 12), TEXT[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 40, Color(Ui.INK, 0.8))
				1:
					draw_string_outline(f, at, TEXT[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 34, Ui.INK)
				2:
					draw_string(f, at, TEXT[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, COLORS[i])
			x += widths[i]
	draw_set_transform(Vector2.ZERO)
