class_name HueView
extends VBoxContainer
## Game screen: HUD, board, message line, tray, lanes and action bar.
## Holds the HueGame and its step clock; every child only reads state.

signal finished(won: bool, stars: int, text: String)

const LANE_H: int = 176
const SLOT: int = Ui.TOUCH
const QUEUE_H: int = 72
## Room for two lines, always kept, so a tip or toast never moves the board.
const MESSAGE_H: int = 92
const END_DELAY: float = 0.9
## A win holds on the cleaned picture before the results sheet; shorter when nothing moves.
const WIN_DELAY: float = 1.8
const WIN_DELAY_CALM: float = 1.1
const TOAST_TIME: float = 2.6
const TIP_TIME: float = 7.0
const HINTS_PER_TRY: int = 3
const RUN_GAP: float = 1.0
const SAY_GAP: float = 1.5
const FAST_FACTOR: float = 0.55
## Belt speed-up once the riding rollers are sure to finish the picture.
const RUSH_FACTOR: float = 0.5
const LANE_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4]
const TRAY_KEYS: Array[Key] = [KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T]

var game: HueGame
var level: HueLevel
var level_set: HueLevelSet
var level_index: int = 0
var colors: PackedColorArray
var step_seconds: float = 0.07
var hints_left: int = HINTS_PER_TRY
## Hints on top of the usual three, from a winning run.
var extra_hints: int = 0
## Offer the hint in a kind line when this picture was lost a few times in a row.
var stuck_hint: bool = false

var board: HueStage
var progress: Meter
var belt_pips: BeltPips
var praise: HuePraise
var message: Label
var tray_label: Label
var live: Label
var lane_buttons: Array[HueRollerButton] = []
var lane_queues: Array[HueQueue] = []
var tray_buttons: Array[HueRollerButton] = []
var hint_button: IconButton
var speed_button: IconButton

var _acc: float = 0.0
var _ended: bool = false
var _end_timer: float = 0.0
var _toast: float = 0.0
var _tip: float = 0.0
var _tip_text: String = ""
var _run: int = 0
var _run_gap: float = 0.0
var _said: Dictionary = {}
var _say_gap: float = 0.0
var _launched_once: bool = false
var _overflow: HueGame.Roller
var _reduce: bool = false
var _charges: Dictionary = {}
var _pulse_hint: float = 0.0
var _watch: QualityWatch
var _offer: Control
var _lap: Dictionary = {}
var _rush: bool = false

## Play record for the results sheet, goals and stats.
var launches: int = 0
var pins_freed: int = 0
var best_lap: int = 0
var hints_used: int = 0
var wiped_by_colour: Dictionary = {}


func setup(lvl: HueLevel, set_: HueLevelSet, index: int = 0) -> void:
	level = lvl
	level_set = set_
	level_index = index
	colors = set_.colors
	step_seconds = set_.step_seconds
	game = HueGame.new(lvl, set_.letters)


func _ready() -> void:
	add_theme_constant_override("separation", Ui.GAP_M)
	_reduce = Save.flag("reduce_motion", false)
	hints_left = HINTS_PER_TRY + extra_hints
	_build()
	_refresh()
	_intro_tips()


