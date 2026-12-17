class_name HueHelpDiagram
extends Control
## Small drawings for the help cards.

var kind: String = "look"
var colors: PackedColorArray
var pin_color: Color = Color(0.45, 0.47, 0.52)


func _draw() -> void:
	var s: float = minf(size.x, size.y)
	var o: Vector2 = (size - Vector2(s, s)) * 0.5
	var cell: float = s / 5.0
	draw_style_box(Ui.box(Ui.PANEL_HI, Ui.RADIUS_CHIP), Rect2(o, Vector2(s, s)))
	var font: Font = get_theme_default_font()
	match kind:
		"look":
			for y: int in 3:
				_tile(o, cell, Vector2i(2, y + 1), colors[4] if y < 2 else colors[0])
			var roller_at: Vector2 = o + Vector2(2.5, 4.55) * cell
			draw_line(roller_at, o + Vector2(2.5, 3.5) * cell, Color(colors[0], 0.6), cell * 0.18, true)
			HueArt.draw_roller(self, font, roller_at, Vector2(cell * 1.3, cell * 0.7), 0, colors[0], 3)
		"tray":
			for i: int in 3:
				var r: Rect2 = Rect2(o + Vector2(0.4 + i * 1.5, 1.6) * cell, Vector2(cell * 1.3, cell * 1.3))
				var sb: StyleBoxFlat = Ui.box(Ui.PANEL, Ui.RADIUS_CHIP)
				sb.border_color = Ui.WARN
				sb.set_border_width_all(3)
				draw_style_box(sb, r)
				if i < 2:
					HueArt.draw_roller(self, font, r.get_center(), Vector2(cell * 1.1, cell * 0.6), i + 1, colors[i + 1], 2 + i)
		"pin":
			for p: Vector2i in [Vector2i(1, 2), Vector2i(3, 2), Vector2i(2, 1)]:
				_tile(o, cell, p, colors[3])
			_tile(o, cell, Vector2i(2, 2), pin_color)
			draw_circle(o + Vector2(2.5, 2.5) * cell, cell * 0.17, pin_color.darkened(0.45))


func _tile(o: Vector2, cell: float, c: Vector2i, col: Color) -> void:
	draw_style_box(Ui.box(col, int(cell * 0.18)), Rect2(o + Vector2(c) * cell, Vector2(cell, cell)).grow(-cell * 0.06))
