extends GutTest
## A finger must move every page, wherever the drag starts, and must not press what it started on.

const PAGES: PackedStringArray = ["show_title", "show_levels", "show_gallery", "show_looks", "show_stats", "show_settings"]

var main: Shell
var _kept: Dictionary


func before_each() -> void:
	_kept = Save.data.duplicate(true)
	Save.data["stars"] = {"0": 3, "1": 3, "2": 2}
	Save.data["graphics"] = "simple"
	Save.data["reduce_motion"] = true
	main = load("res://main.tscn").instantiate()
	add_child_autofree(main)
	# A short phone, so every page is longer than its window.
	main.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main.size = Vector2(1080, 1300)
	await wait_process_frames(2)


func after_each() -> void:
	Save.data = _kept
	Save.flush()


func _button(at: Vector2, down: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	e.position = at
	e.global_position = at
	get_viewport().push_input(e, true)


func _drag(from: Vector2, by: Vector2) -> void:
	_button(from, true)
	for i: int in 8:
		var m: InputEventMouseMotion = InputEventMouseMotion.new()
		m.position = from + by * (i + 1) / 8.0
		m.global_position = m.position
		m.relative = by / 8.0
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(m, true)
		await wait_process_frames(1)
	_button(from + by, false)
	await wait_process_frames(2)


func _first(kind: String, under: Node) -> Control:
	for n: Node in under.find_children("*", "Control", true, false):
		if n.is_class(kind) or (n.get_script() != null and (n.get_script() as Script).get_global_name() == kind):
			return n as Control
	return null


func test_nothing_on_a_page_stops_a_drag() -> void:
	for page: String in PAGES:
		main.call(page)
		await wait_process_frames(1)
		for n: Node in main._scroll.find_children("*", "Control", true, false):
			if n is ScrollBar:
				continue
			assert_ne((n as Control).mouse_filter, Control.MOUSE_FILTER_STOP, "%s: %s" % [page, n])


func test_drag_on_a_settings_row_scrolls_and_does_not_switch_it() -> void:
	main.show_settings()
	await wait_process_frames(2)
	var row: SwitchRow = _first("SwitchRow", main._scroll) as SwitchRow
	var before: bool = row.on
	await _drag(row.get_global_rect().get_center(), Vector2(0, -200))
	assert_gt(main._scroll.scroll_vertical, 100)
	assert_eq(row.on, before, "the row was not switched")


func test_drag_on_a_button_and_a_card_scrolls() -> void:
	main.show_looks()
	await wait_process_frames(2)
	var kept: String = JSON.stringify(Save.data.get("looks"))
	var card: Button = _first("Button", main._scroll) as Button
	await _drag(card.get_global_rect().get_center(), Vector2(0, -160))
	assert_gt(main._scroll.scroll_vertical, 80)
	assert_eq(JSON.stringify(Save.data.get("looks")), kept)
	main.show_stats()
	await wait_process_frames(2)
	var panel: Control = _first("PanelContainer", main._scroll)
	await _drag(panel.get_global_rect().get_center(), Vector2(0, -160))
	assert_gt(main._scroll.scroll_vertical, 80)


func test_tap_with_a_wobble_still_switches() -> void:
	main.show_settings()
	await wait_process_frames(2)
	var row: SwitchRow = _first("SwitchRow", main._scroll) as SwitchRow
	var before: bool = row.on
	await _drag(row.get_global_rect().get_center(), Vector2(3, -14))
	assert_ne(row.on, before)
	assert_eq(main._scroll.scroll_vertical, 0)


func test_licences_follow_the_finger() -> void:
	main.show_licences()
	await wait_process_frames(4)
	var scroll: TouchScroll = _first("TouchScroll", main._overlay) as TouchScroll
	await _drag(scroll.get_global_rect().get_center(), Vector2(0, -200))
	assert_gt(scroll.scroll_vertical, 100)


func test_rebuilding_a_page_keeps_its_place() -> void:
	main.show_looks()
	await wait_process_frames(3)
	main._scroll.scroll_vertical = 300
	main.show_looks()
	await wait_process_frames(3)
	assert_eq(main._scroll.scroll_vertical, 300)
	main.show_stats()
	await wait_process_frames(3)
	assert_eq(main._scroll.scroll_vertical, 0, "a new page starts at the top")


func test_map_opens_at_the_current_level_and_has_a_stop_for_each() -> void:
	main.show_levels()
	await wait_process_frames(4)
	var stops: int = 0
	for n: Node in main._scroll.find_children("*", "Button", true, false):
		if n is LevelMap.Stop:
			stops += 1
			if (n as LevelMap.Stop).kind == LevelMap.Stop.Kind.CURRENT:
				assert_eq((n as LevelMap.Stop).number, main.current_level() + 1)
				assert_true(main._scroll.get_global_rect().intersects((n as Control).get_global_rect()), "in view")
	assert_eq(stops, main.level_count())