func _build() -> void:
	var hud: HBoxContainer = Ui.hbox(Ui.GAP)
	progress = Meter.make(0, game.board.tiles_left(), Ui.GO, 64)
	progress.font_size = Ui.FONT_SMALL
	progress.glide = not _reduce
	hud.add_child(progress)
	belt_pips = BeltPips.new()
	belt_pips.total = game.belt_size
	belt_pips.custom_minimum_size = Vector2(maxi(150, game.belt_size * 40 + 30), 64)
	hud.add_child(belt_pips)
	add_child(hud)

	board = _make_stage()
	add_child(board)

	message = Ui.strong("", Ui.FONT_SMALL, Ui.MUTED)
	message.add_theme_color_override("font_outline_color", Color(Ui.INK, 0.6))
	message.add_theme_constant_override("outline_size", 8)
	message.max_lines_visible = 2
	message.set_anchors_preset(Control.PRESET_FULL_RECT)
	var message_slot: Control = Control.new()
	message_slot.custom_minimum_size = Vector2(0, MESSAGE_H)
	message_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message_slot.add_child(message)
	add_child(message_slot)

	var tray_row: HBoxContainer = Ui.hbox(12)
	tray_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tray_label = Ui.strong("", Ui.FONT_TINY, Ui.MUTED)
	tray_label.custom_minimum_size = Vector2(150, 0)
	tray_row.add_child(tray_label)
	for i: int in game.tray_size:
		var b: HueRollerButton = HueRollerButton.new()
		b.slot_style = true
		b.colors = colors
		b.still = _reduce
		b.custom_minimum_size = Vector2(SLOT, SLOT)
		var idx: int = i
		b.pressed.connect(func() -> void: _try_tray(idx))
		tray_row.add_child(b)
		tray_buttons.append(b)
	var tray_card: PanelContainer = Ui.panel(Color(Ui.INK, 0.42))
	var tray_box: StyleBoxFlat = Ui.box(Color(Ui.INK, 0.42), 44)
	tray_box.content_margin_left = 14
	tray_box.content_margin_right = 14
	tray_box.content_margin_top = 12
	tray_box.content_margin_bottom = 12
	tray_card.add_theme_stylebox_override("panel", tray_box)
	tray_card.add_child(tray_row)
	add_child(tray_card)

	var lanes_row: HBoxContainer = Ui.hbox(Ui.GAP_M)
	for i: int in game.lanes.size():
		var col: VBoxContainer = Ui.vbox(Ui.GAP_S)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b: HueRollerButton = HueRollerButton.new()
		b.colors = colors
		b.still = _reduce
		b.custom_minimum_size = Vector2(0, LANE_H)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx: int = i
		b.pressed.connect(func() -> void: _try_lane(idx))
		col.add_child(b)
		var q: HueQueue = HueQueue.new()
		q.colors = colors
		q.custom_minimum_size = Vector2(0, QUEUE_H)
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(q)
		lanes_row.add_child(col)
		lane_buttons.append(b)
		lane_queues.append(q)
	add_child(lanes_row)

	var actions: HBoxContainer = Ui.hbox(Ui.GAP)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_child(Ui.tactile(Ui.icon_button("restart", "Restart picture", restart)))
	hint_button = Ui.tactile(Ui.icon_button("hint", "Hint", show_hint))
	actions.add_child(hint_button)
	speed_button = Ui.tactile(Ui.icon_button("slow", "Belt speed", toggle_speed))
	actions.add_child(speed_button)
	add_child(actions)

	live = Ui.label("", Ui.FONT_TINY, Color(0, 0, 0, 0))
	live.custom_minimum_size = Vector2(0, 1)
	live.accessibility_live = DisplayServer.LIVE_POLITE
	live.clip_text = true
	add_child(live)

	if not lane_buttons.is_empty():
		lane_buttons[0].grab_focus.call_deferred()


## Graphics level in use: "high", "balanced", "saver" or "simple" (the flat board).
static func graphics_mode() -> String:
	var g: String = str(Save.get_value("graphics", "auto"))
	if g == "auto":
		g = str(Save.get_value("auto_level", "high"))
	return g if g in ["high", "balanced", "saver", "simple"] else "high"


func _make_stage() -> HueStage:
	var mode: String = graphics_mode()
	var s: HueStage
	if mode == "simple":
		s = HueStage2D.new()
	else:
		var s3: HueStage3D = HueStage3D.new()
		s3.quality = mode
		s3.clock.shake_scale = EffectsClock.shake_scale_for(str(Save.get_value("shake", "full")))
		s3.looks = HueLooks.equipped(Save.get_value("looks", {}), HueJournal.progress(Save.data))
		s = s3
	s.game = game
	s.colors = colors
	s.pin_color = level_set.pin_color
	s.symbols_on_tiles = Save.flag("symbols", false)
	s.aim_lines = Save.flag("aim", true)
	s.reduce_motion = _reduce
	s.fast = Save.flag("fast", false)
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_NONE
	praise = HuePraise.new()
	praise.calm = _reduce
	s.add_child(praise)
	return s


