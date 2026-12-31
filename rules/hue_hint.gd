class_name HueHint
extends RefCounted
## Picks the launch that wipes the most tiles this lap without overflowing the tray.
## Works on a copy of the game, so the real one is untouched.

const NONE: Dictionary = {}


## Returns {"from": "lane" or "tray", "index": int, "wiped": int} or an empty dictionary.
static func best(game: HueGame) -> Dictionary:
	if game.state != HueGame.State.PLAYING or not game.entry_free():
		return NONE
	var best_move: Dictionary = NONE
	var best_score: float = -INF
	for i: int in game.lanes.size():
		if game.can_launch_lane(i):
			var s: float = _score(game, "lane", i)
			if s > best_score:
				best_score = s
				best_move = {"from": "lane", "index": i, "wiped": floori(s / 100.0)}
	for i: int in game.tray.size():
		if game.can_launch_tray(i):
			var s: float = _score(game, "tray", i)
			if s > best_score:
				best_score = s
				best_move = {"from": "tray", "index": i, "wiped": floori(s / 100.0)}
	return best_move


## True when following the hints from the start, one roller at a time, clears the picture.
static func can_win(level: HueLevel, letters: String) -> bool:
	var g: HueGame = HueGame.new(level, letters)
	var moves: int = 500
	while moves > 0 and g.state == HueGame.State.PLAYING:
		moves -= 1
		var m: Dictionary = best(g)
		if m.is_empty():
			return false
		if m["from"] == "lane":
			g.launch_lane(m["index"])
		else:
			g.launch_tray(m["index"])
		while g.state == HueGame.State.PLAYING and not g.belt.is_empty():
			g.step()
	return g.state == HueGame.State.WON


## Score: wiped tiles first, then an empty roller, then a smaller tray. Losing is worst.
static func _score(game: HueGame, from: String, index: int) -> float:
	var g: HueGame = copy(game)
	var before: int = g.board.tiles_left()
	var r: HueGame.Roller = g.lanes[index].front() if from == "lane" else g.tray[index]
	if from == "lane":
		g.launch_lane(index)
	else:
		g.launch_tray(index)
	var guard: int = g.board.stop_count() + 1
	while guard > 0 and g.state == HueGame.State.PLAYING and g.belt.has(r):
		g.step()
		guard -= 1
	if g.state == HueGame.State.LOST:
		return -1000.0
	var wiped: int = before - g.board.tiles_left()
	var score: float = wiped * 100.0
	if g.state == HueGame.State.WON:
		score += 50.0
	if r.charge == 0:
		score += 20.0
	score -= g.tray.size()
	return score


## True when the rollers already riding clean the picture with nothing more sent out.
static func will_finish(game: HueGame) -> bool:
	if game.state != HueGame.State.PLAYING or game.belt.is_empty():
		return false
	var paint: int = 0
	for r: HueGame.Roller in game.belt:
		paint += r.charge
	if paint < game.board.tiles_left():
		return false
	var g: HueGame = copy(game)
	var guard: int = g.board.stop_count() + 1
	while guard > 0 and g.state == HueGame.State.PLAYING and not g.belt.is_empty():
		g.step()
		guard -= 1
	return g.state == HueGame.State.WON


## Deep copy of a game: board, lanes, tray and belt rollers.
static func copy(game: HueGame) -> HueGame:
	var g: HueGame = HueGame.new(HueLevel.new(), "")
	var b: HueBoard = HueBoard.new()
	b.w = game.board.w
	b.h = game.board.h
	b.cells = game.board.cells.duplicate()
	g.board = b
	g.lanes = []
	for lane: Array in game.lanes:
		var out: Array = []
		for r: HueGame.Roller in lane:
			out.append(_copy_roller(r))
		g.lanes.append(out)
	g.tray.clear()
	for r: HueGame.Roller in game.tray:
		g.tray.append(_copy_roller(r))
	g.belt.clear()
	for r: HueGame.Roller in game.belt:
		g.belt.append(_copy_roller(r))
	g.tray_size = game.tray_size
	g.belt_size = game.belt_size
	g.state = game.state
	g.most_in_tray = game.most_in_tray
	g.tray_was_full = game.tray_was_full
	return g


static func _copy_roller(r: HueGame.Roller) -> HueGame.Roller:
	var c: HueGame.Roller = HueGame.Roller.new(r.colour, r.charge)
	c.stop = r.stop
	c.travelled = r.travelled
	return c
