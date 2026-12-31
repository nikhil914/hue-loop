class_name Rays
extends Control
## Slow light rays behind a reward.

var color: Color = Color(1, 0.9, 0.5, 0.13)
var still: bool = false
var _t: float = 0.0


func _process(delta: float) -> void:
	if not still:
		_t += delta * 0.18
		queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = maxf(size.x, size.y) * 0.75
	for i: int in 12:
		var a: float = _t + TAU * i / 12.0
		var fade: PackedColorArray = PackedColorArray([color, Color(color, 0.0), Color(color, 0.0)])
		draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - 0.13) * r, c + Vector2.from_angle(a + 0.13) * r]), fade)
