extends GutTest


func _feed(w: QualityWatch, ms: float, seconds: float) -> PackedStringArray:
	var events: PackedStringArray = PackedStringArray()
	var t: float = 0.0
	while t < seconds:
		var e: String = w.push(ms / 1000.0)
		if e != "":
			events.append(e)
		t += ms / 1000.0
	return events


func test_smooth_play_keeps_the_level() -> void:
	var w: QualityWatch = QualityWatch.new("high")
	assert_eq(_feed(w, 16.0, 30.0).size(), 0)
	assert_eq(w.level_name(), "high")


func test_first_seconds_are_ignored() -> void:
	var w: QualityWatch = QualityWatch.new("high")
	assert_eq(_feed(w, 40.0, 1.9).size(), 0)
	assert_eq(w.level_name(), "high")


func test_slow_frames_step_down_one_level_at_a_time() -> void:
	var w: QualityWatch = QualityWatch.new("high")
	var e: PackedStringArray = _feed(w, 26.0, 7.0)
	assert_eq(e, PackedStringArray(["step_down"]))
	assert_eq(w.level_name(), "balanced")
	_feed(w, 26.0, 8.0)
	assert_eq(w.level_name(), "saver")


func test_never_steps_up_in_a_session() -> void:
	var w: QualityWatch = QualityWatch.new("balanced")
	_feed(w, 8.0, 30.0)
	assert_eq(w.level_name(), "balanced")


func test_offers_simple_board_once() -> void:
	var w: QualityWatch = QualityWatch.new("saver")
	assert_eq(_feed(w, 22.0, 12.0).size(), 0, "under 33 ms on Saver is fine")
	var e: PackedStringArray = _feed(w, 45.0, 30.0)
	assert_eq(e, PackedStringArray(["offer_simple"]))
	var again: QualityWatch = QualityWatch.new("saver", true)
	assert_eq(_feed(again, 45.0, 30.0).size(), 0, "never asked twice")


func test_percentile_not_average() -> void:
	var w: QualityWatch = QualityWatch.new("high")
	w.restart(0.0)
	for i: int in 100:
		w.push(0.010 if i % 10 != 0 else 0.050)
	assert_almost_eq(w.percentile(0.9), 10.0, 0.01)
	assert_almost_eq(w.percentile(0.95), 50.0, 0.01)
