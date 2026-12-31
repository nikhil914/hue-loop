class_name LookSwatch
extends Control
## Small drawing of what a look changes: belt, sleeve, tile or backdrop.

var slot: String = "belt"
var color: Color = Color.WHITE
var locked: bool = false


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var col: Color = color
	var box: Rect2 = Rect2(c - Vector2(120, size.y * 0.5), Vector2(240, size.y))
	draw_style_box(Ui.scratch(Color(Ui.INK, 0.45), 24), box)
	match slot:
		"belt":
			draw_style_box(Ui.scratch(col.darkened(0.55), 20), box.grow(-14.0))
			for k: int in 5:
				var p: Vector2 = Vector2(box.position.x + 40.0 + k * 40.0, c.y)
				draw_polyline(PackedVector2Array([p + Vector2(-8, -16), p + Vector2(8, 0), p + Vector2(-8, 16)]), col, 9.0, true)
		"sleeve":
			HueArt.draw_roller(self, Ui.bold(), c, Vector2(150, 58), 0, col, 8, 1.0, false)
		"finish":
			for k: int in 3:
				var r: Rect2 = Rect2(c + Vector2((k - 1) * 66.0 - 28.0, -28.0), Vector2(56, 56))
				draw_style_box(Ui.scratch(col.darkened(0.35), 14), Rect2(r.position + Vector2(0, 6), r.size))
				draw_style_box(Ui.scratch(col, 14), r)
				draw_style_box(Ui.scratch(Color(1, 1, 1, 0.35), 8), Rect2(r.position + Vector2(8, 6), Vector2(40, 14)))
		_:
			draw_style_box(Ui.scratch(col, 20), box.grow(-10.0))
			draw_style_box(Ui.scratch(col.lightened(0.12), 10), Rect2(box.position + Vector2(40, 26), Vector2(36, 36)))
			draw_style_box(Ui.scratch(col.lightened(0.12), 10), Rect2(box.position + Vector2(150, 36), Vector2(28, 28)))
	if locked:
		draw_style_box(Ui.scratch(Color(Ui.PANEL_LOW, 0.55), 24), box)
		draw_circle(c, 36.0, Color(Ui.INK, 0.75), true, -1.0, true)
		IconButton.draw_icon(self, "lock", c, 22.0, Ui.TEXT, 5.0)
