class_name HueRollerButton
extends Button
## A lane front or tray slot. Draws its roller, breathes when ready, shakes when refused.

var roller: HueGame.Roller:
	set(v):
		roller = v
		queue_redraw()
var colors: PackedColorArray
var slot_style: bool = false
## 0 calm, 1 warn, 2 full: tints an empty tray slot.
var pressure: int = 0:
	set(v):
		pressure = v
		queue_redraw()
var highlighted: bool = false:
	set(v):
		highlighted = v
		queue_redraw()
var still: bool = false

var _t: float = 0.0
var _shake: float = 0.0
var _squash: float = 0.0


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var focus: StyleBoxFlat = Ui.box(Color(0, 0, 0, 0), Ui.RADIUS)
	focus.border_color = Ui.TEXT
	focus.set_border_width_all(5)
	add_theme_stylebox_override("focus", focus)


func shake() -> void:
	_shake = 0.0 if still else 0.18
	queue_redraw()


func squash() -> void:
	_squash = 0.0 if still else 0.2
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	var busy: bool = _shake > 0.0 or _squash > 0.0 or highlighted or (not still and roller != null and not slot_style)
	_shake = maxf(0.0, _shake - delta)
	_squash = maxf(0.0, _squash - delta)
	if busy:
		queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	if _shake > 0.0:
		c.x += sin(_shake * 90.0) * size.x * 0.05
	var bg: StyleBoxFlat = Ui.box(Ui.PANEL, Ui.RADIUS)
	if slot_style:
		bg.bg_color = [Ui.PANEL, Color(Ui.WARN, 0.18), Color(Ui.BAD, 0.22)][pressure]
		if pressure > 0:
			bg.border_color = [Ui.PANEL, Ui.WARN, Ui.BAD][pressure]
			bg.set_border_width_all(4)
	draw_style_box(bg, Rect2(Vector2.ZERO, size))
	if highlighted:
		var k: float = 0.5 + 0.5 * sin(_t * 6.0)
		var ring: StyleBoxFlat = Ui.box(Color(0, 0, 0, 0), Ui.RADIUS)
		ring.border_color = Color(Ui.GOLD, 0.55 + 0.45 * k)
		ring.set_border_width_all(7)
		draw_style_box(ring, Rect2(Vector2.ZERO, size).grow(4.0))
	if roller == null:
		return
	var s: Vector2 = Vector2(size.x * 0.82, size.y * 0.5)
	if not slot_style and not still:
		s *= 1.0 + 0.02 * sin(_t * 2.6)
	if _squash > 0.0:
		var k2: float = _squash / 0.2
		s = Vector2(s.x * (1.0 + 0.12 * k2), s.y * (1.0 - 0.15 * k2))
	HueArt.draw_roller(self, get_theme_default_font(), c, s, roller.colour, colors[roller.colour], roller.charge)
