extends GutTest

const TODAY: String = "2027-01-05"


func _old_save() -> Dictionary:
	# A save written by 1.1.0, read back from JSON (numbers come back as floats).
	return JSON.parse_string('{"version":1,"stars":{"0":3,"1":2},"sound":true,"haptics":false,"tips":["launch","wipe"],"plays":{"0":4,"1":2},"clears":{"0":1,"1":1},"fast":true,"symbols":true,"reduce_motion":false}')


func _win(level: int, launches: int, extra: Dictionary = {}) -> Dictionary:
	var info: Dictionary = {"level": level, "won": true, "stars": 3, "launches": launches, "wiped": {0: 30}, "pins": 0, "best_lap": 3, "most_in_tray": 1, "tray_size": 5, "hints_used": 0, "board_w": 8}
	info.merge(extra, true)
	return info


func test_old_save_keeps_progress_and_gets_defaults() -> void:
	var data: Dictionary = _old_save()
	HueJournal.ensure(data)
	assert_eq(HueJournal.total_stars(data), 5)
	assert_eq(HueJournal.gallery(data), 2)
	assert_true(bool(data["fast"]))
	assert_true(bool(data["symbols"]))
	assert_eq((data["tips"] as Array).size(), 2)
	for key: String in ["daily_results", "goals", "looks", "stats", "best_rollers", "fails"]:
		assert_true(data[key] is Dictionary, key)
	assert_eq(int(data["streak"]["current"]), 0)
	assert_eq(HueLooks.equipped(data["looks"], HueJournal.progress(data)), HueLooks.defaults())
	var again: String = JSON.stringify(data)
	assert_true(JSON.parse_string(again) is Dictionary, "still plain JSON")


func test_save_file_from_1_1_loads() -> void:
	var path: String = Save.PATH
	var keep: String = FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	var keep_data: Dictionary = Save.data.duplicate(true)
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(_old_save()))
	f.close()
	Save.load_data()
	assert_eq(Save.stars(0), 3)
	assert_eq(Save.stars(1), 2)
	assert_true(Save.flag("fast", false))
	HueJournal.ensure(Save.data)
	assert_true(Save.data["streak"] is Dictionary)
	if keep != "":
		var w: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		w.store_string(keep)
		w.close()
	else:
		DirAccess.remove_absolute(path)
	Save.data = keep_data


func test_best_rollers_and_new_best() -> void:
	var data: Dictionary = {}
	var r1: Dictionary = HueJournal.record(data, _win(0, 9), TODAY)
	assert_true(bool(r1["first_win"]))
	assert_false(bool(r1["new_best"]), "a first clear is not a new best")
	assert_eq(int(r1["best"]), 9)
	var r2: Dictionary = HueJournal.record(data, _win(0, 7), TODAY)
	assert_true(bool(r2["new_best"]))
	assert_false(bool(r2["first_win"]))
	var r3: Dictionary = HueJournal.record(data, _win(0, 8), TODAY)
	assert_false(bool(r3["new_best"]))
	assert_eq(int(r3["best"]), 7)


func test_daily_counts_once_and_feeds_streak() -> void:
	var data: Dictionary = {}
	HueJournal.open_day(data, TODAY)
	var info: Dictionary = _win(-1, 8, {"daily": TODAY})
	var r: Dictionary = HueJournal.record(data, info, TODAY)
	assert_eq(r["streak_event"], "done")
	assert_string_contains(str(r["share"]), TODAY)
	var practice: Dictionary = HueJournal.record(data, _win(-1, 5, {"daily": TODAY}), TODAY)
	assert_eq(practice["streak_event"], "", "replay is practice")
	assert_eq(int(data["daily_results"][TODAY]["rollers"]), 8)
	assert_eq(int(data["stats"]["dailies"]), 1)
	var old: Dictionary = HueJournal.record(data, _win(-1, 5, {"daily": "2027-01-02"}), TODAY)
	assert_eq(old["streak_event"], "", "a past day does not feed today's streak")


func test_goals_unlock_looks_and_achievements() -> void:
	var data: Dictionary = {}
	HueJournal.open_day(data, TODAY)
	data["goals"] = {"day": TODAY, "ids": ["clear2", "nohint", "calm"], "progress": {}, "swapped": false, "claimed": false}
	data["stats"] = {"goal_sets": 1}
	data["stats"]["cleared"] = 8
	HueJournal.record(data, _win(0, 9), TODAY)
	var r: Dictionary = HueJournal.record(data, _win(1, 9), TODAY)
	assert_true(bool(r["goal_point"]))
	assert_true((r["unlocked"] as PackedStringArray).has("sleeve_sponge"), "second goal day unlocks the sponge")
	var got: Array = r["achievements"]
	var ids: Array = got.map(func(a: Array) -> String: return a[0])
	assert_true(ids.has("painter"), "tenth clean picture")


func test_stuck_hint_offer_after_three_losses() -> void:
	var data: Dictionary = {}
	for i: int in 3:
		assert_false(HueJournal.wants_hint_offer(data, 4))
		HueJournal.record(data, {"level": 4, "won": false}, TODAY)
	assert_true(HueJournal.wants_hint_offer(data, 4))
	HueJournal.mark_hint_offer(data, 4)
	var round_trip: Dictionary = JSON.parse_string(JSON.stringify(data))
	assert_false(HueJournal.wants_hint_offer(round_trip, 4), "asked once")
	HueJournal.record(data, _win(4, 9), TODAY)
	assert_eq(int((data["fails"] as Dictionary).get("4", 0)), 0)


func test_welcome_back_and_freeze_on_open() -> void:
	var data: Dictionary = {}
	HueJournal.open_day(data, "2027-01-01")
	HueJournal.record(data, _win(-1, 8, {"daily": "2027-01-01"}), "2027-01-01")
	var r: Dictionary = HueJournal.open_day(data, "2027-01-03")
	assert_false(bool(r["welcome_back"]))
	assert_eq(r["streak_event"], "freeze:1")
	var r2: Dictionary = HueJournal.open_day(data, "2027-01-09")
	assert_true(bool(r2["welcome_back"]))


func test_achievement_tiers() -> void:
	assert_eq(HueAchievements.LIST.size(), 12)
	assert_eq(HueAchievements.tier("wiper", {"wiped": 600}), 2)
	assert_eq(HueAchievements.title("wiper", 2), "Wiper II")
	assert_eq(HueAchievements.goal_text("wiper", {"wiped": 600}), "Wipe 2000 tiles")
	var e: Array = HueAchievements.earned({"wiped": 90}, {"wiped": 600})
	assert_eq(e.size(), 2)
	for id: String in HueAchievements.LIST:
		var stat: String = HueAchievements.LIST[id][1]
		assert_false(stat in ["logins", "minutes", "opens"], "no rewards for showing up")
