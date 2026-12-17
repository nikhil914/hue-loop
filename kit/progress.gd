class_name Progress
extends RefCounted
## Which levels are open. Level 1 first; after it, a level opens when the one before is
## cleared, or while fewer than OPEN_WINDOW open levels are still uncleared.

const OPEN_WINDOW: int = 2


static func open_levels(cleared: Array[bool]) -> Array[bool]:
	var out: Array[bool] = []
	var waiting: int = 0
	for i: int in cleared.size():
		var open: bool = i == 0 or cleared[i] or cleared[i - 1] or (cleared[0] and waiting < OPEN_WINDOW)
		out.append(open)
		if open and not cleared[i]:
			waiting += 1
	return out


## First open level not cleared yet, or the last level when everything is cleared.
static func current(cleared: Array[bool]) -> int:
	var open: Array[bool] = open_levels(cleared)
	for i: int in cleared.size():
		if open[i] and not cleared[i]:
			return i
	return maxi(cleared.size() - 1, 0)
