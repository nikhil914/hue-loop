extends GutTest


func test_star_count_ends_with_its_sheet() -> void:
	var s: Shell = Shell.new()
	add_child_autofree(s)
	var row: StarRow = Ui.stars(0, 40.0)
	s._fill_stars(row, 3)
	s._show_sheet(row)
	await get_tree().process_frame
	s._close_overlay()
	await wait_seconds(0.5)
	assert_false(is_instance_valid(row), "row is gone")
	assert_engine_error_count(0)
