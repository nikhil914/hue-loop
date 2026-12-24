class_name HueArt
extends RefCounted
## Drawing helpers: paint rollers and the colour symbols that back up every colour.

## Names and symbols follow HueLevelSet.letters "roygbpwk".
const NAMES: PackedStringArray = ["red", "orange", "yellow", "green", "blue", "purple", "white", "brown"]
const SYMBOLS: PackedStringArray = ["circle", "triangle", "star", "diamond", "square", "cross", "ring", "bar"]


const INK_DARK: Color = Color("#141720")

static var _bold: FontVariation


static func colour_name(i: int) -> String:
	return NAMES[i] if i >= 0 and i < NAMES.size() else "colour %d" % (i + 1)


static func symbol_of(i: int) -> String:
	return SYMBOLS[posmod(i, SYMBOLS.size())]


## Dark or white, whichever stands out more on the paint.
static func ink_for(c: Color) -> Color:
	return INK_DARK if HueLooks.contrast(INK_DARK, c) >= HueLooks.contrast(Color.WHITE, c) else Color.WHITE


## Fredoka at a heavier weight, for numbers that sit on paint.
static func bold_font() -> FontVariation:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = load("res://kit/Fredoka.ttf")
		_bold.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
	return _bold


static func draw_symbol(ci: CanvasItem, colour: int, c: Vector2, r: float, col: Color) -> void:
	var w: float = maxf(2.0, r * 0.3)
	match symbol_of(colour):
		"circle":
			ci.draw_circle(c, r * 0.75, col)
		"triangle":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.9, r * 0.7), c + Vector2(-r * 0.9, r * 0.7)]), col)
		"star":
			ci.draw_colored_polygon(StarRow.star_points(c, r * 1.05), col)
		"diamond":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.8, 0), c + Vector2(0, r), c + Vector2(-r * 0.8, 0)]), col)
		"square":
			ci.draw_rect(Rect2(c - Vector2(r, r) * 0.72, Vector2(r, r) * 1.44), col)
		"cross":
			ci.draw_rect(Rect2(c - Vector2(r * 0.9, w * 0.6), Vector2(r * 1.8, w * 1.2)), col)
			ci.draw_rect(Rect2(c - Vector2(w * 0.6, r * 0.9), Vector2(w * 1.2, r * 1.8)), col)
		"ring":
			ci.draw_arc(c, r * 0.7, 0.0, TAU, 20, col, w, true)
		"bar":
			ci.draw_rect(Rect2(c - Vector2(r * 0.95, r * 0.32), Vector2(r * 1.9, r * 0.64)), col)


## A paint roller sleeve seen from above, centred on c. size.x runs along the sleeve.
## Empty rollers are drawn hollow with no number.
static func draw_roller(ci: CanvasItem, font: Font, c: Vector2, size: Vector2, colour: int, col: Color, charge: int, alpha: float = 1.0, show_symbol: bool = true) -> void:
	var rect: Rect2 = Rect2(c - size * 0.5, size)
	var rad: int = int(minf(size.x, size.y) * 0.32)
	var shadow: StyleBoxFlat = Ui.scratch(Color(0, 0, 0, 0.28 * alpha), rad)
	ci.draw_style_box(shadow, Rect2(rect.position + Vector2(0, size.y * 0.08), rect.size))
	if charge <= 0:
		var hollow: StyleBoxFlat = Ui.scratch(Color(Ui.BG, 0.6 * alpha), rad)
		hollow.border_color = Color(col, 0.8 * alpha)
		hollow.set_border_width_all(int(maxf(3.0, size.y * 0.08)))
		ci.draw_style_box(hollow, rect)
		return
	var body: StyleBoxFlat = Ui.scratch(Color(col, alpha), rad)
	body.border_color = Color(col.darkened(0.35), alpha)
	body.set_border_width_all(int(maxf(2.0, size.y * 0.06)))
	ci.draw_style_box(body, rect)
	var cap_w: float = size.x * 0.1
	ci.draw_rect(Rect2(rect.position + Vector2(cap_w * 0.4, size.y * 0.18), Vector2(cap_w, size.y * 0.64)), Color(col.darkened(0.3), alpha))
	ci.draw_rect(Rect2(rect.end - Vector2(cap_w * 1.4, size.y * 0.82), Vector2(cap_w, size.y * 0.64)), Color(col.darkened(0.3), alpha))
	ci.draw_rect(Rect2(rect.position + Vector2(cap_w * 1.8, size.y * 0.16), Vector2(size.x - cap_w * 3.6, size.y * 0.1)), Color(1, 1, 1, 0.3 * alpha))
	ci.draw_rect(Rect2(rect.position + Vector2(cap_w * 1.8, size.y * 0.7), Vector2(size.x - cap_w * 3.6, size.y * 0.12)), Color(0, 0, 0, 0.16 * alpha))
	var ink: Color = Color(ink_for(col), alpha)
	var fs: int = maxi(1, int(size.y * 0.5))
	if show_symbol:
		draw_symbol(ci, colour, c + Vector2(-size.x * 0.2, 0), size.y * 0.17, ink)
		ci.draw_string(font, Vector2(c.x, c.y + fs * 0.36), str(charge), HORIZONTAL_ALIGNMENT_CENTER, size.x * 0.4, fs, ink)
	else:
		ci.draw_string(font, Vector2(rect.position.x, c.y + fs * 0.36), str(charge), HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, ink)
