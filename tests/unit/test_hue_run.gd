extends GutTest

var levels: HueLevelSet = load("res://data/levels.tres")


func test_marks_give_hints() -> void:
	assert_eq([0, 2, 3, 4, 5, 9, 10, 40].map(HueRun.extra_hints), [0, 0, 1, 1, 2, 2, 3, 3])
	assert_eq([0, 3, 9, 10].map(HueRun.next_mark), [3, 5, 10, 0])


func test_a_loss_steps_back_to_the_mark_below() -> void:
	assert_eq([0, 2, 3, 4, 5, 9, 10, 25].map(HueRun.after_loss), [0, 0, 0, 3, 3, 5, 5, 10])
	var s: Dictionary = {"current": 9, "best": 9}
	HueRun.win(s)
	assert_eq(s, {"current": 10, "best": 10})
	HueRun.lose(s)
	assert_eq(s, {"current": 5, "best": 10}, "best stays")


func test_reads_missing_or_broken_saves() -> void:
	assert_eq(HueRun.read(null), {"current": 0, "best": 0})
	assert_eq(HueRun.read({"current": -4.0, "best": 3.0}), {"current": 0, "best": 3})


func test_text_says_what_comes_next() -> void:
	assert_eq(HueRun.text(1), "2 more wins for +1 hint")
	assert_eq(HueRun.text(4), "+1 hint on every try · 1 more win for +2 hints")
	assert_eq(HueRun.text(12), "+3 hints on every try")


func test_journal_counts_wins_losses_and_skips_practice() -> void:
	# A 1.3 save has no run yet.
	var data: Dictionary = {"stars": {"0": 3}, "stats": {"cleared": 5}}
	var win: Dictionary = {"level": 1, "won": true, "stars": 2, "launches": 9}
	for i: int in 4:
		HueJournal.record(data, win, "2026-12-31")
	assert_eq(int(data["run"]["current"]), 4)
	var practice: Dictionary = {"level": -1, "daily": "2026-12-31", "practice": true, "won": false}
	HueJournal.record(data, practice, "2026-12-31")
	assert_eq(int(data["run"]["current"]), 4, "practice never touches the run")
	var r: Dictionary = HueJournal.record(data, {"level": 1, "won": false}, "2026-12-31")
	assert_eq([int(r["run_before"]), int(r["run"])], [4, 3])
	assert_eq(int(data["stars"]["0"]), 3, "old progress kept")


func test_run_unlocks_looks() -> void:
	assert_eq(HueLooks.newly_unlocked({"best_run": 4}, {"best_run": 5}), PackedStringArray(["belt_ember"]))
	assert_true(HueLooks.unlocked("back_sunset", {"best_run": 10}))


func test_packs_cover_every_level_once() -> void:
	for n: int in [1, 12, 13, 48, 50]:
		var next: int = 0
		for p: int in HuePacks.count(n):
			var s: Vector2i = HuePacks.span(p, n)
			assert_eq(s.x, next)
			assert_gt(s.y, s.x)
			next = s.y
		assert_eq(next, n)
	assert_eq(HuePacks.name_of(9), "Pack 10")


func test_first_levels_carry_no_tag() -> void:
	for i: int in 4:
		assert_eq(HuePacks.tag(levels.levels[i]), "")
	for l: HueLevel in levels.levels:
		assert_true(HuePacks.tag(l) in ["", "Tricky", "Hard"])


func test_rush_only_when_the_riders_finish_the_picture() -> void:
	# Play every picture by the hints. Once the check says yes, nothing more may be needed.
	var rushed: int = 0
	for l: HueLevel in levels.levels.slice(0, 12):
		var g: HueGame = HueGame.new(l, levels.letters)
		assert_false(HueHint.will_finish(g), "nothing rides yet")
		for move: int in 200:
			var m: Dictionary = HueHint.best(g)
			if m.is_empty() or g.state != HueGame.State.PLAYING:
				break
			if m["from"] == "lane":
				g.launch_lane(m["index"])
			else:
				g.launch_tray(m["index"])
			if g.state != HueGame.State.PLAYING:
				break
			var sure: bool = HueHint.will_finish(g)
			while g.state == HueGame.State.PLAYING and not g.belt.is_empty():
				g.step()
			assert_eq(sure, g.state == HueGame.State.WON, "%s, move %d" % [l.title, move])
			rushed += 1 if sure else 0
	assert_gt(rushed, 0)


func test_extra_hints_reach_the_game_and_survive_a_restart() -> void:
	var v: HueView = HueView.new()
	v.setup(levels.levels[0], levels, 0)
	v.extra_hints = 2
	add_child_autofree(v)
	assert_eq(v.hints_left, HueView.HINTS_PER_TRY + 2)
	v.show_hint()
	v.restart()
	assert_eq(v.hints_left, HueView.HINTS_PER_TRY + 2)


func test_praise_words_climb() -> void:
	assert_eq(HuePraise.word(3), "")
	assert_eq(HuePraise.word(4), "Nice!")
	assert_eq(HuePraise.word(5), "")
	assert_eq(HuePraise.word(10), "Perfect roll!")
