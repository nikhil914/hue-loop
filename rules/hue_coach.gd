class_name HueCoach
extends RefCounted
## Plain-language reads of a HueGame for the HUD, toasts and screen readers.

enum Block { NONE, ENDED, EMPTY, BELT_FULL, START_BUSY }


static func lane_block(game: HueGame, i: int) -> Block:
	if game.state != HueGame.State.PLAYING:
		return Block.ENDED
	if i < 0 or i >= game.lanes.size() or game.lanes[i].is_empty():
		return Block.EMPTY
	return _belt_block(game)


static func tray_block(game: HueGame, i: int) -> Block:
	if game.state != HueGame.State.PLAYING:
		return Block.ENDED
	if i < 0 or i >= game.tray.size():
		return Block.EMPTY
	return _belt_block(game)


static func _belt_block(game: HueGame) -> Block:
	if game.belt.size() >= game.belt_size:
		return Block.BELT_FULL
	if not game.entry_free():
		return Block.START_BUSY
	return Block.NONE


static func block_text(b: Block) -> String:
	match b:
		Block.BELT_FULL:
			return "Belt full: wait for a roller to finish its lap"
		Block.START_BUSY:
			return "Start is busy: wait for the last roller to move off"
		Block.EMPTY:
			return "Nothing to send from here"
	return ""


static func tray_free(game: HueGame) -> int:
	return game.tray_size - game.tray.size()


## 0 calm, 1 one slot left, 2 full.
static func tray_pressure(game: HueGame) -> int:
	var free: int = tray_free(game)
	if free <= 0:
		return 2
	return 1 if free == 1 else 0


static func tray_text(game: HueGame) -> String:
	var free: int = tray_free(game)
	if free <= 0:
		return "Tray full"
	if free == 1:
		return "Tray: 1 slot left"
	return "Tray: %d slots free" % free


## Count of tiles per colour still on the board, ordered by colour id.
static func colour_left(game: HueGame) -> Dictionary:
	var counts: Dictionary = game.board.colour_counts()
	var keys: Array = counts.keys()
	keys.sort()
	var out: Dictionary = {}
	for k: int in keys:
		out[k] = counts[k]
	return out


static func roller_text(r: HueGame.Roller, names: PackedStringArray) -> String:
	var name: String = names[r.colour] if r.colour < names.size() else "colour %d" % r.colour
	if r.charge <= 0:
		return "empty %s roller" % name
	return "%s roller, %d paint" % [name, r.charge]


## The roller that left the belt with paint but is in neither the belt nor the tray now.
static func overflow_roller(belt_before: Array, game: HueGame) -> HueGame.Roller:
	for r: HueGame.Roller in belt_before:
		if r.charge > 0 and not game.belt.has(r) and not game.tray.has(r):
			return r
	return null


## Why the game was lost, naming the roller that had nowhere to go when known.
static func loss_text(r: HueGame.Roller, names: PackedStringArray) -> String:
	if r == null:
		return "A roller with paint left had no free slot."
	return "A %s had no free slot." % roller_text(r, names)
