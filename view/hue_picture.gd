class_name HuePicture
extends Control
## Small drawing of a level picture for the level map and gallery.

var level: HueLevel
var level_set: HueLevelSet
## 0 locked (nothing), 1 silhouette, 2 full colour.
var reveal: int = 2
## Gallery style: chunky bevelled tiles in a wooden frame.
var framed: bool = false
## Cells of an unfinished board, row by row. Wiped cells fade back to the silhouette.
var cells: PackedInt32Array = PackedInt32Array()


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
	var area: Rect2 = Rect2(Vector2.ZERO, size)
	if framed:
		var side: float = minf(size.x, size.y)
		var frame: Rect2 = Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side))
		var wood: StyleBoxFlat = Ui.box(Color("#c08347"), int(side * 0.06))
		wood.border_color = Color("#e6ad6c")
		wood.border_width_top = 3
		draw_style_box(wood, frame)
		draw_style_box(Ui.box(HueLooks.BASE, int(side * 0.03)), frame.grow(-side * 0.08))
		area = frame.grow(-side * 0.11)
	var cell: float = minf(area.size.x / w, area.size.y / h)
	var origin: Vector2 = area.position + (area.size - Vector2(w, h) * cell) * 0.5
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
			var wiped: bool = not cells.is_empty() and cells[y * w + x] == HueBoard.EMPTY
			if wiped:
				col = Color(Ui.LINE, 0.4)
			var r: Rect2 = Rect2(origin + Vector2(x, y) * cell, Vector2(cell, cell)).grow(-cell * 0.06)
			draw_rect(r, col)
			if framed and reveal == 2 and not wiped:
				draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.18)), Color(1, 1, 1, 0.22))
				draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.78), Vector2(r.size.x, r.size.y * 0.22)), Color(0, 0, 0, 0.25))
