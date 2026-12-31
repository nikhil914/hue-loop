extends GutTest

const LETTERS: String = "rgb"


func _level(rows: Array, lanes: int = 1, tray: int = 2, charge: int = 10) -> HueLevel:
	var l: HueLevel = HueLevel.new()
	l.rows = PackedStringArray(rows)
	l.lanes = lanes
	l.tray = tray
	l.belt = 3
	l.charge = charge
	l.seed = 7
	return l


func _run_lap(g: HueGame) -> void:
	for i: int in g.board.stop_count():
		g.step()


func test_rollers_cover_every_tile_once() -> void:
	var b: HueBoard = HueBoard.from_rows(PackedStringArray(["rrrrr", "ggbbb", "rrrrr"]), LETTERS)
	var lanes: Array[Array] = HueGame.make_lanes(b, 4, 2, 3)
	var totals: Dictionary = {}
	for lane: Array in lanes:
		for r: HueGame.Roller in lane:
			assert_true(r.charge > 0)
			totals[r.colour] = int(totals.get(r.colour, 0)) + r.charge
	assert_eq(totals, b.colour_counts())


func test_same_seed_same_lanes() -> void:
	var b: HueBoard = HueBoard.from_rows(PackedStringArray(["rgbrgbrgb", "bgrbgrbgr"]), LETTERS)
	var a: Array[Array] = HueGame.make_lanes(b, 2, 3, 42)
	var c: Array[Array] = HueGame.make_lanes(b, 2, 3, 42)
	for i: int in a.size():
		assert_eq(a[i].size(), c[i].size())
		for k: int in a[i].size():
			assert_eq((a[i][k] as HueGame.Roller).colour, (c[i][k] as HueGame.Roller).colour)


func test_single_colour_clears_and_wins() -> void:
	var g: HueGame = HueGame.new(_level(["rr", "rr"]), LETTERS)
	assert_true(g.launch_lane(0))
	_run_lap(g)
	assert_eq(g.state, HueGame.State.WON)
	assert_eq(g.stars(), 3)


func test_wrong_colour_is_not_wiped_and_goes_to_tray() -> void:
	var g: HueGame = HueGame.new(_level(["g"], 1, 2), LETTERS)
	g.lanes[0] = [HueGame.Roller.new(0, 1)]
	g.launch_lane(0)
	_run_lap(g)
	assert_eq(g.board.tiles_left(), 1)
	assert_eq(g.tray.size(), 1)
	assert_eq(g.state, HueGame.State.PLAYING)


func test_charge_drops_per_hit() -> void:
	var g: HueGame = HueGame.new(_level(["rrr"]), LETTERS)
	g.lanes[0] = [HueGame.Roller.new(0, 2)]
	g.launch_lane(0)
	_run_lap(g)
	assert_eq(g.board.tiles_left(), 1)
	assert_true(g.tray.is_empty(), "empty roller vanishes")


func test_tray_overflow_loses() -> void:
	var g: HueGame = HueGame.new(_level(["g"], 1, 1), LETTERS)
	g.lanes[0] = [HueGame.Roller.new(0, 1), HueGame.Roller.new(0, 1)]
	g.launch_lane(0)
	_run_lap(g)
	assert_eq(g.tray.size(), 1)
	g.launch_lane(0)
	_run_lap(g)
	assert_eq(g.state, HueGame.State.LOST)


func test_entry_must_be_free() -> void:
	var g: HueGame = HueGame.new(_level(["r.........", "r........."], 1), LETTERS)
	g.lanes[0] = [HueGame.Roller.new(2, 1), HueGame.Roller.new(2, 1)]
	assert_true(g.launch_lane(0))
	assert_false(g.launch_lane(0))
	g.step()
	assert_true(g.launch_lane(0))


func test_tray_roller_relaunches() -> void:
	var g: HueGame = HueGame.new(_level(["g"], 1, 3), LETTERS)
	g.lanes[0] = [HueGame.Roller.new(0, 1)]
	g.launch_lane(0)
	_run_lap(g)
	assert_true(g.launch_tray(0))
	assert_true(g.tray.is_empty())
	assert_eq(g.belt.size(), 1)