## Swaps the board drawer (after a Graphics change) and keeps the game as it is.
func rebuild_stage() -> void:
	var idx: int = board.get_index()
	var old: HueStage = board
	board = _make_stage()
	add_child(board)
	move_child(board, idx)
	remove_child(old)
	old.queue_free()
	_refresh()


## Auto graphics: drop a level when frames run slow; on Saver, offer the Simple board once.
func _watch_frame(delta: float) -> void:
	if str(Save.get_value("graphics", "auto")) != "auto" or not (board is HueStage3D):
		return
	if _watch == null:
		_watch = QualityWatch.new(graphics_mode(), Save.flag("simple_offered", false))
	match _watch.push(delta):
		"step_down":
			Save.set_value("auto_level", _watch.level_name())
			rebuild_stage()
		"offer_simple":
			Save.set_value("simple_offered", true)
			_offer_simple()


func _offer_simple() -> void:
	var box: PanelContainer = Ui.panel(Ui.PANEL_HI)
	var v: VBoxContainer = Ui.vbox(Ui.GAP_M)
	v.add_child(Ui.label("The 3D board is running slowly on this phone. Switch to the Simple board?", Ui.FONT_SMALL, Ui.TEXT))
	var row: HBoxContainer = Ui.hbox(Ui.GAP_M)
	var yes: Button = Ui.button("Use Simple board", func() -> void:
		Save.set_value("graphics", "simple")
		_close_offer()
		rebuild_stage())
	var no: Button = Ui.quiet(Ui.button("Keep 3D", _close_offer))
	for b: Button in [yes, no]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	v.add_child(row)
	box.add_child(v)
	# Laid over the foot of the board: as a row of its own it would push the board up.
	board.add_child(box)
	box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_offset(side, 0.0)
	_offer = box
	yes.grab_focus.call_deferred()


func _close_offer() -> void:
	if _offer != null:
		_offer.queue_free()
		_offer = null


func _step_time() -> float:
	return step_seconds * (FAST_FACTOR if Save.flag("fast", false) else 1.0) * (RUSH_FACTOR if _rush else 1.0)


## Share of the picture wiped so far, 0 to 100. Rounded down, so 100 means clean.
func percent_cleaned() -> int:
	return floori(100.0 * (progress.max_value - game.board.tiles_left()) / progress.max_value)


func _process(delta: float) -> void:
	_watch_frame(delta)
	if _pulse_hint > 0.0:
		_pulse_hint = maxf(0.0, _pulse_hint - delta)
		var k: float = 0.0 if _reduce else 0.5 + 0.5 * sin(_pulse_hint * 6.0)
		hint_button.modulate = Color.WHITE.lerp(Ui.GOLD, k * minf(1.0, _pulse_hint)) if _pulse_hint > 0.0 else Color.WHITE
	_toast = maxf(0.0, _toast - delta)
	_tip = maxf(0.0, _tip - delta)
	_run_gap = maxf(0.0, _run_gap - delta)
	if _run_gap <= 0.0:
		_run = 0
	_say_gap -= delta
	if _say_gap <= 0.0 and not _said.is_empty():
		_flush_said()
	if _toast <= 0.0 and message.has_meta("toast"):
		message.remove_meta("toast")
		_show_message()
	elif _tip <= 0.0 and message.text == _tip_text and _tip_text != "":
		_tip_text = ""
		_show_message()
	if _ended:
		_end_timer -= delta
		if _end_timer <= 0.0 and _end_timer > -1.0:
			_end_timer = -2.0
			_emit_end()
		return
	var st: float = _step_time()
	if not game.belt.is_empty():
		_acc += delta
		while _acc >= st:
			_acc -= st
			_do_step()
			if game.state != HueGame.State.PLAYING:
				break
	else:
		_acc = 0.0
	board.frac = clampf(_acc / st, 0.0, 1.0)
	if game.state != HueGame.State.PLAYING:
		_finish()


