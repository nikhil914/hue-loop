class_name HueRun
extends RefCounted
## Winning run: pictures won in a row. Marks on the way give extra hints on every try.
## A loss steps the run back to the mark below, so a long run is never gone at once.

const MARKS: Array[int] = [3, 5, 10]


static func read(saved: Variant) -> Dictionary:
	var s: Dictionary = {"current": 0, "best": 0}
	if saved is Dictionary:
		for k: String in s:
			s[k] = maxi(0, int((saved as Dictionary).get(k, 0)))
	return s


static func win(s: Dictionary) -> void:
	s["current"] = int(s["current"]) + 1
	s["best"] = maxi(int(s["best"]), int(s["current"]))


static func lose(s: Dictionary) -> void:
	s["current"] = after_loss(int(s["current"]))


## Where a run lands after a loss: the highest mark under it, or 0.
static func after_loss(current: int) -> int:
	var out: int = 0
	for m: int in MARKS:
		if m < current:
			out = m
	return out


static func extra_hints(current: int) -> int:
	var n: int = 0
	for m: int in MARKS:
		if current >= m:
			n += 1
	return n


## Next mark above the run, or 0 past the last one.
static func next_mark(current: int) -> int:
	for m: int in MARKS:
		if current < m:
			return m
	return 0


static func text(current: int) -> String:
	var bonus: int = extra_hints(current)
	var line: String = "+%d hint%s on every try" % [bonus, "" if bonus == 1 else "s"] if bonus > 0 else ""
	var nxt: int = next_mark(current)
	if nxt > 0:
		var left: int = nxt - current
		var ahead: String = "%d more win%s for +%d hint%s" % [left, "" if left == 1 else "s", bonus + 1, "" if bonus == 0 else "s"]
		return ahead if line == "" else line + " · " + ahead
	return line
