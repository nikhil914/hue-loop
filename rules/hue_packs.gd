class_name HuePacks
extends RefCounted
## Pictures grouped twelve to a pack by index, and a difficulty tag read from the level's numbers.

const SIZE: int = 12
const NAMES: PackedStringArray = ["First strokes", "Studio", "Workshop", "Masterpieces"]


static func count(levels: int) -> int:
	return ceili(float(levels) / SIZE)


static func of(level: int) -> int:
	return floori(float(level) / SIZE)


static func name_of(pack: int) -> String:
	return NAMES[pack] if pack >= 0 and pack < NAMES.size() else "Pack %d" % (pack + 1)


## First level and one past the last level of a pack.
static func span(pack: int, levels: int) -> Vector2i:
	return Vector2i(pack * SIZE, mini((pack + 1) * SIZE, levels))


static func cleaned(pack: int, cleared: Array[bool]) -> int:
	var n: int = 0
	var s: Vector2i = span(pack, cleared.size())
	for i: int in range(s.x, s.y):
		if cleared[i]:
			n += 1
	return n


## "", "Tricky" or "Hard": more lanes and colours, a smaller tray and pins all add up.
static func tag(level: HueLevel) -> String:
	var seen: Dictionary = {}
	var pins: bool = false
	for row: String in level.rows:
		for ch: String in row:
			if ch == "#":
				pins = true
			elif ch != ".":
				seen[ch] = true
	var points: int = (level.lanes - 2) + (5 - level.tray) + (1 if pins else 0) + (1 if seen.size() >= 4 else 0)
	if points >= 5:
		return "Hard"
	return "Tricky" if points >= 4 else ""
