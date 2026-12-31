class_name HuePraise
extends Control
## Words that pop over the board when one roller wipes a long chain in a lap.

const WORDS: Dictionary = {4: "Nice!", 6: "Great!", 8: "Superb!", 10: "Perfect roll!"}
const TIME: float = 1.0

var calm: bool = false
var _text: String = ""
var _at: Vector2 = Vector2.ZERO
var _color: Color = Color.WHITE
var _t: float = TIME


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# The board adds its own layers later; the words stay above them.
	z_index = 1


static func word(chain: int) -> String:
	return str(WORDS.get(chain, ""))


func cheer(text: String, at: Vector2, color: Color) -> void:
	_text = text
	_at = at
	_color = color.lightened(0.25)
	_t = 0.0


func _process(delta: float) -> void:
	if _t < TIME:
		_t += delta
		queue_redraw()


func _draw() -> void:
	if _t >= TIME:
		return
	var a: float = clampf((TIME - _t) / 0.25, 0.0, 1.0)
	var grow: float = 1.0
	var rise: float = 0.0
	if not calm:
		grow = Tween.interpolate_value(0.4, 0.6, minf(_t, 0.24), 0.24, Tween.TRANS_BACK, Tween.EASE_OUT)
		rise = 50.0 * _t
	draw_set_transform(_at - Vector2(0, rise), 0.0 if calm else -0.06, Vector2(grow, grow))
	var f: Font = Ui.font(700)
	var fs: int = 120
	var from: Vector2 = Vector2(-500, fs * 0.35)
	draw_string_outline(f, from + Vector2(0, 8), _text, HORIZONTAL_ALIGNMENT_CENTER, 1000, fs, 34, Color(Ui.INK, 0.8 * a))
	draw_string_outline(f, from, _text, HORIZONTAL_ALIGNMENT_CENTER, 1000, fs, 28, Color(Ui.INK, a))
	draw_string(f, from, _text, HORIZONTAL_ALIGNMENT_CENTER, 1000, fs, Color(_color, a))
	draw_set_transform(Vector2.ZERO)
