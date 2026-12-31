class_name HueAchievements
extends RefCounted
## Local achievements, earned by play only. Most have tiers; none are for logging in or time spent.

## id: [name, stat, tiers, text with %d for the target]
const LIST: Dictionary = {
	"wiper": ["Wiper", "wiped", [100, 500, 2000], "Wipe %d tiles"],
	"painter": ["Painter", "cleared", [10, 50, 200], "Clean %d pictures"],
	"pin_breaker": ["Pin breaker", "pins", [10, 50, 200], "Free %d pinned tiles"],
	"regular": ["Daily painter", "dailies", [3, 10, 30], "Finish %d daily pictures"],
	"starry": ["Starry", "three_star", [5, 25, 100], "Win %d times with three stars"],
	"steady": ["Steady hand", "best_streak", [3, 7, 30], "Reach a %d-day streak"],
	"goal_getter": ["Goal getter", "goal_sets", [1, 10, 50], "Days with all daily goals done: %d"],
	"sweep": ["Clean sweep", "best_lap", [6, 8, 10], "Wipe %d tiles with one roller in one lap"],
	"hint_free": ["On my own", "nohint_wins", [10, 50, 150], "Win %d pictures without a hint"],
	"calm": ["Calm hands", "empty_tray_wins", [1], "Win without using the tray once"],
	"big": ["Big canvas", "wide_clears", [1], "Clean a picture 12 tiles wide"],
	"gallery": ["Full gallery", "gallery", [12, 24, 48], "Clean %d different pictures"],
}
const ROMAN: PackedStringArray = ["", "I", "II", "III"]


static func tier(id: String, stats: Dictionary) -> int:
	var tiers: Array = LIST[id][2]
	var v: int = int(stats.get(String(LIST[id][1]), 0))
	var n: int = 0
	for t: int in tiers:
		if v >= t:
			n += 1
	return n


static func tiers_of(id: String) -> int:
	return (LIST[id][2] as Array).size()


## Name with its tier, like "Wiper II".
static func title(id: String, t: int) -> String:
	var name: String = LIST[id][0]
	return name if tiers_of(id) == 1 or t <= 0 else "%s %s" % [name, ROMAN[mini(t, 3)]]


## What the next tier asks for, or the last tier's text when all are done.
static func goal_text(id: String, stats: Dictionary) -> String:
	var tiers: Array = LIST[id][2]
	var t: int = mini(tier(id, stats), tiers.size() - 1)
	var text: String = LIST[id][3]
	return text % int(tiers[t]) if text.contains("%d") else text


static func value(id: String, stats: Dictionary) -> int:
	return int(stats.get(String(LIST[id][1]), 0))


static func target(id: String, stats: Dictionary) -> int:
	var tiers: Array = LIST[id][2]
	return int(tiers[mini(tier(id, stats), tiers.size() - 1)])


## [[id, tier], ...] for tiers reached between two stat snapshots.
static func earned(before: Dictionary, after: Dictionary) -> Array:
	var out: Array = []
	for id: String in LIST:
		var a: int = tier(id, before)
		var b: int = tier(id, after)
		for t: int in range(a + 1, b + 1):
			out.append([id, t])
	return out
