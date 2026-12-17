extends GutTest

const LETTERS: String = "rgb"


func _level(rows: Array, lanes: int = 2, tray: int = 2) -> HueLevel:
	var l: HueLevel = HueLevel.new()
	l.rows = PackedStringArray(rows)
	l.lanes = lanes
	l.tray = tray
	l.belt = 3
	l.charge = 10
	l.seed = 7
	return l


func test_copy_is_deep() -> void:
	var g: HueGame = HueGame.new(_level(["rg", "gr"]), LETTERS)
	var c: HueGame = HueHint.copy(g)
	c.launch_lane(0)
	for i: int in c.board.stop_count():
		c.step()
	assert_eq(g.board.tiles_left(), 4, "original board untouched")
	assert_true(g.belt.is_empty(), "original belt untouched")
	assert_ne(c.board.tiles_left(), 4)


func test_prefers_roller_that_wipes() -> void:
	var g: HueGame = HueGame.new(_level(["rr", "rr"]), LETTERS)
	g.lanes[0] = [HueGame.Roller.new(1, 2)]
	g.lanes[1] = [HueGame.Roller.new(0, 4)]
	var best: Dictionary = HueHint.best(g)
	assert_eq(best["from"], "lane")
	assert_eq(best["index"], 1)
	assert_eq(best["wiped"], 4)


func test_avoids_overflow_when_another_move_exists() -> void:
	var g: HueGame = HueGame.new(_level(["rg"], 2, 1), LETTERS)
	g.tray.append(HueGame.Roller.new(2, 1))
	g.lanes[0] = [HueGame.Roller.new(2, 3)]
	g.lanes[1] = [HueGame.Roller.new(0, 1)]
	var best: Dictionary = HueHint.best(g)
	assert_false(best.is_empty())
	assert_false(best["from"] == "lane" and best["index"] == 0, "blue roller would overflow the tray")


func test_none_when_belt_entry_busy() -> void:
	var g: HueGame = HueGame.new(_level(["rr", "rr"]), LETTERS)
	g.launch_lane(0)
	assert_true(HueHint.best(g).is_empty())


func test_hint_does_not_change_game() -> void:
	var g: HueGame = HueGame.new(_level(["rgb", "bgr"]), LETTERS)
	var cells: PackedInt32Array = g.board.cells.duplicate()
	var lane_sizes: Array[int] = []
	for lane: Array in g.lanes:
		lane_sizes.append(lane.size())
	HueHint.best(g)
	assert_eq(g.board.cells, cells)
	for i: int in g.lanes.size():
		assert_eq(g.lanes[i].size(), lane_sizes[i])
	assert_eq(g.state, HueGame.State.PLAYING)
