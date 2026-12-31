class_name HueDaily
extends RefCounted
## Daily picture: the same picture for everyone on a local date, offline. One of the pictures,
## turned or mirrored by the date seed, with its rollers shuffled by that seed. Lanes, tray,
## belt and charge stay as the picture has them, so the rules are unchanged. A shuffle the hint
## picker cannot win is dealt again.

const KEEP_DAYS: int = 60
const ARCHIVE_DAYS: int = 7
const SEC_PER_DAY: int = 86400
## Shuffles tried before a day settles for one the hint picker cannot win.
const SHUFFLES: int = 6


static func key_of(date: Dictionary) -> String:
	return "%04d-%02d-%02d" % [int(date["year"]), int(date["month"]), int(date["day"])]


static func today_key() -> String:
	return key_of(Time.get_date_dict_from_system())


## Whole days since 1970-01-01 for a "YYYY-MM-DD" key; -1 for anything else.
static func day_number(key: String) -> int:
	var p: PackedStringArray = key.split("-")
	if p.size() != 3 or not p[0].is_valid_int() or not p[1].is_valid_int() or not p[2].is_valid_int():
		return -1
	var unix: int = Time.get_unix_time_from_datetime_dict({"year": int(p[0]), "month": int(p[1]), "day": int(p[2]), "hour": 12, "minute": 0, "second": 0})
	return floori(float(unix) / SEC_PER_DAY)


static func key_from_day(day: int) -> String:
	return key_of(Time.get_date_dict_from_unix_time(day * SEC_PER_DAY + SEC_PER_DAY / 2))


static func seed_for(key: String) -> int:
	return absi(hash("hue-loop-daily-" + key)) % 1000000007


## The daily level for a date key.
static func make(set_: HueLevelSet, key: String) -> HueLevel:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_for(key)
	var base: HueLevel = set_.levels[rng.randi_range(0, set_.levels.size() - 1)]
	var lvl: HueLevel = HueLevel.new()
	lvl.title = base.title
	lvl.rows = transform_rows(base.rows, rng.randi_range(0, 7))
	lvl.lanes = base.lanes
	lvl.tray = base.tray
	lvl.belt = base.belt
	lvl.charge = base.charge
	for k: int in SHUFFLES:
		lvl.seed = rng.randi_range(1, 1000000)
		if HueHint.can_win(lvl, set_.letters):
			break
	return lvl


## Turns rows by t % 4 quarter turns, then mirrors left to right when t >= 4.
static func transform_rows(rows: PackedStringArray, t: int) -> PackedStringArray:
	var h: int = rows.size()
	var w: int = 0
	for r: String in rows:
		w = maxi(w, r.length())
	var grid: PackedStringArray = PackedStringArray()
	for r: String in rows:
		grid.append(r.rpad(w, "."))
	var rot: int = posmod(t, 4)
	var mirror: bool = posmod(t, 8) >= 4
	var nw: int = w if rot % 2 == 0 else h
	var nh: int = h if rot % 2 == 0 else w
	var out: PackedStringArray = PackedStringArray()
	for y: int in nh:
		var line: String = ""
		for x: int in nw:
			var sx: int = nw - 1 - x if mirror else x
			var ox: int = sx
			var oy: int = y
			match rot:
				1:
					ox = y
					oy = h - 1 - sx
				2:
					ox = w - 1 - sx
					oy = h - 1 - y
				3:
					ox = w - 1 - y
					oy = sx
			line += grid[oy][ox]
		out.append(line)
	return out


## The days before today, newest first, for practice.
static func archive(today: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var d: int = day_number(today)
	for k: int in range(1, ARCHIVE_DAYS + 1):
		out.append(key_from_day(d - k))
	return out


## Keeps the first finished attempt of a day. Returns false for a replay, which is practice.
static func record(results: Dictionary, key: String, won: bool, stars: int, launches: int, tray_peak: int, tray_size: int) -> bool:
	if results.has(key):
		return false
	results[key] = {"won": won, "stars": stars, "rollers": launches, "peak": tray_peak, "tray": tray_size}
	return true


static func prune(results: Dictionary, today: String) -> void:
	var d: int = day_number(today)
	for key: String in results.keys():
		var k: int = day_number(key)
		if k < 0 or d - k >= KEEP_DAYS:
			results.erase(key)


## Spoiler-free result: no picture, no colours, no link.
static func share_text(key: String, entry: Dictionary) -> String:
	var stars: int = int(entry.get("stars", 0))
	var line: String = ("★".repeat(stars) + "☆".repeat(3 - stars)) if bool(entry.get("won", false)) else "Not this time"
	var tray: int = int(entry.get("tray", 5))
	var peak: int = int(entry.get("peak", 0))
	return "Hue Loop · Daily %s\n%s · %d rollers\nTray %s" % [key, line, int(entry.get("rollers", 0)), "■".repeat(peak) + "□".repeat(maxi(tray - peak, 0))]
