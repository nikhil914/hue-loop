class_name LoopLogo
extends Control
## Title art: a loop of paint dots that slowly circles.

const COLORS: Array[Color] = [Color("#ef5350"), Color("#ffa040"), Color("#ffd84d"), Color("#5cc56b"), Color("#4f8ff0"), Color("#ad6fe8")]
const DOTS: int = 18

var still: bool = false
var _t: float = 0.0


func _process(delta: float) -> void:
	if still:
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.38
	draw_arc(c, r, 0.0, TAU, 64, Ui.PANEL_HI, r * 0.28, true)
	for i: int in DOTS:
		var a: float = TAU * i / DOTS + _t * 0.35
		var col: Color = COLORS[i % COLORS.size()]
		draw_circle(c + Vector2(cos(a), sin(a)) * r, r * 0.11, col)
	for y: int in 3:
		for x: int in 3:
			var cell: float = r * 0.34
			var p: Vector2 = c + Vector2(x - 1.5, y - 1.5) * cell
			draw_rect(Rect2(p, Vector2(cell, cell)).grow(-cell * 0.08), Color(COLORS[(x + y * 2) % COLORS.size()], 0.9))
