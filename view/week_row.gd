class_name WeekRow
extends Control
## The last seven days: a filled ring for each daily picture finished, an empty one otherwise.

const LETTERS: String = "SMTWTFS"

## [[weekday 0..6 from Sunday, done, today], ...] oldest first.
var days: Array = []


static func from_results(results: Dictionary, today_key: String) -> WeekRow:
	var row: WeekRow = WeekRow.new()
	row.custom_minimum_size = Vector2(0, 124)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var today: int = HueDaily.day_number(today_key)
	var done: Dictionary = {}
	for key: String in results:
		done[HueDaily.day_number(key)] = true
	var n: int = 0
	for k: int in range(6, -1, -1):
		var day: int = today - k
		var hit: bool = done.has(day)
		n += 1 if hit else 0
		# Day 0 of the Unix clock was a Thursday.
		row.days.append([posmod(day + 4, 7), hit, k == 0])
	row.accessibility_name = "%d of the last 7 daily pictures finished" % n
	return row


func _draw() -> void:
	var step: float = size.x / 7.0
	var f: Font = Ui.bold()
	for i: int in days.size():
		var c: Vector2 = Vector2(step * (i + 0.5), 40.0)
		var hit: bool = days[i][1]
		var today: bool = days[i][2]
		draw_circle(c, 36.0, Ui.HOT if hit else Color(Ui.INK, 0.4), true, -1.0, true)
		if hit:
			IconButton.draw_icon(self, "check", c, 22.0, Ui.TEXT, 6.0)
		if today:
			draw_circle(c, 38.0, Ui.GOLD, false, 6.0, true)
		draw_string(f, Vector2(c.x - 40, 116), LETTERS[int(days[i][0])], HORIZONTAL_ALIGNMENT_CENTER, 80, Ui.FONT_TINY, Ui.GOLD if today else Ui.MUTED)
