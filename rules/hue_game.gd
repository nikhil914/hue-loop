class_name HueGame
extends RefCounted
## Rollers wait in lanes, ride the conveyor one stop per step and wipe matching tiles.

enum State { PLAYING, WON, LOST }


class Roller:
	extends RefCounted
	var colour: int = 0
	var charge: int = 0
	var stop: int = 0
	var travelled: int = 0

	func _init(c: int, n: int) -> void:
		colour = c
		charge = n


var board: HueBoard
var lanes: Array[Array] = []
var tray: Array[Roller] = []
var belt: Array[Roller] = []
var tray_size: int = 5
var belt_size: int = 5
var state: State = State.PLAYING
var most_in_tray: int = 0
var tray_was_full: bool = false
## Cells cleared during the last step, for the view's effects.
var hits: Array[Vector2i] = []


func _init(level: HueLevel, letters: String) -> void:
	board = HueBoard.from_rows(level.rows, letters)
	tray_size = level.tray
	belt_size = level.belt
	lanes = make_lanes(board, level.charge, level.lanes, level.seed)


static func make_lanes(b: HueBoard, charge: int, lane_count: int, seed: int) -> Array[Array]:
	var rollers: Array[Roller] = []
	var counts: Dictionary = b.colour_counts()
	var keys: Array = counts.keys()
	keys.sort()
	for colour: int in keys:
		var left: int = counts[colour]
		while left > 0:
			var n: int = mini(charge, left)
			if left - n > 0 and left - n < charge / 2:
				n = left
			rollers.append(Roller.new(colour, n))
			left -= n
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed
	for i: int in range(rollers.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: Roller = rollers[i]
		rollers[i] = rollers[j]
		rollers[j] = t
	var out: Array[Array] = []
	for i: int in lane_count:
		out.append([])
	for i: int in rollers.size():
		out[i % lane_count].append(rollers[i])
	return out


func entry_free() -> bool:
	if belt.size() >= belt_size:
		return false
	for r: Roller in belt:
		if r.travelled == 0:
			return false
	return true


func can_launch_lane(i: int) -> bool:
	return state == State.PLAYING and i >= 0 and i < lanes.size() and not lanes[i].is_empty() and entry_free()


func can_launch_tray(i: int) -> bool:
	return state == State.PLAYING and i >= 0 and i < tray.size() and entry_free()


func launch_lane(i: int) -> bool:
	if not can_launch_lane(i):
		return false
	_launch(lanes[i].pop_front())
	return true


func launch_tray(i: int) -> bool:
	if not can_launch_tray(i):
		return false
	var r: Roller = tray[i]
	tray.remove_at(i)
	_launch(r)
	return true


func _launch(r: Roller) -> void:
	r.stop = 0
	r.travelled = 0
	belt.append(r)
	hits.clear()
	_fire(r)
	_check_win()


func step() -> void:
	if state != State.PLAYING:
		return
	hits.clear()
	var done: Array[Roller] = []
	for r: Roller in belt:
		r.travelled += 1
		if r.travelled >= board.stop_count():
			done.append(r)
			continue
		r.stop = r.travelled
		_fire(r)
	for r: Roller in done:
		belt.erase(r)
		if r.charge > 0:
			if tray.size() >= tray_size:
				state = State.LOST
				return
			tray.append(r)
			most_in_tray = maxi(most_in_tray, tray.size())
			if tray.size() >= tray_size:
				tray_was_full = true
	_check_win()


func _fire(r: Roller) -> void:
	if r.charge <= 0:
		return
	var c: Vector2i = board.first_visible(r.stop)
	if c.x >= 0 and board.at(c) == r.colour:
		board.clear_cell(c)
		r.charge -= 1
		hits.append(c)


func _check_win() -> void:
	if board.tiles_left() == 0:
		state = State.WON


func stars() -> int:
	if state != State.WON:
		return 0
	if most_in_tray <= 1:
		return 3
	return 1 if tray_was_full else 2


func rollers_waiting() -> int:
	var n: int = tray.size()
	for lane: Array in lanes:
		n += lane.size()
	return n
