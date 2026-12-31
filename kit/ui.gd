class_name Ui
extends RefCounted
## Design tokens, theme and widget helpers shared by every screen.

const PAGE_TOP: Color = Color("#4f3bc4")
const PAGE_BOTTOM: Color = Color("#1c1450")
const BG: Color = Color("#251a63")
const PANEL: Color = Color("#3a2d8a")
const PANEL_LOW: Color = Color("#2a1f6e")
const PANEL_HI: Color = Color("#5543b8")
const LINE: Color = Color("#7665dc")
const TEXT: Color = Color("#ffffff")
const MUTED: Color = Color("#c9c1f5")
## Outline and marks on bright paint.
const INK: Color = Color("#170f42")
## Main action only.
const GO: Color = Color("#35c759")
const GOOD: Color = Color("#6bf09a")
const WARN: Color = Color("#ffb020")
const BAD: Color = Color("#ff8080")
const GOLD: Color = Color("#ffd23f")
const HOT: Color = Color("#ff8a2b")

const FONT_HUGE: int = 124
const FONT_BIG: int = 72
const FONT_TITLE: int = 56
const FONT: int = 44
const FONT_BODY: int = 40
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
const RADIUS: int = 36
const RADIUS_CHIP: int = 16
const RADIUS_SHEET: int = 56
const GAP_S: int = 8
const GAP_M: int = 16
const GAP: int = 24
const PAD: int = 40

const FAST: float = 0.12
const BASE: float = 0.22
const SLOW: float = 0.4

static var _scratch: StyleBoxFlat
static var _fonts: Dictionary = {}


## Fredoka at a weight from 300 to 700.
static func font(weight: int) -> FontVariation:
	if not _fonts.has(weight):
		var f: FontVariation = FontVariation.new()
		f.base_font = load("res://kit/Fredoka.ttf")
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_fonts[weight] = f
	return _fonts[weight]


static func bold() -> FontVariation:
	return font(650)


static func focus_ring(radius: int = RADIUS) -> StyleBoxFlat:
	var sb: StyleBoxFlat = box(Color(0, 0, 0, 0), radius)
	sb.border_color = Color(1, 1, 1, 0.9)
	sb.set_border_width_all(5)
	sb.set_expand_margin_all(4)
	return sb


static func theme(_accent: Color) -> Theme:
	var t: Theme = Theme.new()
	t.default_font = font(500)
	t.default_font_size = FONT
	t.set_color("font_color", "Label", TEXT)
	t.set_font("font", "Button", bold())
	t.set_color("font_outline_color", "Button", Color(INK, 0.55))
	t.set_constant("outline_size", "Button", 8)
	for key: String in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(key, "Button", TEXT)
	t.set_color("font_disabled_color", "Button", MUTED)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		t.set_stylebox(state, "Button", candy_state(GO, state))
	t.set_stylebox("focus", "Button", focus_ring())
	t.set_stylebox("panel", "PanelContainer", card_box())
	t.set_stylebox("panel", "TooltipPanel", box(PANEL_HI, RADIUS_CHIP))
	t.set_constant("separation", "VBoxContainer", GAP)
	t.set_constant("separation", "HBoxContainer", GAP)
	return t


static func candy_state(face: Color, state: String, lip: int = 12) -> CandyBox:
	var c: Color = face
	if state == "disabled":
		c = PANEL_LOW
	elif state == "hover":
		c = face.lightened(0.05)
	return CandyBox.make(c, state.ends_with("pressed"), lip)


## Recolours a button: green for the main action, orange for retry, violet for the rest.
static func candy(b: Button, face: Color, lip: int = 12) -> Button:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(state, candy_state(face, state, lip))
	return b


## Card with a light top edge and a soft shadow.
static func card_box(color: Color = PANEL, radius: int = RADIUS) -> StyleBoxFlat:
	var sb: StyleBoxFlat = box(color, radius)
	sb.border_color = color.lightened(0.14)
	sb.border_width_top = 4
	sb.border_blend = true
	sb.shadow_color = Color(0.05, 0.02, 0.18, 0.35)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 8)
	sb.content_margin_top = PAD * 0.7
	sb.content_margin_bottom = PAD * 0.7
	return sb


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


## Play button: the largest touch size, on a raised face.
static func tactile(b: IconButton) -> IconButton:
	b.custom_minimum_size = Vector2(TOUCH, TOUCH)
	candy(b, PANEL_HI, LIP)
	b.lip = LIP
	return b


## Quiet button: panel colour, for secondary actions.
static func quiet(b: Button) -> Button:
	candy(b, PANEL_HI)
	if b is IconButton:
		(b as IconButton).lip = 12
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
	p.add_theme_stylebox_override("panel", card_box(color, radius))
	return p


## Title text: heavy, with a dark outline.
static func title(text: String, size: int = FONT_BIG, color: Color = TEXT) -> Label:
	var l: Label = label(text, size, color)
	l.add_theme_font_override("font", font(700))
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", maxi(8, int(size * 0.2)))
	return l


## Heavier plain text, for names and numbers.
static func strong(text: String, size: int = FONT, color: Color = TEXT, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l: Label = label(text, size, color, align)
	l.add_theme_font_override("font", bold())
	return l


## Icon and short text on a rounded plate.
static func pill(icon: String, text: String, icon_color: Color = GOLD, color: Color = Color(INK, 0.45), height: int = 84) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = box(color, int(height * 0.5))
	sb.content_margin_left = 16
	sb.content_margin_right = 26
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(0, height)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	if icon != "":
		row.add_child(glyph(icon, height * 0.62, icon_color))
	var l: Label = strong(text, int(height * 0.44))
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(l)
	p.add_child(row)
	return p


## A drawn icon on its own, square.
static func glyph(icon: String, side: float, color: Color = TEXT) -> Glyph:
	var g: Glyph = Glyph.new()
	g.icon_name = icon
	g.color = color
	g.custom_minimum_size = Vector2(side, side)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


## Fades and grows a control in. Containers keep their layout because only scale and alpha move.
static func pop_in(c: Control, delay: float = 0.0, calm: bool = false) -> void:
	c.modulate.a = 0.0
	var tw: Tween = c.create_tween()
	tw.tween_interval(delay)
	if calm:
		tw.tween_property(c, "modulate:a", 1.0, FAST)
		return
	c.scale = Vector2(0.86, 0.86)
	tw.tween_callback(func() -> void: c.pivot_offset = c.size * 0.5)
	tw.tween_property(c, "modulate:a", 1.0, FAST)
	tw.parallel().tween_property(c, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
