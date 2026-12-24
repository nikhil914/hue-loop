class_name IconButton
extends Button
## Button with an icon drawn in code, so no font needs symbol glyphs.

var icon_name: String = "":
	set(v):
		icon_name = v
		queue_redraw()
var icon_color: Color = Ui.TEXT
## Height of the raised lip, set by Ui.tactile; the icon sinks with the face.
var lip: int = 0
var badge: String = "":
	set(v):
		badge = v
		queue_redraw()


func _draw() -> void:
	var sunk: bool = get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
	var shift: float = lip * (0.4 if sunk else -0.5)
	var c: Vector2 = size * 0.5 + Vector2(0, shift)
	var r: float = minf(size.x, size.y) * 0.26
	var col: Color = icon_color if not disabled else Ui.MUTED
	var w: float = maxf(4.0, r * 0.22)
	draw_icon(self, icon_name, c, r, col, w)
	if badge != "":
		var bc: Vector2 = Vector2(size.x - r * 0.75, r * 0.75 + maxf(shift, 0.0))
		draw_circle(bc, r * 0.52, Ui.GOLD if not disabled else Ui.MUTED)
		var font: Font = get_theme_default_font()
		var fs: int = int(r * 0.7)
		draw_string(font, bc + Vector2(-r, fs * 0.36), badge, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Ui.BG)


static func draw_icon(ci: CanvasItem, name: String, c: Vector2, r: float, col: Color, w: float) -> void:
	match name:
		"back":
			ci.draw_polyline(PackedVector2Array([c + Vector2(r * 0.35, -r * 0.8), c + Vector2(-r * 0.45, 0), c + Vector2(r * 0.35, r * 0.8)]), col, w * 1.2, true)
		"restart":
			ci.draw_arc(c, r * 0.75, deg_to_rad(-60.0), deg_to_rad(240.0), 28, col, w, true)
			var tip: Vector2 = c + Vector2(cos(deg_to_rad(-60.0)), sin(deg_to_rad(-60.0))) * r * 0.75
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-r * 0.4, -r * 0.1), tip + Vector2(r * 0.25, -r * 0.35), tip + Vector2(r * 0.1, r * 0.35)]), col)
		"hint":
			ci.draw_circle(c + Vector2(0, -r * 0.2), r * 0.55, col, false, w, true)
			ci.draw_line(c + Vector2(-r * 0.28, r * 0.55), c + Vector2(r * 0.28, r * 0.55), col, w, true)
			ci.draw_line(c + Vector2(-r * 0.2, r * 0.85), c + Vector2(r * 0.2, r * 0.85), col, w, true)
			ci.draw_line(c + Vector2(0, -r * 0.45), c + Vector2(0, r * 0.05), col, w * 0.8, true)
		"help":
			ci.draw_arc(c + Vector2(0, -r * 0.35), r * 0.42, deg_to_rad(180.0), deg_to_rad(400.0), 20, col, w, true)
			ci.draw_line(c + Vector2(r * 0.12, -r * 0.0), c + Vector2(0, r * 0.3), col, w, true)
			ci.draw_circle(c + Vector2(0, r * 0.75), w * 0.75, col)
		"speed":
			for k: int in 2:
				var o: Vector2 = c + Vector2((k - 0.5) * r * 0.8, 0)
				ci.draw_colored_polygon(PackedVector2Array([o + Vector2(-r * 0.4, -r * 0.6), o + Vector2(r * 0.4, 0), o + Vector2(-r * 0.4, r * 0.6)]), col)
		"slow":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.4, -r * 0.65), c + Vector2(r * 0.55, 0), c + Vector2(-r * 0.4, r * 0.65)]), col)
		"lock":
			ci.draw_rect(Rect2(c + Vector2(-r * 0.6, -r * 0.1), Vector2(r * 1.2, r * 0.95)), col)
			ci.draw_arc(c + Vector2(0, -r * 0.1), r * 0.4, PI, TAU, 16, col, w, true)
		"gallery":
			ci.draw_rect(Rect2(c - Vector2(r * 0.8, r * 0.65), Vector2(r * 1.6, r * 1.3)), col, false, w)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.6, r * 0.45), c + Vector2(-r * 0.1, -r * 0.2), c + Vector2(r * 0.25, r * 0.2), c + Vector2(r * 0.45, 0.0), c + Vector2(r * 0.65, r * 0.45)]), col)
		"settings":
			for k: int in 3:
				var y: float = (k - 1) * r * 0.6
				ci.draw_line(c + Vector2(-r * 0.8, y), c + Vector2(r * 0.8, y), col, w, true)
				ci.draw_circle(c + Vector2((k - 1) * r * 0.45, y), w * 1.3, col)
		_:
			ci.draw_circle(c, r * 0.3, col)
