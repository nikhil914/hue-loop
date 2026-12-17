extends GutTest

const LETTERS: String = "rgb"


func _game(rows: Array, tray: int = 2, belt: int = 3) -> HueGame:
	var l: HueLevel = HueLevel.new()
	l.rows = PackedStringArray(rows)
	l.lanes = 2
	l.tray = tray
	l.belt = belt
	l.charge = 10
	l.seed = 3
	return HueGame.new(l, LETTERS)


func test_start_busy_after_launch() -> void:
	var g: HueGame = _game(["rrgg", "ggrr"])
	assert_eq(HueCoach.lane_block(g, 0), HueCoach.Block.NONE)
	g.launch_lane(0)
	assert_eq(HueCoach.lane_block(g, 1), HueCoach.Block.START_BUSY)
	g.step()
	assert_eq(HueCoach.lane_block(g, 1), HueCoach.Block.NONE)


func test_belt_full() -> void:
	var g: HueGame = _game(["rrgg", "ggrr"], 2, 1)
	g.launch_lane(0)
	g.step()
	assert_eq(HueCoach.lane_block(g, 1), HueCoach.Block.BELT_FULL)
	assert_ne(HueCoach.block_text(HueCoach.Block.BELT_FULL), "")


func test_empty_lane_and_tray() -> void:
	var g: HueGame = _game(["r"])
	g.lanes[1] = []
	assert_eq(HueCoach.lane_block(g, 1), HueCoach.Block.EMPTY)
	assert_eq(HueCoach.tray_block(g, 0), HueCoach.Block.EMPTY)


func test_block_matches_can_launch() -> void:
	var g: HueGame = _game(["rgbrgb", "bgrbgr"], 3, 2)
	for k: int in 30:
		for i: int in g.lanes.size():
			assert_eq(HueCoach.lane_block(g, i) == HueCoach.Block.NONE, g.can_launch_lane(i))
		for i: int in g.tray.size():
			assert_eq(HueCoach.tray_block(g, i) == HueCoach.Block.NONE, g.can_launch_tray(i))
		if k % 4 == 0:
			g.launch_lane(k % 2)
		g.step()


func test_tray_pressure_and_text() -> void:
	var g: HueGame = _game(["r"], 2)
	assert_eq(HueCoach.tray_pressure(g), 0)
	assert_eq(HueCoach.tray_text(g), "Tray: 2 slots free")
	g.tray.append(HueGame.Roller.new(1, 2))
	assert_eq(HueCoach.tray_pressure(g), 1)
	assert_eq(HueCoach.tray_text(g), "Tray: 1 slot left")
	g.tray.append(HueGame.Roller.new(1, 2))
	assert_eq(HueCoach.tray_pressure(g), 2)


func test_overflow_roller_named() -> void:
	var g: HueGame = _game(["g"], 1)
	g.tray.append(HueGame.Roller.new(2, 1))
	g.lanes[0] = [HueGame.Roller.new(0, 2)]
	g.launch_lane(0)
	var belt_before: Array = []
	while g.state == HueGame.State.PLAYING:
		belt_before = g.belt.duplicate()
		g.step()
	assert_eq(g.state, HueGame.State.LOST)
	var r: HueGame.Roller = HueCoach.overflow_roller(belt_before, g)
	assert_not_null(r)
	assert_eq(r.colour, 0)
	assert_eq(HueCoach.loss_text(r, PackedStringArray(["red", "green", "blue"])), "A red roller, 2 paint had no free slot.")


func test_colour_left_sorted() -> void:
	var g: HueGame = _game(["bbr", "g.."])
	assert_eq(HueCoach.colour_left(g).keys(), [0, 1, 2])
	assert_eq(HueCoach.colour_left(g)[2], 2)
