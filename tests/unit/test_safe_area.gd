extends GutTest

const CANVAS: Vector2 = Vector2(1080, 2400)


func test_no_reading_keeps_the_page_margin() -> void:
	var plain: Vector4i = Vector4i(Ui.PAD, Ui.PAD, Ui.PAD, Ui.PAD)
	assert_eq(Ui.safe_margins(Vector2.ZERO, Rect2(), CANVAS, 0.0), plain)
	assert_eq(Ui.safe_margins(Vector2(1080, 2400), Rect2(), CANVAS, 0.0), plain)


func test_cutout_and_gesture_bar_are_scaled_to_the_canvas() -> void:
	# 1440 px wide phone: every screen pixel is 0.75 canvas units.
	var m: Vector4i = Ui.safe_margins(Vector2(1440, 3200), Rect2(0, 120, 1440, 3080), CANVAS, 84.0)
	assert_eq(m.y, 90 + Ui.GAP_S, "below the cutout")
	assert_eq(m.w, 63, "above the swipe bar")
	assert_eq(m.x, Ui.PAD)


func test_reported_bottom_inset_wins_when_larger() -> void:
	var m: Vector4i = Ui.safe_margins(Vector2(1080, 2400), Rect2(0, 0, 1080, 2256), CANVAS, 63.0)
	assert_eq(m.w, 144)


func test_bad_reading_cannot_squash_the_page() -> void:
	var m: Vector4i = Ui.safe_margins(Vector2(1080, 2400), Rect2(0, 2000, 1080, 10), CANVAS, 63.0)
	assert_lte(m.y, 300 + Ui.GAP_S)
	assert_lte(m.w, 300)


func test_shell_applies_and_updates_margins() -> void:
	var s: Shell = Shell.new()
	add_child_autofree(s)
	assert_eq(s._root.get_theme_constant("margin_top"), Ui.PAD, "no cutout on a desktop")
	s.apply_safe_area(Vector2(1080, 2400), Rect2(0, 100, 1080, 2300), 63.0)
	assert_gt(s._root.get_theme_constant("margin_top"), Ui.PAD)
	assert_gt(s._root.get_theme_constant("margin_bottom"), Ui.PAD)
