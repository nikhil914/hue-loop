class_name Glyph
extends Control
## One drawn icon.

var icon_name: String = ""
var color: Color = Ui.TEXT


func _draw() -> void:
	var r: float = minf(size.x, size.y) * 0.46
	IconButton.draw_icon(self, icon_name, size * 0.5, r, color, maxf(3.0, r * 0.2))
