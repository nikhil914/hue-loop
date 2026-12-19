extends GutTest


func test_three_goals_from_the_date() -> void:
	var a: Dictionary = HueGoals.for_day(null, "2027-01-05")
	var b: Dictionary = HueGoals.for_day({}, "2027-01-05")
	assert_eq(a["ids"], b["ids"])
	assert_eq((a["ids"] as Array).size(), 3)
	var seen: Dictionary = {}
	for id: String in a["ids"]:
		seen[id] = true
	assert_eq(seen.size(), 3, "no repeats")
	var next: Dictionary = HueGoals.for_day(a, "2027-01-06")
	assert_eq(next["day"], "2027-01-06")
	assert_eq((next["progress"] as Dictionary).size(), 0, "yesterday's progress just goes")


func test_progress_claim_once() -> void:
	var s: Dictionary = {"day": "d", "ids": ["clear2", "pins3", "wipe120"], "progress": {}, "swapped": false, "claimed": false}
	assert_eq(HueGoals.add(s, "clear", 1).size(), 0)
	assert_eq(HueGoals.add(s, "clear", 1), PackedStringArray(["clear2"]))
	assert_eq(HueGoals.add(s, "clear", 1).size(), 0, "finished goals stay finished")
	HueGoals.add(s, "pin", 5)
	assert_eq(HueGoals.progress(s, "pins3"), 3)
	assert_false(HueGoals.claim(s))
	HueGoals.add(s, "wipe", 200)
	assert_true(HueGoals.claim(s))
	assert_false(HueGoals.claim(s), "one point a day")


func test_one_swap_a_day() -> void:
	var s: Dictionary = HueGoals.for_day(null, "2027-02-01")
	var old: String = s["ids"][1]
	assert_true(HueGoals.swap(s, 1))
	assert_ne(s["ids"][1], old)
	assert_false(HueGoals.swap(s, 0))
	var ids: Dictionary = {}
	for id: String in s["ids"]:
		ids[id] = true
	assert_eq(ids.size(), 3)


func test_goals_fit_a_short_session() -> void:
	for id: String in HueGoals.POOL:
		var event: String = HueGoals.POOL[id][1]
		if event == "clear":
			assert_lte(HueGoals.target(id), 3)
		if event == "wipe":
			assert_lte(HueGoals.target(id), 150)
