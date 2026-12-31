class_name Medal
extends Control
## Award medal: grey until earned, then bronze, silver and gold, with a dot per tier.

const METALS: Array[Color] = [Color("#d98a4e"), Color("#cfd8ea"), Color("#ffd23f")]

var tier: int = 0
var tiers: int = 3


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c: Vector2 = Vector2(size.x * 0.5, size.y * 0.42)
	var r: float = minf(size.x * 0.44, size.y * 0.38)
	var face: Color = Color(Ui.LINE, 0.6)
	if tier > 0:
		face = METALS[2] if tier >= tiers else METALS[tier - 1]
	draw_circle(c + Vector2(0, 7), r, face.darkened(0.45), true, -1.0, true)
	draw_circle(c, r, face, true, -1.0, true)
	draw_circle(c, r * 0.78, face.darkened(0.16), true, -1.0, true)
	IconButton.draw_icon(self, "trophy" if tier > 0 else "lock", c, r * 0.46, Ui.TEXT if tier > 0 else Color(Ui.MUTED, 0.8), r * 0.1)
	for i: int in tiers:
		draw_circle(Vector2(size.x * 0.5 + (i - (tiers - 1) * 0.5) * 28.0, size.y - 14.0), 9.0, Ui.GOLD if i < tier else Color(Ui.INK, 0.5), true, -1.0, true)
