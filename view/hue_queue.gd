class_name HueQueue
extends Control
## The rollers waiting behind a lane front, as small chips, with "+N" for the rest.

const SHOW: int = 3

var rollers: Array = []:
	set(v):
		rollers = v
		queue_redraw()
var colors: PackedColorArray


func _draw() -> void:
	var font: Font = get_theme_default_font()
	var n: int = rollers.size() - 1
	if n <= 0:
		draw_string(font, Vector2(0, size.y * 0.5 + Ui.FONT_TINY * 0.35), "empty" if rollers.is_empty() else "last", HORIZONTAL_ALIGNMENT_CENTER, size.x, Ui.FONT_TINY, Ui.MUTED)
		return
	var shown: int = mini(n, SHOW)
	var chip: Vector2 = Vector2(minf(size.x / (SHOW + 1.2), size.y * 1.6), size.y * 0.8)
	var total_w: float = chip.x * shown + (Ui.GAP_S * (shown - 1))
	var extra: int = n - shown
	if extra > 0:
		total_w += chip.x * 0.9
	var x: float = (size.x - total_w) * 0.5
	for k: int in shown:
		var r: HueGame.Roller = rollers[k + 1]
		HueArt.draw_roller(self, HueArt.bold_font(), Vector2(x + chip.x * 0.5, size.y * 0.5), chip, r.colour, colors[r.colour], r.charge, 0.85, false)
		x += chip.x + Ui.GAP_S
	if extra > 0:
		draw_string(font, Vector2(x - Ui.GAP_S * 0.5, size.y * 0.5 + Ui.FONT_TINY * 0.35), "+%d" % extra, HORIZONTAL_ALIGNMENT_CENTER, chip.x, Ui.FONT_TINY, Ui.MUTED)
