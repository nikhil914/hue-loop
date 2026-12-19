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
## The tray's last empty slot glows amber while one slot is left.
var last_free: bool = false:
	set(v):
		last_free = v
		queue_redraw()

const WOOD: Color = Color("#4a3324")
const WOOD_DARK: Color = Color("#2c1f17")
const WOOD_LIGHT: Color = Color("#6b4a33")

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
	var busy: bool = _shake > 0.0 or _squash > 0.0 or highlighted or last_free or (not still and roller != null and not slot_style)
	_shake = maxf(0.0, _shake - delta)
	_squash = maxf(0.0, _squash - delta)
	if busy:
		queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	if _shake > 0.0:
		c.x += sin(_shake * 90.0) * size.x * 0.05
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	var bg: StyleBoxFlat = Ui.box(WOOD, Ui.RADIUS)
	bg.border_color = WOOD_LIGHT
	bg.border_width_top = 3
	draw_style_box(bg, rect)
	# Slot or chute cut into the wood.
	var inset: Rect2 = rect.grow(-size.y * 0.1) if slot_style else Rect2(rect.position + Vector2(size.x * 0.06, size.y * 0.22), Vector2(size.x * 0.88, size.y * 0.56))
	var groove: StyleBoxFlat = Ui.box(WOOD_DARK, int(Ui.RADIUS * 0.7))
	groove.border_color = Color(0, 0, 0, 0.35)
	groove.border_width_top = 4
	draw_style_box(groove, inset)
	if slot_style and pressure > 0 and (last_free or pressure == 2):
		var k: float = 0.5 if still else 0.5 + 0.2 * sin(_t * 3.0)
		var glow: StyleBoxFlat = Ui.box(Color(Ui.WARN, 0.12 + 0.1 * k), Ui.RADIUS)
		glow.border_color = Color(Ui.WARN, 0.55 + 0.35 * k)
		glow.set_border_width_all(5)
		draw_style_box(glow, rect)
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