func _do_step() -> void:
	var cells: PackedInt32Array = game.board.cells.duplicate()
	var belt_before: Array = game.belt.duplicate()
	var tray_before: int = game.tray.size()
	_note_charges()
	game.step()
	_after_change(cells)
	if game.state == HueGame.State.LOST:
		_overflow = HueCoach.overflow_roller(belt_before, game)
		return
	if game.tray.size() > tray_before:
		tray_buttons[game.tray.size() - 1].park()
		var pressure: int = HueCoach.tray_pressure(game)
		Sfx.play("warn" if pressure > 0 else "pop")
		if pressure > 0:
			Sfx.haptic("tick")
			_say(HueCoach.tray_text(game))
		_tip_once("tray", "Leftover paint waits in the tray. Fill it and the picture is lost.")


## Compares the board before and after a launch or step and plays the effects.
func _after_change(before: PackedInt32Array) -> void:
	var b: HueBoard = game.board
	var wiped: Dictionary = {}
	var chain: int = _count_lap_wipes()
	for i: int in before.size():
		var was: int = before[i]
		if b.cells[i] != HueBoard.EMPTY or was == HueBoard.EMPTY:
			continue
		var c: Vector2i = Vector2i(i % b.w, floori(float(i) / b.w))
		if was == HueBoard.PIN:
			board.add_pin_pop(c)
			pins_freed += 1
		else:
			board.add_wipe(c, was)
			wiped[was] = int(wiped.get(was, 0)) + 1
	if not wiped.is_empty():
		Sfx.play("good", Sfx.semitone(maxi(chain, 1) - 1))
		Sfx.haptic("tick")
		_run += 1
		_run_gap = RUN_GAP
		for k: int in wiped:
			_said[k] = int(_said.get(k, 0)) + int(wiped[k])
			wiped_by_colour[k] = int(wiped_by_colour.get(k, 0)) + int(wiped[k])
		_tip_once("wipe", "A roller wipes the first tile it sees, when the colours match.")
	_refresh()


## Remembers the charge of every riding roller, to spot which ones wiped.
func _note_charges() -> void:
	_charges.clear()
	for r: HueGame.Roller in game.belt:
		_charges[r] = r.charge


## Counts this lap's wipes per roller, squashes the rollers that wiped and returns the longest chain.
func _count_lap_wipes() -> int:
	var chain: int = 0
	for r: HueGame.Roller in _charges:
		var used: int = int(_charges[r]) - r.charge
		if used <= 0:
			continue
		var n: int = int(_lap.get(r, 0)) + used
		_lap[r] = n
		chain = maxi(chain, n)
		best_lap = maxi(best_lap, n)
		board.on_roller_wipe(r, n)
		if HuePraise.word(n) != "":
			praise.cheer(HuePraise.word(n), board.size * Vector2(0.5, 0.42), colors[r.colour])
			Sfx.play("coin", Sfx.semitone(n))
			Sfx.haptic("select")
	_charges.clear()
	return chain


func _try_lane(i: int) -> void:
	var block: HueCoach.Block = HueCoach.lane_block(game, i)
	if block != HueCoach.Block.NONE:
		_refuse(lane_buttons[i], block)
		return
	var cells: PackedInt32Array = game.board.cells.duplicate()
	var r: HueGame.Roller = game.lanes[i].front()
	_lap[r] = 0
	_charges.clear()
	_charges[r] = r.charge
	game.launch_lane(i)
	_launched(lane_buttons[i], r, cells)


func _try_tray(i: int) -> void:
	var block: HueCoach.Block = HueCoach.tray_block(game, i)
	if block != HueCoach.Block.NONE:
		if block != HueCoach.Block.EMPTY:
			_refuse(tray_buttons[i], block)
		return
	var cells: PackedInt32Array = game.board.cells.duplicate()
	var r: HueGame.Roller = game.tray[i]
	_lap[r] = 0
	_charges.clear()
	_charges[r] = r.charge
	game.launch_tray(i)
	_launched(tray_buttons[i], r, cells)