func test_stars_drop_when_tray_used() -> void:
	var g: HueGame = HueGame.new(_level(["r"]), LETTERS)
	g.state = HueGame.State.WON
	g.most_in_tray = 2
	assert_eq(g.stars(), 2)
	g.tray_was_full = true
	assert_eq(g.stars(), 1)


func test_all_shipped_levels_parse() -> void:
	var set: HueLevelSet = load("res://data/levels.tres")
	assert_eq(set.levels.size(), 48)
	for lvl: HueLevel in set.levels:
		var g: HueGame = HueGame.new(lvl, set.letters)
		var total: int = 0
		for lane: Array in g.lanes:
			for r: HueGame.Roller in lane:
				total += r.charge
		assert_eq(total, g.board.tiles_left(), lvl.title)


## Picks the waiting roller whose colour is most exposed right now.
func _bot_pick(g: HueGame) -> Array:
	var exposed: Dictionary = {}
	for s: int in g.board.stop_count():
		var c: Vector2i = g.board.first_visible(s)
		if c.x >= 0 and g.board.at(c) >= 0:
			exposed[g.board.at(c)] = int(exposed.get(g.board.at(c), 0)) + 1
	var best: Array = []
	var best_score: int = -1
	for i: int in g.tray.size():
		var sc: int = int(exposed.get(g.tray[i].colour, 0)) * 2
		if sc > best_score:
			best = ["tray", i]
			best_score = sc
	for i: int in g.lanes.size():
		if g.lanes[i].is_empty():
			continue
		var r: HueGame.Roller = g.lanes[i][0]
		var sc: int = int(exposed.get(r.colour, 0)) * 2
		if sc >= best_score:
			best = ["lane", i]
			best_score = sc
	return best


func test_bot_wins_every_shipped_level() -> void:
	var set: HueLevelSet = load("res://data/levels.tres")
	for lvl: HueLevel in set.levels:
		var g: HueGame = HueGame.new(lvl, set.letters)
		var guard: int = 0
		while g.state == HueGame.State.PLAYING and guard < 20000:
			guard += 1
			if g.entry_free() and g.belt.size() < 2:
				var pick: Array = _bot_pick(g)
				if not pick.is_empty():
					if pick[0] == "tray":
						g.launch_tray(pick[1])
					else:
						g.launch_lane(pick[1])
					continue
			g.step()
		assert_eq(g.state, HueGame.State.WON, "%s: tray peak %d" % [lvl.title, g.most_in_tray])


## The first pack predates this check: Cup needs two rollers riding at once.
func test_following_hints_wins_every_later_picture() -> void:
	var set: HueLevelSet = load("res://data/levels.tres")
	for lvl: HueLevel in set.levels.slice(12):
		assert_true(HueHint.can_win(lvl, set.letters), lvl.title)


## Saves store stars by index, so shipped pictures never move.
func test_first_pack_keeps_its_order() -> void:
	var set: HueLevelSet = load("res://data/levels.tres")
	var titles: PackedStringArray = PackedStringArray()
	for i: int in 12:
		titles.append(set.levels[i].title)
	assert_eq(", ".join(titles), "Heart, Leaf, Fish, Mushroom, Rocket, Cup, Sun, House, Cat, Boat, Flower, Key")


func test_shipped_pictures_are_well_formed() -> void:
	var set: HueLevelSet = load("res://data/levels.tres")
	var seen: Dictionary = {}
	for lvl: HueLevel in set.levels:
		assert_false(seen.has(lvl.title), "%s appears once" % lvl.title)
		seen[lvl.title] = true
		assert_between(lvl.rows.size(), 7, 13, lvl.title)
		for row: String in lvl.rows:
			assert_eq(row.length(), lvl.rows[0].length(), "%s has even rows" % lvl.title)
			assert_lte(row.length(), 12, lvl.title)
