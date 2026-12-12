class_name HueBoard
extends RefCounted
## Grid of colour tiles. The conveyor has 2W + 2H stops; each stop looks straight across the board.
## Stops run along the bottom (looking up), the right (looking left), the top (looking down)
## and the left (looking right), so a roller circles the board clockwise as seen on screen.

const EMPTY: int = -1
const PIN: int = -2

var w: int = 0
var h: int = 0
var cells: PackedInt32Array = PackedInt32Array()


static func from_rows(rows: PackedStringArray, letters: String) -> HueBoard:
	var b: HueBoard = HueBoard.new()
	b.h = rows.size()
	for r: String in rows:
		b.w = maxi(b.w, r.length())
	b.cells.resize(b.w * b.h)
	b.cells.fill(EMPTY)
	for y: int in b.h:
		var row: String = rows[y]
		for x: int in row.length():
			var ch: String = row[x]
			if ch == "#":
				b.cells[y * b.w + x] = PIN
			elif ch != ".":
				var idx: int = letters.find(ch)
				assert(idx >= 0, "unknown colour letter %s" % ch)
				b.cells[y * b.w + x] = idx
	b.refresh_pins()
	return b


func at(c: Vector2i) -> int:
	return cells[c.y * w + c.x]


func set_at(c: Vector2i, v: int) -> void:
	cells[c.y * w + c.x] = v


func stop_count() -> int:
	return 2 * w + 2 * h


## Cells seen from a stop, nearest first.
func stop_line(stop: int) -> Array[Vector2i]:
	var line: Array[Vector2i] = []
	if stop < w:
		for y: int in range(h - 1, -1, -1):
			line.append(Vector2i(stop, y))
	elif stop < w + h:
		var y: int = h - 1 - (stop - w)
		for x: int in range(w - 1, -1, -1):
			line.append(Vector2i(x, y))
	elif stop < 2 * w + h:
		var x: int = w - 1 - (stop - w - h)
		for y: int in h:
			line.append(Vector2i(x, y))
	else:
		var y: int = stop - 2 * w - h
		for x: int in w:
			line.append(Vector2i(x, y))
	return line


## First non-empty cell seen from a stop, or (-1, -1).
func first_visible(stop: int) -> Vector2i:
	for c: Vector2i in stop_line(stop):
		if at(c) != EMPTY:
			return c
	return Vector2i(-1, -1)


func clear_cell(c: Vector2i) -> void:
	set_at(c, EMPTY)
	refresh_pins()


## A pin vanishes once no colour tile touches it.
func refresh_pins() -> void:
	for y: int in h:
		for x: int in w:
			var c: Vector2i = Vector2i(x, y)
			if at(c) == PIN and not _touches_colour(c):
				set_at(c, EMPTY)


func _touches_colour(c: Vector2i) -> bool:
	for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var n: Vector2i = c + d
		if n.x >= 0 and n.y >= 0 and n.x < w and n.y < h and at(n) >= 0:
			return true
	return false


func colour_counts() -> Dictionary:
	var counts: Dictionary = {}
	for v: int in cells:
		if v >= 0:
			counts[v] = int(counts.get(v, 0)) + 1
	return counts


func tiles_left() -> int:
	var n: int = 0
	for v: int in cells:
		if v >= 0:
			n += 1
	return n
