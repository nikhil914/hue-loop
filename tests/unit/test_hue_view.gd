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


func test_play_controls_meet_the_touch_floor() -> void:
	for index: int in [0, 10]:
		var v: HueView = _view(index)
		await get_tree().process_frame
		for b: Button in [v.hint_button, v.speed_button] + v.tray_buttons + v.lane_buttons:
			assert_gte(b.size.x, float(Ui.TOUCH), "%s width" % b.accessibility_name)
			assert_gte(b.size.y, float(Ui.TOUCH), "%s height" % b.accessibility_name)


func test_messages_and_offers_never_move_the_board() -> void:
	var v: HueView = _view(10)
	await get_tree().process_frame
	var at: Rect2 = v.board.get_rect()
	v.toast("Grey pins block the view. They melt when the tiles round them are gone, however long this line gets to be.")
	await get_tree().process_frame
	assert_eq(v.board.get_rect(), at, "toast")
	v._offer_simple()
	await get_tree().process_frame
	assert_eq(v.board.get_rect(), at, "offer")
	assert_true(v.board.get_global_rect().encloses(v._offer.get_global_rect()), "offer sits on the board")
	v._close_offer()


func test_rollers_dim_while_the_belt_is_full() -> void:
	var v: HueView = _view(10)
	assert_false(v.lane_buttons[0].waiting)
	while v.game.belt.size() < v.game.belt_size:
		v.game.belt.append(HueGame.Roller.new(0, 3))
	v._refresh()
	assert_true(v.lane_buttons[0].waiting)
	assert_false(v.lane_buttons[0].disabled, "a tap still explains the wait")
