extends GutTest

var levels: HueLevelSet = load("res://data/levels.tres")


func test_defaults_are_owned() -> void:
	for slot: String in HueLooks.SLOTS:
		assert_true(HueLooks.unlocked(HueLooks.defaults()[slot], {}))
	assert_eq(HueLooks.equipped({"belt": "belt_navy"}, {}), HueLooks.defaults(), "locked look falls back")
	assert_eq(HueLooks.equipped({"belt": "belt_navy"}, {"stars": 9})["belt"], "belt_navy")


func test_every_look_has_a_stated_play_condition() -> void:
	var locked: int = 0
	for id: String in HueLooks.ITEMS:
		assert_true(HueLooks.ids_in(String(HueLooks.ITEMS[id][0])).has(id))
		if not HueLooks.unlocked(id, {}):
			locked += 1
			assert_ne(HueLooks.need_text(id), "Owned")
	assert_eq(locked, 8)
	var all: Dictionary = {"stars": 36, "gallery": 12, "points": 8, "best_streak": 7}
	for id: String in HueLooks.ITEMS:
		assert_true(HueLooks.unlocked(id, all), "%s reachable by play" % id)
	assert_true(HueLooks.next_unlock(all).is_empty())


func test_new_unlocks_and_next() -> void:
	var got: PackedStringArray = HueLooks.newly_unlocked({"stars": 8}, {"stars": 9})
	assert_eq(got, PackedStringArray(["belt_navy"]))
	var nxt: Dictionary = HueLooks.next_unlock({"stars": 8})
	assert_eq(nxt["id"], "belt_navy")
	assert_eq(nxt["have"], 8)


func test_tile_colours_keep_contrast_in_every_style() -> void:
	for finish: String in HueLooks.ids_in("finish"):
		var lift: float = float(HueLooks.STYLE[finish]["tile_lift"])
		for c: Color in levels.colors:
			var shown: Color = HueLooks.lifted(c, lift)
			assert_gte(HueLooks.contrast(shown, HueLooks.BASE), 3.0, "%s on the board in %s" % [c.to_html(), finish])
			for belt: String in HueLooks.ids_in("belt"):
				assert_gte(HueLooks.contrast(shown, HueLooks.STYLE[belt]["belt"]), 3.0, "%s roller on %s" % [c.to_html(), belt])
		assert_gte(HueLooks.contrast(HueLooks.lifted(levels.pin_color, lift), HueLooks.BASE), 3.0, "pins in %s" % finish)