func _launched(b: HueRollerButton, r: HueGame.Roller, cells: PackedInt32Array) -> void:
	Sfx.play("tap")
	Sfx.haptic("select")
	launches += 1
	board.on_launch(r)
	b.squash()
	_acc = 0.0
	_clear_hint()
	if not _launched_once:
		_launched_once = true
		for lb: HueRollerButton in lane_buttons:
			lb.highlighted = false
	_after_change(cells)
	_show_message()
	if not _rush and HueHint.will_finish(game):
		_rush = true


func _refuse(b: HueRollerButton, block: HueCoach.Block) -> void:
	if block == HueCoach.Block.ENDED:
		return
	Sfx.play("bad")
	Sfx.haptic("error")
	b.shake()
	toast(HueCoach.block_text(block))


func toast(text: String) -> void:
	_toast = TOAST_TIME
	message.set_meta("toast", true)
	message.text = text
	message.add_theme_color_override("font_color", Ui.WARN)
	_say(text)


func _tip_once(id: String, text: String) -> void:
	if Save.tip_seen(id):
		return
	Save.mark_tip(id)
	_show_tip(text)


func _show_tip(text: String) -> void:
	_tip_text = text
	_tip = TIP_TIME
	_show_message()
	_say(text)


func _show_message() -> void:
	if message.has_meta("toast"):
		return
	if _tip > 0.0:
		message.text = _tip_text
		message.add_theme_color_override("font_color", Ui.GOLD)
	elif not _launched_once:
		message.text = "Tap a roller to send it round the canvas"
		message.add_theme_color_override("font_color", Ui.MUTED)
	else:
		message.text = ""


func _intro_tips() -> void:
	if level_index == 0 and not Save.tip_seen("launch"):
		Save.mark_tip("launch")
		for lb: HueRollerButton in lane_buttons:
			lb.highlighted = true
	for row: String in level.rows:
		if row.contains("#"):
			_tip_once("pins", "Grey pins block the view. They melt when the tiles round them are gone.")
			break
	if stuck_hint:
		_show_tip("Want a hint? The bulb shows a good next roller.")
		_pulse_hint = 6.0
	_show_message()


func _refresh() -> void:
	var left: int = game.board.tiles_left()
	progress.value = progress.max_value - left
	progress.text = "%d tiles left" % left if left != 1 else "1 tile left"
	progress.accessibility_name = progress.text
	belt_pips.used = game.belt.size()
	var pressure: int = HueCoach.tray_pressure(game)
	tray_label.text = HueCoach.tray_text(game)
	var tray_colors: Array[Color] = [Ui.MUTED, Ui.WARN, Ui.WARN]
	tray_label.add_theme_color_override("font_color", tray_colors[pressure])
	for i: int in tray_buttons.size():
		var b: HueRollerButton = tray_buttons[i]
		b.roller = game.tray[i] if i < game.tray.size() else null
		b.pressure = pressure
		b.waiting = b.roller != null and HueCoach.tray_block(game, i) == HueCoach.Block.BELT_FULL
		b.last_free = pressure == 1 and i == game.tray.size()
		b.accessibility_name = "Tray slot %d: %s" % [i + 1, HueCoach.roller_text(b.roller, HueArt.NAMES) if b.roller != null else "empty"]
	for i: int in lane_buttons.size():
		var lane: Array = game.lanes[i]
		var b: HueRollerButton = lane_buttons[i]
		b.roller = lane.front() if not lane.is_empty() else null
		b.disabled = lane.is_empty()
		b.waiting = HueCoach.lane_block(game, i) == HueCoach.Block.BELT_FULL
		b.accessibility_name = "Lane %d: %s" % [i + 1, HueCoach.roller_text(b.roller, HueArt.NAMES) if b.roller != null else "empty"]
		b.accessibility_description = "%d more waiting" % maxi(lane.size() - 1, 0)
		lane_queues[i].rollers = lane
	hint_button.badge = str(hints_left)
	hint_button.disabled = hints_left <= 0
	var fast: bool = Save.flag("fast", false)
	speed_button.icon_color = Ui.GOLD if fast else Ui.TEXT
	speed_button.icon_name = "speed" if fast else "slow"
	speed_button.accessibility_name = "Belt speed: %s" % ("fast" if fast else "normal")
	speed_button.tooltip_text = speed_button.accessibility_name
	board.accessibility_name = board_summary()


