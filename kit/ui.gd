class_name Ui
extends RefCounted
## Design tokens, theme and widget helpers shared by every screen.

const BG: Color = Color("#171a24")
const PANEL: Color = Color("#262b3a")
const PANEL_HI: Color = Color("#343b50")
const LINE: Color = Color("#454d66")
const TEXT: Color = Color("#f2f2f7")
const MUTED: Color = Color("#a6adc2")
const GOOD: Color = Color("#66d982")
const WARN: Color = Color("#ffb020")
const BAD: Color = Color("#f26666")
const GOLD: Color = Color("#ffcc4d")

const FONT_HUGE: int = 110
const FONT_BIG: int = 72
const FONT_TITLE: int = 56
const FONT: int = 44
const FONT_SMALL: int = 36
const FONT_TINY: int = 30

const BUTTON_H: int = 132
const ICON: int = 132
## 48 dp on the 1080 px canvas of a 360 dp phone: the smallest play control.
const TOUCH: int = 144
## Bottom strip Android keeps for its swipe bar. It is not in the safe area while the app is full screen.
const GESTURE_DP: float = 24.0
## How far a play button sinks when pressed.
const LIP: int = 10
const RADIUS: int = 28
const RADIUS_CHIP: int = 16
const RADIUS_SHEET: int = 40
const GAP_S: int = 8
const GAP_M: int = 16
const GAP: int = 24
const PAD: int = 40

const FAST: float = 0.12
const BASE: float = 0.22
const SLOW: float = 0.4

static var _scratch: StyleBoxFlat


static func theme(accent: Color) -> Theme:
	var t: Theme = Theme.new()
	t.default_font = load("res://kit/Fredoka.ttf")
	t.default_font_size = FONT
	t.set_color("font_color", "Label", TEXT)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb: StyleBoxFlat = box(accent if state != "disabled" else PANEL_HI)
		if state == "pressed":
			sb.bg_color = accent.darkened(0.25)
		elif state == "hover":
			sb.bg_color = accent.lightened(0.08)
		elif state == "focus":
			sb.bg_color = Color(0, 0, 0, 0)
			sb.border_color = TEXT
			sb.set_border_width_all(5)
		t.set_stylebox(state, "Button", sb)
	t.set_color("font_color", "Button", BG)
	t.set_color("font_pressed_color", "Button", BG)
	t.set_color("font_hover_color", "Button", BG)
	t.set_color("font_focus_color", "Button", BG)
	t.set_color("font_hover_pressed_color", "Button", BG)
	t.set_color("font_disabled_color", "Button", MUTED)
	t.set_stylebox("panel", "PanelContainer", box(PANEL))
	t.set_stylebox("background", "ProgressBar", box(PANEL_HI, RADIUS_CHIP))
	var fill: StyleBoxFlat = box(accent, RADIUS_CHIP)
	t.set_stylebox("fill", "ProgressBar", fill)
	t.set_stylebox("panel", "TooltipPanel", box(PANEL_HI, RADIUS_CHIP))
	t.set_constant("separation", "VBoxContainer", GAP)
	t.set_constant("separation", "HBoxContainer", GAP)
	return t


static func box(color: Color, radius: int = RADIUS) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = PAD * 0.75
	sb.content_margin_right = PAD * 0.75
	sb.content_margin_top = PAD * 0.4
	sb.content_margin_bottom = PAD * 0.4
	sb.anti_aliasing = true
	return sb


## One reusable box for _draw() code that runs every frame. Draw it before asking for the next.
static func scratch(color: Color, radius: int) -> StyleBoxFlat:
	if _scratch == null:
		_scratch = StyleBoxFlat.new()
	_scratch.bg_color = color
	_scratch.set_corner_radius_all(radius)
	_scratch.set_border_width_all(0)
	return _scratch


## Page margins (left, top, right, bottom) in canvas units that keep controls off the camera
## cutout and the swipe bar. window and safe are in screen pixels, gesture is the bottom strip.
static func safe_margins(window: Vector2, safe: Rect2, canvas: Vector2, gesture: float) -> Vector4i:
	var edge: Vector4 = Vector4.ZERO
	if window.x > 0.0 and window.y > 0.0 and safe.size.x > 0.0 and safe.size.y > 0.0:
		var k: float = canvas.x / window.x
		edge = Vector4(safe.position.x, safe.position.y, window.x - safe.end.x, maxf(window.y - safe.end.y, gesture)) * k
	# A cutout never takes more than an eighth of the page; anything larger is a bad reading.
	edge = edge.clamp(Vector4.ZERO, Vector4(canvas.x, canvas.y, canvas.x, canvas.y) * 0.125)
	return Vector4i(maxi(PAD, ceili(edge.x)), maxi(PAD, ceili(edge.y) + GAP_S), maxi(PAD, ceili(edge.z)), maxi(PAD, ceili(edge.w)))


## Play button: a raised face on a darker lip that sinks when pressed.
static func tactile(b: IconButton) -> IconButton:
	b.lip = LIP
	b.custom_minimum_size = Vector2(TOUCH, TOUCH)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var down: bool = state.ends_with("pressed")
		var face: Color = PANEL_HI
		if down:
			face = PANEL_HI.darkened(0.12)
		elif state == "hover":
			face = PANEL_HI.lightened(0.08)
		elif state == "disabled":
			face = PANEL
		var sb: StyleBoxFlat = box(face)
		sb.border_color = face.darkened(0.35)
		sb.border_width_bottom = 2 if down else LIP
		if down:
			sb.expand_margin_top = 2 - LIP
		b.add_theme_stylebox_override(state, sb)
	return b


## Quiet button: panel colour with light text, for secondary actions.
static func quiet(b: Button) -> Button:
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var sb: StyleBoxFlat = box(PANEL_HI)
		if state == "pressed":
			sb.bg_color = PANEL
		elif state == "hover":
			sb.bg_color = PANEL_HI.lightened(0.08)
		elif state == "focus":
			sb.bg_color = Color(0, 0, 0, 0)
			sb.border_color = TEXT
			sb.set_border_width_all(5)
		b.add_theme_stylebox_override(state, sb)
	for key: String in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(key, TEXT)
	return b


static func button(text: String, on_press: Callable, min_w: float = 0.0) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, BUTTON_H)
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		on_press.call())
	return b


static func label(text: String, size: int = FONT, color: Color = TEXT, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func panel(color: Color = PANEL, radius: int = RADIUS) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color, radius))
	return p


static func vbox(gap: int = GAP) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v


static func hbox(gap: int = GAP) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	return h


static func margin(child: Control, pad: int = PAD) -> MarginContainer:
	var m: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, pad)
	m.add_child(child)
	return m


static func spacer() -> Control:
	var c: Control = Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func stars(n: int, size: float = 56.0, of: int = 3) -> StarRow:
	var row: StarRow = StarRow.new()
	row.filled = n
	row.total = of
	row.star_size = size
	row.custom_minimum_size = Vector2(size * of * 1.15, size)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row


static func icon_button(icon: String, tip: String, on_press: Callable, quiet_style: bool = true) -> IconButton:
	var b: IconButton = IconButton.new()
	b.icon_name = icon
	b.tooltip_text = tip
	b.accessibility_name = tip
	b.custom_minimum_size = Vector2(ICON, ICON)
	if quiet_style:
		quiet(b)
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		on_press.call())
	return b


static func clear(node: Node) -> void:
	for c: Node in node.get_children():
		node.remove_child(c)
		c.queue_free()
