extends GutTest


func test_days_in_a_row() -> void:
	var s: Dictionary = HueStreak.fresh()
	assert_eq(HueStreak.mark(s, 100), "done")
	assert_eq(HueStreak.mark(s, 100), "", "same day counts once")
	assert_eq(HueStreak.mark(s, 101), "done")
	assert_eq(int(s["current"]), 2)
	assert_eq(int(s["best"]), 2)
	assert_eq(int(s["total"]), 2)


func test_freeze_covers_a_missed_day_kindly() -> void:
	var s: Dictionary = HueStreak.fresh()
	HueStreak.mark(s, 100)
	HueStreak.mark(s, 101)
	assert_eq(HueStreak.mark(s, 103), "freeze:1")
	assert_eq(int(s["current"]), 3)
	assert_eq(int(s["freezes"]), 1)


func test_restart_keeps_best_and_total() -> void:
	var s: Dictionary = HueStreak.fresh()
	for d: int in [100, 101, 102]:
		HueStreak.mark(s, d)
	assert_eq(HueStreak.mark(s, 110), "restart")
	assert_eq(int(s["current"]), 1)
	assert_eq(int(s["best"]), 3)
	assert_eq(int(s["total"]), 4)
	assert_eq(int(s["freezes"]), 2, "freezes are not burned on a restart")
	assert_false(HueStreak.text(s).to_lower().contains("lost"))


func test_clock_moved_back_never_grants_or_punishes() -> void:
	var s: Dictionary = HueStreak.fresh()
	HueStreak.mark(s, 100)
	HueStreak.mark(s, 101)
	var before: Dictionary = s.duplicate()
	assert_eq(HueStreak.mark(s, 99), "")
	assert_eq(HueStreak.settle(s, 99), "")
	assert_eq(s, before)
	assert_eq(HueStreak.mark(s, 102), "done")
	assert_eq(int(s["current"]), 3)


func test_time_zone_hop_counts_one_day_once() -> void:
	var s: Dictionary = HueStreak.fresh()
	HueStreak.mark(s, 100)
	# A flight west reads the same local date again: no extra day.
	assert_eq(HueStreak.mark(s, 100), "")
	# A flight east skips a date: a freeze covers it.
	assert_eq(HueStreak.mark(s, 102), "freeze:1")
	assert_eq(int(s["total"]), 2)


func test_freeze_refills_every_seven_days_played() -> void:
	var s: Dictionary = HueStreak.fresh()
	HueStreak.mark(s, 100)
	HueStreak.mark(s, 102)
	assert_eq(int(s["freezes"]), 1)
	for d: int in range(103, 108):
		HueStreak.mark(s, d)
	assert_eq(int(s["freezes"]), 2, "seventh day played refills one")
	for d: int in range(108, 140):
		HueStreak.mark(s, d)
	assert_eq(int(s["freezes"]), HueStreak.MAX_FREEZES)


func test_read_from_json_floats() -> void:
	var s: Dictionary = HueStreak.read({"current": 3.0, "best": 5.0, "last": 200.0})
	assert_eq(typeof(s["current"]), TYPE_INT)
	assert_eq(int(s["freezes"]), 2)
