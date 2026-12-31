class_name HueJournal
extends RefCounted
## Records new days and finished games into the save data and reports what changed, for the
## home screen and the results sheet. Works on the plain save Dictionary, so it tests headless.
## Saves from 1.1.x get every new key with a default and keep all their progress.

const STUCK_FAILS: int = 3


static func ensure(data: Dictionary) -> void:
	for key: String in ["daily_results", "goals", "looks", "stats", "best_rollers", "fails", "stars"]:
		if not (data.get(key) is Dictionary):
			data[key] = {}
	if not (data.get("hint_offered") is Array):
		data["hint_offered"] = []
	data["streak"] = HueStreak.read(data.get("streak"))
	data["run"] = HueRun.read(data.get("run"))
	data["last_open"] = int(data.get("last_open", -1))


static func total_stars(data: Dictionary) -> int:
	var n: int = 0
	for v: Variant in (data.get("stars", {}) as Dictionary).values():
		n += int(v)
	return n


static func gallery(data: Dictionary) -> int:
	var n: int = 0
	for v: Variant in (data.get("stars", {}) as Dictionary).values():
		if int(v) > 0:
			n += 1
	return n


## Counters plus gallery size and best streak, for achievements and the stats sheet.
static func stats(data: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var s: Dictionary = data.get("stats", {})
	for k: String in s:
		if k != "colours":
			out[k] = int(s[k])
	out["gallery"] = gallery(data)
	out["best_streak"] = int((data.get("streak", {}) as Dictionary).get("best", 0))
	return out


## Inputs for look unlocks.
static func progress(data: Dictionary) -> Dictionary:
	return {
		"stars": total_stars(data),
		"gallery": gallery(data),
		"points": int((data.get("stats", {}) as Dictionary).get("goal_sets", 0)),
		"best_streak": int((data.get("streak", {}) as Dictionary).get("best", 0)),
		"best_run": int(HueRun.read(data.get("run"))["best"]),
	}


## Opening the app on a date: settles the streak, starts today's goals, trims old dailies.
static func open_day(data: Dictionary, today_key: String) -> Dictionary:
	ensure(data)
	var today: int = HueDaily.day_number(today_key)
	var last: int = int(data["last_open"])
	var report: Dictionary = {"welcome_back": last >= 0 and today - last >= 3}
	report["streak_event"] = HueStreak.settle(data["streak"], today)
	data["last_open"] = maxi(last, today)
	data["goals"] = HueGoals.for_day(data["goals"], today_key)
	HueDaily.prune(data["daily_results"], today_key)
	return report


static func _add(s: Dictionary, key: String, n: int) -> void:
	if n != 0:
		s[key] = int(s.get(key, 0)) + n


## info: level (-1 for a daily), daily (date key or ""), practice, won, stars, launches,
## wiped ({colour: n}), pins, best_lap, most_in_tray, tray_size, hints_used, board_w, level_count.
static func record(data: Dictionary, info: Dictionary, today_key: String) -> Dictionary:
	ensure(data)
	var before_stats: Dictionary = stats(data)
	var before_prog: Dictionary = progress(data)
	var before_gallery: int = gallery(data)
	var s: Dictionary = data["stats"]
	var won: bool = bool(info.get("won", false))
	var level: int = int(info.get("level", -1))
	var daily: String = str(info.get("daily", ""))
	var practice: bool = bool(info.get("practice", false))
	var stars: int = int(info.get("stars", 0))
	var launches: int = int(info.get("launches", 0))
	var most: int = int(info.get("most_in_tray", 0))
	var hints: int = int(info.get("hints_used", 0))
	var lap: int = int(info.get("best_lap", 0))
	var pins: int = int(info.get("pins", 0))
	var level_count: int = int(info.get("level_count", 12))
	var report: Dictionary = {"first_win": won and level >= 0 and total_stars(data) == 0, "new_best": false, "best": 0, "goals_done": PackedStringArray(), "goal_point": false, "streak_event": "", "share": "", "practice": practice}

	var wiped: int = 0
	var colours: Dictionary = s.get("colours", {})
	var by_colour: Dictionary = info.get("wiped", {})
	for k: Variant in by_colour:
		wiped += int(by_colour[k])
		colours[str(k)] = int(colours.get(str(k), 0)) + int(by_colour[k])
	s["colours"] = colours
	_add(s, "wiped", wiped)
	_add(s, "pins", pins)
	s["best_lap"] = maxi(int(s.get("best_lap", 0)), lap)
	if won:
		_add(s, "cleared", 1)
		_add(s, "three_star", 1 if stars == 3 else 0)
		_add(s, "empty_tray_wins", 1 if most == 0 else 0)
		_add(s, "nohint_wins", 1 if hints == 0 else 0)
		_add(s, "wide_clears", 1 if int(info.get("board_w", 0)) >= 12 else 0)
	var today: int = HueDaily.day_number(today_key)
	if int(s.get("last_play", -1)) != today:
		s["last_play"] = today
		_add(s, "days", 1)

	if level >= 0:
		var key: String = str(level)
		var fails: Dictionary = data["fails"]
		if won:
			fails.erase(key)
			var all: Dictionary = data["stars"]
			all[key] = maxi(int(all.get(key, 0)), stars)
			var bests: Dictionary = data["best_rollers"]
			var prev: int = int(bests.get(key, 0))
			if prev == 0 or launches < prev:
				bests[key] = launches
				report["new_best"] = prev > 0
			report["best"] = int(bests[key])
		else:
			fails[key] = int(fails.get(key, 0)) + 1

	var run: Dictionary = data["run"]
	report["run_before"] = int(run["current"])
	if not practice:
		if won:
			HueRun.win(run)
		else:
			HueRun.lose(run)
	report["run"] = int(run["current"])
	report["next_before"] = HueLooks.next_unlock(before_prog)

	var goals: Dictionary = HueGoals.for_day(data["goals"], today_key)
	var done: PackedStringArray = PackedStringArray()
	if won:
		done.append_array(HueGoals.add(goals, "clear", 1))
		if most <= 1:
			done.append_array(HueGoals.add(goals, "calm", 1))
		if hints == 0:
			done.append_array(HueGoals.add(goals, "nohint", 1))
	if lap >= 4:
		done.append_array(HueGoals.add(goals, "lap4", 1))
	done.append_array(HueGoals.add(goals, "pin", pins))
	done.append_array(HueGoals.add(goals, "wipe", wiped))
	if daily == today_key and not practice:
		done.append_array(HueGoals.add(goals, "daily", 1))
	var texts: PackedStringArray = PackedStringArray()
	for id: String in done:
		texts.append(HueGoals.text(id))
	report["goals_done"] = texts
	if HueGoals.claim(goals):
		_add(s, "goal_sets", 1)
		report["goal_point"] = true
	data["goals"] = goals

	if daily != "" and not practice:
		var results: Dictionary = data["daily_results"]
		if HueDaily.record(results, daily, won, stars, launches, most, int(info.get("tray_size", 5))):
			_add(s, "dailies", 1)
			if daily == today_key:
				report["streak_event"] = HueStreak.mark(data["streak"], today)
		report["share"] = HueDaily.share_text(daily, results[daily])

	report["streak"] = (data["streak"] as Dictionary).duplicate()
	var after_prog: Dictionary = progress(data)
	report["unlocked"] = HueLooks.newly_unlocked(before_prog, after_prog)
	report["achievements"] = HueAchievements.earned(before_stats, stats(data))
	report["next"] = HueLooks.next_unlock(after_prog)
	report["gallery_complete"] = before_gallery < level_count and gallery(data) >= level_count
	return report


## After three losses in a row on a picture, offer the existing hint once.
static func wants_hint_offer(data: Dictionary, level: int) -> bool:
	if level < 0:
		return false
	var offered: Array = data.get("hint_offered", [])
	return int((data.get("fails", {}) as Dictionary).get(str(level), 0)) >= STUCK_FAILS and not offered.has(str(level))


static func mark_hint_offer(data: Dictionary, level: int) -> void:
	var offered: Array = data.get("hint_offered", [])
	if not offered.has(str(level)):
		offered.append(str(level))
	data["hint_offered"] = offered


static func favourite_colour(data: Dictionary) -> int:
	var best: int = -1
	var most: int = 0
	var colours: Dictionary = (data.get("stats", {}) as Dictionary).get("colours", {})
	for k: Variant in colours:
		if int(colours[k]) > most:
			most = int(colours[k])
			best = int(str(k))
	return best
