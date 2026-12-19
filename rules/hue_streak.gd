class_name HueStreak
extends RefCounted
## Forgiving streak of days with the daily picture finished. Up to two freezes cover missed
## days on their own; one comes back for every 7 days played. Best streak and total days are
## kept whatever happens. A clock moved backwards changes nothing.

const MAX_FREEZES: int = 2
const REFILL_DAYS: int = 7


static func fresh() -> Dictionary:
	return {"current": 0, "best": 0, "total": 0, "freezes": MAX_FREEZES, "last": -1, "since_refill": 0}


static func read(saved: Variant) -> Dictionary:
	var s: Dictionary = fresh()
	if saved is Dictionary:
		for k: String in s:
			if (saved as Dictionary).has(k):
				s[k] = int((saved as Dictionary)[k])
	return s


## Covers days missed before today. Returns "freeze:<n>" when freezes were used,
## "restart" when the streak had to start again, or "".
static func settle(s: Dictionary, today: int) -> String:
	var last: int = int(s["last"])
	if last < 0 or today <= last + 1:
		return ""
	var missed: int = today - last - 1
	if missed <= int(s["freezes"]):
		s["freezes"] = int(s["freezes"]) - missed
		s["last"] = today - 1
		return "freeze:%d" % missed
	var had: int = int(s["current"])
	s["current"] = 0
	return "restart" if had > 0 else ""


## Marks today as done. Returns what settle reported, or "done", or "" if today was done already
## or the clock reads earlier than the last day played.
static func mark(s: Dictionary, today: int) -> String:
	var event: String = settle(s, today)
	var last: int = int(s["last"])
	if today <= last:
		return ""
	s["current"] = int(s["current"]) + 1
	s["best"] = maxi(int(s["best"]), int(s["current"]))
	s["total"] = int(s["total"]) + 1
	s["last"] = today
	s["since_refill"] = int(s["since_refill"]) + 1
	if int(s["since_refill"]) >= REFILL_DAYS:
		s["since_refill"] = 0
		s["freezes"] = mini(MAX_FREEZES, int(s["freezes"]) + 1)
	return event if event != "" else "done"


static func done_today(s: Dictionary, today: int) -> bool:
	return int(s["last"]) == today


## Plain status line; never a warning about losing anything.
static func text(s: Dictionary) -> String:
	var cur: int = int(s["current"])
	var line: String = "Streak: %d day%s" % [cur, "" if cur == 1 else "s"]
	line += " · best %d · %d days played" % [int(s["best"]), int(s["total"])]
	var f: int = int(s["freezes"])
	if f > 0:
		line += " · %d freeze%s" % [f, "" if f == 1 else "s"]
	return line
