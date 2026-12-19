class_name HueGoals
extends RefCounted
## Three small play goals a day, picked by the date seed. One free swap a day. Finishing all
## three earns one look point. Unfinished goals simply go at midnight; nothing is lost.

const PER_DAY: int = 3
## id: [text, event, target]
const POOL: Dictionary = {
	"clear2": ["Clean 2 pictures", "clear", 2],
	"clear3": ["Clean 3 pictures", "clear", 3],
	"calm": ["Win with the tray never holding 2", "calm", 1],
	"lap4": ["Wipe 4 tiles in one lap", "lap4", 1],
	"pins3": ["Free 3 pinned tiles", "pin", 3],
	"nohint": ["Win without a hint", "nohint", 1],
	"daily": ["Finish today's daily picture", "daily", 1],
	"wipe120": ["Wipe 120 tiles", "wipe", 120],
}


static func _seed(key: String, salt: int) -> int:
	return absi(hash("hue-loop-goals-%s-%d" % [key, salt]))


static func _pick(key: String, salt: int, exclude: Array) -> String:
	var ids: Array = POOL.keys()
	ids.sort()
	var left: Array = ids.filter(func(id: String) -> bool: return not exclude.has(id))
	if left.is_empty():
		return ""
	return str(left[_seed(key, salt) % left.size()])


## Today's goals, starting a fresh set when the day changed.
static func for_day(saved: Variant, key: String) -> Dictionary:
	if saved is Dictionary and str((saved as Dictionary).get("day", "")) == key:
		var s: Dictionary = saved
		var ids: Array = s.get("ids", [])
		var progress: Dictionary = s.get("progress", {})
		return {"day": key, "ids": ids.duplicate(), "progress": progress.duplicate(), "swapped": bool(s.get("swapped", false)), "claimed": bool(s.get("claimed", false))}
	var picked: Array = []
	for i: int in PER_DAY:
		picked.append(_pick(key, i, picked))
	return {"day": key, "ids": picked, "progress": {}, "swapped": false, "claimed": false}


static func text(id: String) -> String:
	return String(POOL[id][0]) if POOL.has(id) else id


static func target(id: String) -> int:
	return int(POOL[id][2]) if POOL.has(id) else 1


static func progress(s: Dictionary, id: String) -> int:
	return mini(int((s["progress"] as Dictionary).get(id, 0)), target(id))


static func done(s: Dictionary, id: String) -> bool:
	return progress(s, id) >= target(id)


static func all_done(s: Dictionary) -> bool:
	for id: String in s["ids"]:
		if not done(s, id):
			return false
	return true


## Adds to every goal fed by the event; returns the goals that just finished.
static func add(s: Dictionary, event: String, amount: int) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if amount <= 0:
		return out
	var prog: Dictionary = s["progress"]
	for id: String in s["ids"]:
		if String(POOL[id][1]) != event or done(s, id):
			continue
		prog[id] = int(prog.get(id, 0)) + amount
		if done(s, id):
			out.append(id)
	return out


## True once, the first time all three are done.
static func claim(s: Dictionary) -> bool:
	if bool(s["claimed"]) or not all_done(s):
		return false
	s["claimed"] = true
	return true


## Replaces one unfinished goal, once a day.
static func swap(s: Dictionary, slot: int) -> bool:
	var ids: Array = s["ids"]
	if bool(s["swapped"]) or slot < 0 or slot >= ids.size() or done(s, ids[slot]):
		return false
	var fresh: String = _pick(str(s["day"]), 10 + slot, ids)
	if fresh == "":
		return false
	ids[slot] = fresh
	s["swapped"] = true
	return true
