class_name BeltPips
extends Control
## One light per place on the belt, lit while a roller rides there.

var total: int = 5
var used: int = 0:
	set(v):
		if used != v:
			used = v
			accessibility_name = "Belt: %d of %d rollers" % [used, total]
			queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_style_box(Ui.scratch(Color(0.06, 0.03, 0.2, 0.55), int(size.y * 0.5)), Rect2(Vector2.ZERO, size))
	var step: float = (size.x - 30.0) / total
	for i: int in total:
		var c: Vector2 = Vector2(15.0 + step * (i + 0.5), size.y * 0.5)
		var full: bool = used >= total
		draw_circle(c, 13.0, (Ui.WARN if full else Color("#4fb4ff")) if i < used else Color(1, 1, 1, 0.16), true, -1.0, true)
