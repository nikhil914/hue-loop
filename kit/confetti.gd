class_name Confetti
extends Control
## One burst of paper falling over a win sheet, then it frees itself.

const COLORS: Array[Color] = [Color("#ff5d6c"), Color("#ffa040"), Color("#ffd23f"), Color("#4fdc7c"), Color("#4fb4ff"), Color("#c07bff")]
const COUNT: int = 70
const LIFE: float = 3.2

var _t: float = 0.0
var _bits: Array[Dictionary] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	for i: int in COUNT:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		_bits.append({
			"at": Vector2(0.5 - side * 0.52, 0.42),
			"v": Vector2(side * rng.randf_range(0.15, 0.95), rng.randf_range(-1.0, -0.35)),
			"spin": rng.randf_range(3.0, 9.0),
			"turn": rng.randf_range(0.0, TAU),
			"size": rng.randf_range(16.0, 30.0),
			"col": COLORS[i % COLORS.size()],
		})


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var fade: float = clampf((LIFE - _t) / 0.7, 0.0, 1.0)
	for b: Dictionary in _bits:
		# Thrown up, slowed by air, then a steady fall.
		var v: Vector2 = b["v"]
		var air: float = (1.0 - exp(-_t * 2.4)) / 2.4
		var p: Vector2 = (b["at"] as Vector2) + Vector2(v.x * air * 1.7, v.y * air * 1.5 + 0.16 * _t * _t)
		var a: float = float(b["turn"]) + float(b["spin"]) * _t
		var s: float = b["size"]
		draw_set_transform(p * size, a * 0.6, Vector2(1.0, 0.25 + 0.75 * absf(cos(a))))
		draw_rect(Rect2(-s * 0.5, -s * 0.32, s, s * 0.64), Color(b["col"], fade))
	draw_set_transform(Vector2.ZERO)
