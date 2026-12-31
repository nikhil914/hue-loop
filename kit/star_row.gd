class_name StarRow
extends Control
## Row of drawn stars, so no font needs star glyphs.

var filled: int = 0:
	set(v):
		filled = v
		queue_redraw()
var total: int = 3
var star_size: float = 56.0


var _pop: float = 0.0
var _pop_at: int = -1


## Lands star n (from 1) with a bounce.
func land(n: int, calm: bool = false) -> void:
	filled = n
	_pop_at = n - 1
	_pop = 0.0 if calm else 1.0


func _process(delta: float) -> void:
	if _pop > 0.0:
		_pop = maxf(0.0, _pop - delta / 0.35)
		queue_redraw()


func _draw() -> void:
	var step: float = size.x / float(total)
	for i: int in total:
		# The middle star of three sits higher and larger, like a crest.
		var mid: bool = total == 3 and i == 1 and star_size >= 100.0
		var c: Vector2 = Vector2(step * (i + 0.5), size.y * (0.44 if mid else 0.54))
		var r: float = star_size * (0.6 if mid else 0.5)
		if i == _pop_at and _pop > 0.0:
			r *= 1.0 + 0.7 * _pop * _pop
		if star_size >= 40.0:
			draw_colored_polygon(star_points(c + Vector2(0, r * 0.1), r * 1.2), Ui.INK)
		draw_colored_polygon(star_points(c, r), Ui.GOLD if i < filled else Color(Ui.LINE, 0.55))
		if i < filled and star_size >= 40.0:
			draw_colored_polygon(star_points(c + Vector2(0, -r * 0.06), r * 0.62), Color("#ffe88a"))


static func star_points(center: Vector2, r: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for k: int in 10:
		var rr: float = r if k % 2 == 0 else r * 0.52
		var a: float = -PI / 2.0 + k * PI / 5.0
		pts.append(center + Vector2(cos(a), sin(a)) * rr)
	return pts
