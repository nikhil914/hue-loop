extends GutTest


func _c(values: Array) -> Array[bool]:
	var out: Array[bool] = []
	for v: bool in values:
		out.append(v)
	return out


func test_only_first_open_at_start() -> void:
	assert_eq(Progress.open_levels(_c([false, false, false, false])), _c([true, false, false, false]))
	assert_eq(Progress.current(_c([false, false, false, false])), 0)


func test_window_opens_two_after_first_clear() -> void:
	assert_eq(Progress.open_levels(_c([true, false, false, false])), _c([true, true, true, false]))


func test_clearing_any_open_level_moves_window() -> void:
	assert_eq(Progress.open_levels(_c([true, false, true, false, false])), _c([true, true, true, true, false]))
	assert_eq(Progress.current(_c([true, false, true, false, false])), 1)


func test_cleared_levels_always_open() -> void:
	var open: Array[bool] = Progress.open_levels(_c([false, false, true]))
	assert_true(open[2])


func test_all_cleared_current_is_last() -> void:
	assert_eq(Progress.current(_c([true, true, true])), 2)


func test_never_more_than_window_waiting() -> void:
	for mask: int in 64:
		var cleared: Array[bool] = []
		for i: int in 6:
			cleared.append((mask >> i) & 1 == 1)
		var open: Array[bool] = Progress.open_levels(cleared)
		var waiting: int = 0
		for i: int in 6:
			if open[i] and not cleared[i] and i > 0 and not cleared[i - 1]:
				waiting += 1
		assert_true(waiting <= Progress.OPEN_WINDOW)