func board_summary() -> String:
	var parts: PackedStringArray = []
	var left: Dictionary = HueCoach.colour_left(game)
	for k: int in left:
		parts.append("%d %s" % [int(left[k]), HueArt.colour_name(k)])
	return "%s picture, %d tiles left: %s" % [level.title, game.board.tiles_left(), ", ".join(parts)]


func _say(text: String) -> void:
	live.text = text


func _flush_said() -> void:
	var parts: PackedStringArray = []
	for k: int in _said:
		parts.append("%d %s" % [int(_said[k]), HueArt.colour_name(k)])
	_said.clear()
	_say_gap = SAY_GAP
	_say("Wiped %s. %d left." % [", ".join(parts), game.board.tiles_left()])


func show_hint() -> void:
	if hints_left <= 0 or game.state != HueGame.State.PLAYING:
		return
	var best: Dictionary = HueHint.best(game)
	if best.is_empty():
		toast("Wait for the belt: nothing can go out yet")
		return
	hints_left -= 1
	hints_used += 1
	_clear_hint()
	var idx: int = int(best["index"])
	var b: HueRollerButton = lane_buttons[idx] if best["from"] == "lane" else tray_buttons[idx]
	b.highlighted = true
	b.grab_focus()
	var where: String = "lane %d" % (idx + 1) if best["from"] == "lane" else "tray slot %d" % (idx + 1)
	var text: String = "Try the %s roller in %s" % [HueArt.colour_name(b.roller.colour), where]
	var wiped: int = int(best["wiped"])
	if wiped > 0:
		text += ": it wipes %d this lap" % wiped
	_show_tip(text)
	_refresh()


func _clear_hint() -> void:
	for b: HueRollerButton in tray_buttons + lane_buttons:
		b.highlighted = false
	if _tip > 0.0 and _tip_text.begins_with("Try the"):
		_tip = 0.0
		_show_message()


func toggle_speed() -> void:
	Save.set_value("fast", not Save.flag("fast", false))
	board.fast = Save.flag("fast", false)
	_refresh()


func restart() -> void:
	game = HueGame.new(level, level_set.letters)
	board.reset_game(game)
	hints_left = HINTS_PER_TRY + extra_hints
	launches = 0
	pins_freed = 0
	best_lap = 0
	hints_used = 0
	wiped_by_colour = {}
	_lap.clear()
	_acc = 0.0
	_ended = false
	_launched_once = false
	_overflow = null
	_rush = false
	_clear_hint()
	if level_index >= 0:
		Save.bump("plays", level_index)
	_refresh()
	_show_message()
	_say("Restarted. %s" % board_summary())


func _finish() -> void:
	if _ended:
		return
	_ended = true
	_end_timer = END_DELAY
	_refresh()
	if game.state == HueGame.State.WON:
		_end_timer = WIN_DELAY_CALM if _reduce else WIN_DELAY
		board.win_burst("Clean canvas!")
		_say("Clean canvas!")
	else:
		Sfx.play("bad")
		Sfx.haptic("thud")
		for b: HueRollerButton in tray_buttons:
			b.shake()
		_say("Tray overflowed")


func _emit_end() -> void:
	var won: bool = game.state == HueGame.State.WON
	var text: String = "Tray peaked at %d of %d." % [game.most_in_tray, game.tray_size]
	if not won:
		text = HueCoach.loss_text(_overflow, HueArt.NAMES)
	finished.emit(won, game.stars(), text)


func _unhandled_key_input(event: InputEvent) -> void:
	var k: InputEventKey = event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_R and k.shift_pressed:
		restart()
	elif k.keycode == KEY_H:
		show_hint()
	elif LANE_KEYS.has(k.keycode):
		var i: int = LANE_KEYS.find(k.keycode)
		if i < lane_buttons.size():
			_try_lane(i)
	elif TRAY_KEYS.has(k.keycode):
		var i: int = TRAY_KEYS.find(k.keycode)
		if i < tray_buttons.size():
			_try_tray(i)
	else:
		return
	get_viewport().set_input_as_handled()
