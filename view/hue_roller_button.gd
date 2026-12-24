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
## Belt full: the roller dims until one can go out. A tap still says why.
var waiting: bool = false:
	set(v):
		if waiting != v:
			waiting = v
			queue_redraw()
## The tray's last empty slot glows amber while one slot is left.
var last_free: bool = false:
	set(v):
		last_free = v
		queue_redraw()

const WOOD: Color = Color("#553b29")
const WOOD_DARK: Color = Color("#2c1f17")
const WOOD_LIP: Color = Color("#2e1f15")
const WOOD_EMPTY: Color = Color("#35271e")

const PARK_TIME: float = 0.32
const SQUASH_TIME: float = 0.2

var _t: float = 0.0
var _shake: float = 0.0
var _squash: float = 0.0
var _park: float = 0.0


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
	_squash = 0.0 if still else SQUASH_TIME
	queue_redraw()


## A roller just came to rest in this slot: a soft drop, or a short fade when still.
func park() -> void:
	_park = Ui.FAST if still else PARK_TIME
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	var busy: bool = _shake > 0.0 or _squash > 0.0 or _park > 0.0 or highlighted or last_free or (not still and roller != null and not slot_style)
	_shake = maxf(0.0, _shake - delta)
	_squash = maxf(0.0, _squash - delta)
	_park = maxf(0.0, _park - delta)
	if busy:
		queue_redraw()


func _draw() -> void:
	# A raised wooden face on a dark lip, as one box. Pressing it closes the gap.
	var sunk: bool = get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
	var rect: Rect2 = Rect2(0, Ui.LIP - 2 if sunk else 0, size.x, size.y - Ui.LIP)
	var c: Vector2 = rect.get_center()
	if _shake > 0.0:
		c.x += sin(_shake * 90.0) * size.x * 0.05
	var bg: StyleBoxFlat = Ui.scratch(WOOD if not disabled else WOOD_EMPTY, Ui.RADIUS)
	bg.border_color = WOOD_LIP
	bg.border_width_bottom = 2 if sunk else Ui.LIP
	draw_style_box(bg, rect.grow_side(SIDE_BOTTOM, bg.border_width_bottom))
	# Slot or chute cut into the wood.
	var inset: Rect2 = rect.grow(-size.y * 0.1) if slot_style else Rect2(rect.position + Vector2(size.x * 0.06, size.y * 0.22), Vector2(size.x * 0.88, size.y * 0.56))
	var groove: StyleBoxFlat = Ui.scratch(WOOD_DARK, int(Ui.RADIUS * 0.7))
	groove.border_color = Color(0, 0, 0, 0.35)
	groove.border_width_top = 4
	draw_style_box(groove, inset)
	if slot_style and pressure > 0 and (last_free or pressure == 2):
		var k: float = 0.5 if still else 0.5 + 0.2 * sin(_t * 3.0)
		var glow: StyleBoxFlat = Ui.scratch(Color(Ui.WARN, 0.12 + 0.1 * k), Ui.RADIUS)
		glow.border_color = Color(Ui.WARN, 0.55 + 0.35 * k)
		glow.set_border_width_all(5)
		draw_style_box(glow, rect)
	if highlighted:
		var k: float = 1.0 if still else 0.5 + 0.5 * sin(_t * 6.0)
		var ring: StyleBoxFlat = Ui.scratch(Color(0, 0, 0, 0), Ui.RADIUS)
		ring.border_color = Color(Ui.GOLD, 0.55 + 0.45 * k)
		ring.set_border_width_all(7)
		draw_style_box(ring, rect.grow(4.0))
	if roller == null:
		return
	var s: Vector2 = Vector2(size.x * 0.82, size.y * 0.5)
	if not slot_style and not still:
		s *= 1.0 + 0.02 * sin(_t * 2.6)
	if _squash > 0.0:
		# The next roller in the lane rolls up into place.
		var k2: float = _squash / SQUASH_TIME
		s = Vector2(s.x * (1.0 + 0.08 * k2), s.y * (1.0 - 0.15 * k2))
		c.y += size.y * 0.14 * k2 * k2
	var alpha: float = 0.5 if waiting else 1.0
	if _park > 0.0:
		if still:
			alpha *= 1.0 - _park / Ui.FAST
		else:
			var k3: float = 1.0 - _park / PARK_TIME
			var drop: float = Tween.interpolate_value(0.0, 1.0, k3, 1.0, Tween.TRANS_BACK, Tween.EASE_OUT)
			c.y -= size.y * 0.22 * (1.0 - drop)
			s *= lerpf(1.18, 1.0, minf(drop, 1.0))
	HueArt.draw_roller(self, HueArt.bold_font(), c, s, roller.colour, colors[roller.colour], roller.charge, alpha)
