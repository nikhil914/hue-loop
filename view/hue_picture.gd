class_name HuePicture
extends Control
## Small drawing of a level picture for the level map and gallery.

var level: HueLevel
var level_set: HueLevelSet
## 0 locked (nothing), 1 silhouette, 2 full colour.
var reveal: int = 2


func _draw() -> void:
	if level == null:
		return
	var rows: PackedStringArray = level.rows
	var h: int = rows.size()
	var w: int = 0
	for r: String in rows:
		w = maxi(w, r.length())
	if w == 0 or h == 0:
		return
	var cell: float = minf(size.x / w, size.y / h)
	var origin: Vector2 = (size - Vector2(w, h) * cell) * 0.5
	for y: int in h:
		var row: String = rows[y]
		for x: int in row.length():
			var ch: String = row[x]
			if ch == ".":
				continue
			var col: Color = level_set.pin_color
			if ch != "#":
				var idx: int = level_set.letters.find(ch)
				col = level_set.colors[idx] if idx >= 0 else Ui.MUTED
			if reveal == 1:
				col = Ui.LINE
			elif reveal == 0:
				col = Color(Ui.LINE, 0.35)
			draw_rect(Rect2(origin + Vector2(x, y) * cell, Vector2(cell, cell)).grow(-cell * 0.06), col)
