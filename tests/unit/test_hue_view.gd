extends GutTest

var levels: HueLevelSet = load("res://data/levels.tres")


func _view(index: int) -> HueView:
	var v: HueView = HueView.new()
	v.setup(levels.levels[index], levels, index)
	v.size = Vector2(1000, 1700)
	add_child_autofree(v)
	return v


func test_buttons_match_level() -> void:
	for i: int in levels.levels.size():
		var lvl: HueLevel = levels.levels[i]
		var v: HueView = _view(i)
		assert_eq(v.lane_buttons.size(), lvl.lanes)
		assert_eq(v.tray_buttons.size(), lvl.tray)


func test_buttons_have_names_and_size() -> void:
	var v: HueView = _view(2)
	for b: HueRollerButton in v.lane_buttons:
		assert_true(b.accessibility_name.begins_with("Lane "))
		assert_true(b.custom_minimum_size.y >= 126.0, "touch target at least 48 dp")
	for b: HueRollerButton in v.tray_buttons:
		assert_eq(b.accessibility_name.right(5), "empty")
		assert_true(b.custom_minimum_size.y >= 126.0)
	assert_true(v.board.accessibility_name.begins_with("Fish picture"))


func test_lane_launch_updates_view() -> void:
	var v: HueView = _view(0)
	var waiting: int = v.game.lanes[0].size()
	v._try_lane(0)
	assert_eq(v.game.lanes[0].size(), waiting - 1)
	assert_eq(v.game.belt.size(), 1)
	v._try_lane(1)
	assert_eq(v.game.belt.size(), 1, "second launch refused while the start is busy")
	assert_eq(v.message.text, HueCoach.block_text(HueCoach.Block.START_BUSY))


func test_restart_resets_game_and_hints() -> void:
	var v: HueView = _view(0)
	v._try_lane(0)
	v.show_hint()
	v.restart()
	assert_true(v.game.belt.is_empty())
	assert_eq(v.hints_left, HueView.HINTS_PER_TRY)
	assert_eq(v.game.board.tiles_left(), int(v.progress.max_value))


func test_symbols_distinct_per_colour() -> void:
	var seen: Dictionary = {}
	for i: int in levels.colors.size():
		seen[HueArt.symbol_of(i)] = true
	assert_eq(seen.size(), levels.colors.size())
	assert_eq(HueArt.NAMES.size(), levels.letters.length())
