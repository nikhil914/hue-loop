extends GutTest

var levels: HueLevelSet = load("res://data/levels.tres")


## Plays with the hint picker until the game ends; a win proves the setup can be won.
func _greedy_win(g: HueGame) -> bool:
	var guard: int = 20000
	while g.state == HueGame.State.PLAYING and guard > 0:
		guard -= 1
		if g.entry_free():
			var best: Dictionary = HueHint.best(g)
			if not best.is_empty() and (int(best["wiped"]) > 0 or g.belt.is_empty()):
				if best["from"] == "lane":
					g.launch_lane(int(best["index"]))
				else:
					g.launch_tray(int(best["index"]))
				continue
		g.step()
	return g.state == HueGame.State.WON


func test_same_date_same_picture() -> void:
	var a: HueLevel = HueDaily.make(levels, "2027-01-05")
	var b: HueLevel = HueDaily.make(levels, "2027-01-05")
	assert_eq(a.rows, b.rows)
	assert_eq(a.seed, b.seed)
	assert_eq(HueDaily.seed_for("2027-01-05"), absi(hash("hue-loop-daily-2027-01-05")) % 1000000007)


func test_transforms_keep_tiles() -> void:
	var rows: PackedStringArray = PackedStringArray(["ab.", "c#d"])
	for t: int in 8:
		var out: PackedStringArray = HueDaily.transform_rows(rows, t)
		var joined: String = "".join(out)
		assert_eq(joined.length(), 6)
		for ch: String in ["a", "b", "c", "d", "#"]:
			assert_true(joined.contains(ch), "turn %d keeps %s" % [t, ch])
	assert_eq(HueDaily.transform_rows(rows, 1), PackedStringArray(["ca", "#b", "d."]))
	assert_eq(HueDaily.transform_rows(rows, 4), PackedStringArray([".ba", "d#c"]))


func test_every_daily_for_400_days_can_be_won() -> void:
	var start: int = HueDaily.day_number("2026-12-19")
	var lost: PackedStringArray = PackedStringArray()
	for d: int in 400:
		var key: String = HueDaily.key_from_day(start + d)
		var lvl: HueLevel = HueDaily.make(levels, key)
		if not _greedy_win(HueGame.new(lvl, levels.letters)):
			lost.append(key)
	assert_eq(lost.size(), 0, "dailies without a proven win: %s" % ", ".join(lost))


func test_day_numbers_and_archive() -> void:
	var d: int = HueDaily.day_number("2026-12-31")
	assert_eq(HueDaily.key_from_day(d + 1), "2027-01-01")
	assert_eq(HueDaily.day_number("2024-03-01") - HueDaily.day_number("2024-02-28"), 2, "leap day")
	assert_eq(HueDaily.day_number("nonsense"), -1)
	var past: PackedStringArray = HueDaily.archive("2027-01-03")
	assert_eq(past.size(), 7)
	assert_eq(past[0], "2027-01-02")
	assert_eq(past[6], "2026-12-27")


func test_one_scored_attempt_and_pruning() -> void:
	var results: Dictionary = {}
	assert_true(HueDaily.record(results, "2027-01-05", false, 0, 9, 4, 4))
	assert_false(HueDaily.record(results, "2027-01-05", true, 3, 5, 0, 4), "replays are practice")
	assert_false(bool(results["2027-01-05"]["won"]))
	results["2026-10-01"] = {}
	HueDaily.prune(results, "2027-01-05")
	assert_false(results.has("2026-10-01"), "older than 60 days goes")
	assert_true(results.has("2027-01-05"))


func test_share_has_no_picture_or_link() -> void:
	var text: String = HueDaily.share_text("2027-01-05", {"won": true, "stars": 2, "rollers": 7, "peak": 2, "tray": 5})
	assert_string_contains(text, "2027-01-05")
	assert_string_contains(text, "★★☆")
	assert_false(text.contains("http"))
	for name: String in HueArt.NAMES:
		assert_false(text.to_lower().contains(name), "no colour names")
