class_name Shell
extends Control
## Base main scene: title, level map, gallery, settings, help, game host, result sheets and back handling.
## Each app extends this and overrides the hooks in the first block.

const LEVEL_COLUMNS: int = 3
const CARD_PICTURE: int = 190
const SHAKE: Array = [["full", "Full"], ["low", "Low"], ["off", "Off"]]
const PRIVACY_URL: String = "https://nikhil914.github.io/hue-loop/privacy/"
const GRAPHICS: Array = [["auto", "Auto"], ["high", "High"], ["balanced", "Balanced"], ["saver", "Saver"], ["simple", "Simple board"]]

var _root: MarginContainer
## Page margins now in use: left, top, right, bottom.
var _margins: Vector4i = Vector4i(Ui.PAD, Ui.PAD, Ui.PAD, Ui.PAD)
var _overlay: Control
var _back: BackGate = BackGate.new()
var _screen: String = ""
var _level: int = 0
var _game: Control
## Date key while a daily is in play, "" for a picture.
var _daily: String = ""
var _version_taps: int = 0
var _perf: Label
var _perf_t: float = 0.0


func app_title() -> String:
	return ""


func tagline() -> String:
	return ""


func accent() -> Color:
	return Ui.GOOD


func level_count() -> int:
	return 0


func level_name(level: int) -> String:
	return "Level %d" % (level + 1)


## Returns a Control with signal finished(won: bool, stars: int, text: String).
func make_game(_level_index: int) -> Control:
	return Control.new()


## Picture or icon for a level card. reveal: 0 locked, 1 open, 2 cleared.
func level_preview(_level_index: int, _reveal: int) -> Control:
	return Control.new()


## Body of the help sheet.
func help_content() -> Control:
	return Control.new()


func star_rules() -> String:
	return ""


func win_title() -> String:
	return "Well played!"


func lose_title() -> String:
	return "Out of luck"


func lose_tip() -> String:
	return ""


## Adds lines under the title, for example a best score.
func title_extras(_box: VBoxContainer) -> void:
	pass


## Runs once at start, before the first screen.
func open_app() -> void:
	pass


## The screen a launch opens on.
func first_screen() -> void:
	show_title()


## Art at the top of the title screen.
func title_hero() -> Control:
	var logo: LoopLogo = LoopLogo.new()
	logo.custom_minimum_size = Vector2(0, 300)
	logo.still = reduce_motion()
	return logo


## Cards under the Play button, such as today's daily and goals.
func home_cards(_box: VBoxContainer) -> void:
	pass


## More title buttons: [[label, callable], ...].
func extra_screens() -> Array:
	return []


## Picture or icon for a gallery frame.
func gallery_picture(level_index: int, reveal: int) -> Control:
	return level_preview(level_index, reveal)


## Game control for a daily date key, with the same finished signal as make_game.
func make_daily(_key: String) -> Control:
	return Control.new()


func daily_title(key: String) -> String:
	return "Daily · %s" % key


## Called as a game ends, before stars are saved. Returns a report for result_extras.
func record_finish(_won: bool, _stars: int, _text: String) -> Dictionary:
	return {}


## Adds lines to the results sheet.
func result_extras(_box: VBoxContainer, _won: bool, _report: Dictionary) -> void:
	pass


func _ready() -> void:
	theme = Ui.theme(accent())
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg: ColorRect = ColorRect.new()
	bg.color = Ui.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_root = MarginContainer.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_read_safe_area()
	get_viewport().size_changed.connect(_read_safe_area)
	open_app()
	first_screen()
	_sync_perf_overlay()


## Phones report their cutout; a desktop window has none, so it keeps the plain page margin.
func _read_safe_area() -> void:
	if not OS.has_feature("mobile"):
		apply_safe_area(Vector2.ZERO, Rect2(), 0.0)
		return
	var gesture: float = Ui.GESTURE_DP * DisplayServer.screen_get_dpi() / 160.0
	apply_safe_area(Vector2(DisplayServer.window_get_size()), Rect2(DisplayServer.get_display_safe_area()), gesture)


## Sets the page margins for a window, its safe area and the bottom gesture strip, in screen pixels.
func apply_safe_area(window: Vector2, safe: Rect2, gesture: float) -> void:
	_margins = Ui.safe_margins(window, safe, get_viewport_rect().size, gesture)
	_root.add_theme_constant_override("margin_left", _margins.x)
	_root.add_theme_constant_override("margin_top", _margins.y)
	_root.add_theme_constant_override("margin_right", _margins.z)
	_root.add_theme_constant_override("margin_bottom", _margins.w)
	if _perf != null:
		_perf.position.y = _margins.y - Ui.PAD + Ui.GAP_S


## Debug builds only: fps, draw calls and primitives in the corner.
func _sync_perf_overlay() -> void:
	var on: bool = OS.is_debug_build() and Save.flag("perf_overlay", false)
	if on and _perf == null:
		_perf = Ui.label("", Ui.FONT_TINY, Ui.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
		_perf.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_perf.position = Vector2(-420, _margins.y - Ui.PAD + Ui.GAP_S)
		_perf.size = Vector2(400, 120)
		_perf.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_perf.add_theme_color_override("font_outline_color", Color.BLACK)
		_perf.add_theme_constant_override("outline_size", 6)
		add_child(_perf)
	elif not on and _perf != null:
		_perf.queue_free()
		_perf = null


func _process(delta: float) -> void:
	if _perf == null:
		return
	_perf_t -= delta
	if _perf_t > 0.0:
		return
	_perf_t = 0.5
	_perf.text = "%d fps\n%d draws\n%d prims" % [Engine.get_frames_per_second(), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))]


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _back.request(Time.get_ticks_msec()):
		go_back()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		# The cutout can be unknown while the app is still opening.
		if _root != null:
			_read_safe_area()


func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and KEY_BACK in [key.keycode, key.physical_keycode]:
		_back.key(key.pressed, Time.get_ticks_msec())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		go_back()
		get_viewport().set_input_as_handled()


func reduce_motion() -> bool:
	return Save.flag("reduce_motion", false)


func cleared() -> Array[bool]:
	return Save.cleared_list(level_count())


func is_open(level: int) -> bool:
	return Progress.open_levels(cleared())[level]


func current_level() -> int:
	return Progress.current(cleared())


func go_back() -> void:
	if _overlay != null:
		var was_results: bool = _overlay.has_meta("results")
		_close_overlay()
		if was_results:
			_leave_game()
		return
	match _screen:
		"game":
			_leave_game()
		"levels", "settings", "gallery", "looks", "stats":
			show_title()
		_:
			_ask_quit()


func show_title() -> void:
	_set_screen("title")
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(Ui.spacer())
	box.add_child(title_hero())
	box.add_child(Ui.label(app_title(), Ui.FONT_HUGE, accent()))
	box.add_child(Ui.label(tagline(), Ui.FONT_SMALL, Ui.MUTED))
	title_extras(box)
	if level_count() > 0:
		var stars_row: HBoxContainer = Ui.hbox(Ui.GAP_M)
		stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
		stars_row.add_child(Ui.stars(1, 52.0, 1))
		var total: Label = Ui.label("%d of %d stars" % [Save.total_stars(), level_count() * 3], Ui.FONT_SMALL, Ui.GOLD)
		total.autowrap_mode = TextServer.AUTOWRAP_OFF
		stars_row.add_child(total)
		box.add_child(stars_row)
	box.add_child(Ui.spacer())
	var cur: int = current_level()
	var fresh: bool = Save.total_stars() == 0
	var play_text: String = "Play" if fresh or level_count() == 0 else "Continue: %s" % level_name(cur)
	var play: Button = Ui.button(play_text, func() -> void: start_game(cur))
	box.add_child(play)
	home_cards(box)
	if level_count() > 0:
		var items: Array = [["Levels", show_levels], ["Gallery", show_gallery]]
		items.append_array(extra_screens())
		for k: int in range(0, items.size(), 2):
			var row: HBoxContainer = Ui.hbox(Ui.GAP)
			for item: Array in items.slice(k, k + 2):
				var b: Button = Ui.quiet(Ui.button(item[0], item[1]))
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(b)
			box.add_child(row)
	box.add_child(Ui.quiet(Ui.button("Settings", show_settings)))
	box.add_child(Ui.spacer())
	# Scrolls when the home cards make the screen taller than the phone.
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	_root.add_child(scroll)
	play.grab_focus.call_deferred()


func show_levels() -> void:
	_set_screen("levels")
	var box: VBoxContainer = Ui.vbox()
	box.add_child(_top_bar("Levels", show_title))
	box.add_child(Ui.label("%d of %d stars" % [Save.total_stars(), level_count() * 3], Ui.FONT_SMALL, Ui.GOLD))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid: GridContainer = GridContainer.new()
	grid.columns = LEVEL_COLUMNS
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", Ui.GAP)
	grid.add_theme_constant_override("v_separation", Ui.GAP)
	var open: Array[bool] = Progress.open_levels(cleared())
	var cur: int = current_level()
	var focus: Button = null
	for i: int in level_count():
		var card: Button = _level_card(i, open[i], i == cur)
		var idx: int = i
		card.pressed.connect(func() -> void:
			Sfx.play("tap")
			start_game(idx))
		grid.add_child(card)
		if i == cur:
			focus = card
	scroll.add_child(grid)
	box.add_child(scroll)
	_root.add_child(box)
	if focus != null:
		focus.grab_focus.call_deferred()
		scroll.ensure_control_visible.call_deferred(focus)


func _level_card(i: int, open: bool, current: bool) -> Button:
	var card: Button = Ui.quiet(Button.new())
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, CARD_PICTURE + 170)
	card.disabled = not open
	if current:
		var ring: StyleBoxFlat = Ui.box(Ui.PANEL_HI)
		ring.border_color = accent()
		ring.set_border_width_all(6)
		card.add_theme_stylebox_override("normal", ring)
	card.add_theme_stylebox_override("disabled", Ui.box(Ui.PANEL))
	var stars: int = Save.stars(i)
	var inner: VBoxContainer = Ui.vbox(Ui.GAP_S)
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.offset_top = Ui.GAP_M
	inner.offset_bottom = -Ui.GAP_M
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic: Control = level_preview(i, 2 if stars > 0 else (1 if open else 0))
	pic.custom_minimum_size = Vector2(0, CARD_PICTURE)
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not open:
		var lock: IconButton = IconButton.new()
		lock.icon_name = "lock"
		lock.icon_color = Ui.MUTED
		lock.flat = true
		lock.focus_mode = Control.FOCUS_NONE
		lock.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.add_child(lock)
	inner.add_child(pic)
	inner.add_child(Ui.label(level_name(i) if open else "%d" % (i + 1), Ui.FONT_TINY, Ui.TEXT if open else Ui.MUTED))
	var row: StarRow = Ui.stars(stars, 36.0)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	inner.add_child(row)
	for c: Node in inner.get_children():
		_ignore_mouse(c)
	card.add_child(inner)
	card.accessibility_name = "%s, %s" % [level_name(i), ("%d stars" % stars) if stars > 0 else ("open" if open else "locked")]
	return card


func _ignore_mouse(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: Node in n.get_children():
		_ignore_mouse(c)


func show_gallery() -> void:
	_set_screen("gallery")
	var box: VBoxContainer = Ui.vbox()
	box.add_child(_top_bar("Gallery", show_title))
	var done: int = 0
	for c: bool in cleared():
		if c:
			done += 1
	box.add_child(Ui.label("%d of %d pictures cleaned" % [done, level_count()], Ui.FONT_SMALL, Ui.MUTED))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid: GridContainer = GridContainer.new()
	grid.columns = LEVEL_COLUMNS
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", Ui.GAP)
	grid.add_theme_constant_override("v_separation", Ui.GAP)
	for i: int in level_count():
		var stars: int = Save.stars(i)
		var frame: PanelContainer = Ui.panel(Ui.PANEL)
		frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var inner: VBoxContainer = Ui.vbox(Ui.GAP_S)
		var pic: Control = gallery_picture(i, 2 if stars > 0 else 1)
		pic.custom_minimum_size = Vector2(0, CARD_PICTURE)
		inner.add_child(pic)
		inner.add_child(Ui.label(level_name(i) if stars > 0 else "?", Ui.FONT_TINY, Ui.TEXT if stars > 0 else Ui.MUTED))
		var row: StarRow = Ui.stars(stars, 32.0)
		row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		inner.add_child(row)
		frame.add_child(inner)
		frame.accessibility_name = "%s, %d stars" % [level_name(i), stars] if stars > 0 else "Picture %d, not cleaned yet" % (i + 1)
		grid.add_child(frame)
	scroll.add_child(grid)
	box.add_child(scroll)
	_root.add_child(box)


func show_settings() -> void:
	_set_screen("settings")
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	box.add_child(_top_bar("Settings", show_title))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list: VBoxContainer = Ui.vbox(Ui.GAP_M)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_child(_toggle("Sound", "sound", true))
	list.add_child(_toggle("Vibration", "haptics", true))
	list.add_child(_toggle("Reduce motion", "reduce_motion", false))
	list.add_child(_toggle("Colour symbols on tiles", "symbols", false))
	list.add_child(_toggle("Aim lines", "aim", true))
	list.add_child(_toggle("Fast belt", "fast", false))
	list.add_child(_cycle("Graphics", "graphics", GRAPHICS, "auto"))
	list.add_child(_cycle("Shake", "shake", SHAKE, "full"))
	var tips: Button = Ui.quiet(Ui.button("Replay tips", func() -> void: pass))
	tips.pressed.connect(func() -> void:
		Save.reset_tips()
		tips.text = "Tips will show again")
	list.add_child(tips)
	var reset: Button = Ui.quiet(Ui.button("Reset progress", func() -> void: pass))
	reset.pressed.connect(func() -> void:
		if reset.has_meta("armed"):
			Save.reset_progress()
			reset.remove_meta("armed")
			reset.text = "Progress reset"
			reset.remove_theme_color_override("font_color")
		else:
			reset.set_meta("armed", true)
			reset.text = "Tap again to erase all stars"
			reset.add_theme_color_override("font_color", Ui.BAD))
	list.add_child(reset)
	var about: HBoxContainer = Ui.hbox(Ui.GAP_M)
	for item: Array in [["Privacy policy", func() -> void: OS.shell_open(PRIVACY_URL)], ["Licences", show_licences]]:
		var b: Button = Ui.quiet(Ui.button(item[0], item[1]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		about.add_child(b)
	list.add_child(about)
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	var ver: Label = Ui.label("%s %s" % [app_title(), version], Ui.FONT_TINY, Ui.MUTED)
	if OS.is_debug_build():
		# Debug builds: tap the version five times for the frame overlay.
		ver.mouse_filter = Control.MOUSE_FILTER_STOP
		ver.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
				_version_taps += 1
				if _version_taps >= 5:
					_version_taps = 0
					Save.set_value("perf_overlay", not Save.flag("perf_overlay", false))
					_sync_perf_overlay())
	list.add_child(ver)
	scroll.add_child(list)
	box.add_child(scroll)
	_root.add_child(box)


## Notices for the engine, its libraries and the font, which their licences ask to ship with the app.
static func licence_text() -> String:
	var out: PackedStringArray = PackedStringArray()
	out.append("Made with Godot Engine\n\n" + Engine.get_license_text().strip_edges())
	out.append("Font: Fredoka\n\n" + FileAccess.get_file_as_string("res://kit/Fredoka-OFL.txt").strip_edges())
	var parts: PackedStringArray = PackedStringArray()
	for item: Dictionary in Engine.get_copyright_info():
		for part: Dictionary in item["parts"]:
			parts.append("%s: %s (%s)" % [item["name"], ", ".join(PackedStringArray(part["copyright"])), part["license"]])
	out.append("Libraries in Godot Engine\n\n" + "\n".join(parts))
	var texts: Dictionary = Engine.get_license_info()
	for key: String in texts:
		out.append("%s\n\n%s" % [key, str(texts[key]).strip_edges()])
	return "\n\n\n".join(out)


func show_licences() -> void:
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	box.add_child(Ui.label("Licences", Ui.FONT_BIG, accent()))
	var text: RichTextLabel = RichTextLabel.new()
	text.threaded = true
	text.custom_minimum_size = Vector2(0, minf(size.y * 0.6, 1150.0))
	text.add_theme_font_size_override("normal_font_size", Ui.FONT_TINY)
	text.add_theme_color_override("default_color", Ui.MUTED)
	text.text = licence_text()
	box.add_child(text)
	var close: Button = Ui.button("Close", _close_overlay)
	box.add_child(close)
	_show_sheet(box)
	close.grab_focus.call_deferred()


func show_help() -> void:
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	box.add_child(Ui.label("How to play", Ui.FONT_BIG, accent()))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, minf(size.y * 0.6, 1150.0))
	var content: Control = help_content()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	box.add_child(scroll)
	var close: Button = Ui.button("Got it", _close_overlay)
	box.add_child(close)
	_show_sheet(box)
	close.grab_focus.call_deferred()


func start_game(level: int) -> void:
	_set_screen("game")
	_level = level
	_daily = ""
	if level_count() > 0:
		Save.bump("plays", level)
	var box: VBoxContainer = Ui.vbox(Ui.GAP_M)
	var title: String = level_name(level) if level_count() > 0 else app_title()
	box.add_child(_play_bar(title, _leave_game))
	_game = make_game(level)
	_game.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_game.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game.connect("finished", _on_finished)
	box.add_child(_game)
	_root.add_child(box)


## Plays the daily picture of a date key ("" for today). A replay of a finished day is practice.
func start_daily(key: String) -> void:
	_set_screen("game")
	_daily = key
	_level = -1
	var box: VBoxContainer = Ui.vbox(Ui.GAP_M)
	box.add_child(_play_bar(daily_title(key), show_title))
	_game = make_daily(key)
	_game.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_game.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game.connect("finished", _on_finished)
	box.add_child(_game)
	_root.add_child(box)


## Top bar of the play screen: Back, title and Help, sized and raised like its other buttons.
func _play_bar(title: String, on_back: Callable) -> HBoxContainer:
	var bar: HBoxContainer = _top_bar(title, on_back)
	var pad: Node = bar.get_child(2)
	bar.remove_child(pad)
	pad.queue_free()
	Ui.tactile(bar.get_child(0) as IconButton)
	bar.add_child(Ui.tactile(Ui.icon_button("help", "How to play", show_help)))
	return bar


func _leave_game() -> void:
	if _daily != "":
		show_title()
		return
	if level_count() > 0:
		show_levels()
	else:
		show_title()


func _on_finished(won: bool, stars: int, text: String) -> void:
	var report: Dictionary = record_finish(won, stars, text)
	var daily: bool = _daily != ""
	if won and level_count() > 0 and not daily:
		Save.set_stars(_level, stars)
		Save.bump("clears", _level)
	Sfx.play("win" if won else "lose")
	Sfx.haptic("success" if won else "thud")
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	box.add_child(Ui.label(win_title() if won else lose_title(), Ui.FONT_BIG, Ui.GOOD if won else Ui.BAD))
	if won and stars > 0:
		var row: StarRow = Ui.stars(0, 110.0)
		row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(row)
		_fill_stars(row, stars)
	if text != "":
		box.add_child(Ui.label(text, Ui.FONT, Ui.TEXT))
	if won and star_rules() != "":
		box.add_child(Ui.label(star_rules(), Ui.FONT_TINY, Ui.MUTED))
	if not won and lose_tip() != "":
		box.add_child(Ui.label(lose_tip(), Ui.FONT_SMALL, Ui.MUTED))
	result_extras(box, won, report)
	var has_next: bool = won and level_count() > 0 and _level + 1 < level_count() and is_open(_level + 1) and not daily
	var focus: Button
	var key: String = _daily
	if daily:
		focus = Ui.button("Home", func() -> void:
			_close_overlay()
			show_title())
		box.add_child(focus)
		box.add_child(Ui.quiet(Ui.button("Practice again", func() -> void: start_daily(key))))
		if str(report.get("share", "")) != "":
			var copy: Button = Ui.quiet(Ui.button("Copy result", func() -> void: pass))
			var daily_text: String = str(report["share"])
			copy.pressed.connect(func() -> void:
				DisplayServer.clipboard_set(daily_text)
				copy.text = "Copied")
			box.add_child(copy)
		_show_sheet(box).set_meta("results", true)
		focus.grab_focus.call_deferred()
		return
	var retry: Button = Ui.button("Play again" if level_count() == 0 else "Replay", func() -> void: start_game(_level))
	var menu: Button = Ui.quiet(Ui.button("Levels", func() -> void:
		_close_overlay()
		_leave_game()))
	if has_next:
		focus = Ui.button("Next picture", func() -> void: start_game(_level + 1))
		box.add_child(focus)
		var row2: HBoxContainer = Ui.hbox(Ui.GAP)
		for b: Button in [Ui.quiet(retry), menu]:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row2.add_child(b)
		box.add_child(row2)
	else:
		focus = retry
		box.add_child(retry)
		box.add_child(menu)
	if won:
		var share: Button = Ui.quiet(Ui.button("Copy result", func() -> void: pass))
		var share_text: String = "%s · %s %s · %s" % [app_title(), level_name(_level), "★".repeat(stars) + "☆".repeat(3 - stars), text.trim_suffix(".")]
		share.pressed.connect(func() -> void:
			DisplayServer.clipboard_set(share_text)
			share.text = "Copied")
		box.add_child(share)
	_show_sheet(box).set_meta("results", true)
	focus.grab_focus.call_deferred()


func _fill_stars(row: StarRow, stars: int) -> void:
	# Bound to the row, so leaving the sheet early ends the count too.
	var tw: Tween = create_tween().bind_node(row)
	for k: int in stars:
		tw.tween_interval(0.25 if k == 0 else 0.3)
		var n: int = k + 1
		tw.tween_callback(func() -> void:
			row.filled = n
			Sfx.play("star", Sfx.semitone(k * 2))
			Sfx.haptic("tick"))
		if not reduce_motion():
			tw.tween_property(row, "scale", Vector2(1.12, 1.12), 0.08)
			tw.tween_property(row, "scale", Vector2.ONE, 0.12)
	row.resized.connect(func() -> void: row.pivot_offset = row.size * 0.5)


func _ask_quit() -> void:
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	box.add_child(Ui.label("Quit %s?" % app_title(), Ui.FONT_BIG))
	var stay: Button = Ui.button("Keep playing", _close_overlay)
	box.add_child(stay)
	box.add_child(Ui.quiet(Ui.button("Quit", func() -> void: get_tree().quit())))
	_show_sheet(box)
	stay.grab_focus.call_deferred()


## Bottom sheet over a dimmed screen. Tapping the dim area does nothing, so a stray tap never skips a result.
func _show_sheet(content: Control) -> Control:
	_close_overlay()
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	var col: VBoxContainer = VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.add_child(Ui.spacer())
	var panel: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = Ui.box(Ui.PANEL, Ui.RADIUS_SHEET)
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	panel.add_theme_stylebox_override("panel", sb)
	var m: MarginContainer = Ui.margin(content, Ui.PAD)
	m.add_theme_constant_override("margin_bottom", Ui.PAD + _margins.w)
	panel.add_child(m)
	col.add_child(panel)
	shade.add_child(col)
	add_child(shade)
	_overlay = shade
	shade.modulate.a = 0.0
	var tw: Tween = create_tween().bind_node(shade)
	tw.tween_property(shade, "modulate:a", 1.0, Ui.FAST if reduce_motion() else Ui.BASE)
	return shade


func _close_overlay() -> void:
	if _overlay != null:
		_overlay.queue_free()
		_overlay = null


func _set_screen(name: String) -> void:
	_close_overlay()
	# Menus and sheets run at 30 fps to save battery; the play screen gets 60.
	Engine.max_fps = 60 if name == "game" else 30
	_screen = name
	_game = null
	Ui.clear(_root)


func _top_bar(title: String, on_back: Callable) -> HBoxContainer:
	var bar: HBoxContainer = Ui.hbox(Ui.GAP_M)
	bar.add_child(Ui.icon_button("back", "Back", on_back))
	var l: Label = Ui.label(title, Ui.FONT_TITLE, Ui.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bar.add_child(l)
	var pad: Control = Control.new()
	pad.custom_minimum_size = Vector2(Ui.ICON, 0)
	bar.add_child(pad)
	return bar


func _toggle(text: String, key: String, fallback: bool) -> Button:
	var b: Button = Ui.quiet(Button.new())
	b.custom_minimum_size = Vector2(0, Ui.BUTTON_H)
	b.toggle_mode = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.accessibility_name = text
	var on_box: StyleBoxFlat = Ui.box(Color(accent(), 0.3))
	on_box.border_color = accent()
	on_box.set_border_width_all(4)
	b.add_theme_stylebox_override("pressed", on_box)
	b.add_theme_stylebox_override("hover_pressed", on_box)
	var refresh: Callable = func() -> void:
		var on: bool = Save.flag(key, fallback)
		b.set_pressed_no_signal(on)
		b.text = "%s:  %s" % [text, "On" if on else "Off"]
		b.add_theme_color_override("font_color", Ui.TEXT if on else Ui.MUTED)
		b.add_theme_color_override("font_pressed_color", Ui.TEXT)
	refresh.call()
	b.toggled.connect(func(_on: bool) -> void:
		Save.set_value(key, not Save.flag(key, fallback))
		refresh.call()
		Sfx.play("tap"))
	return b


## Settings row that steps through fixed choices: [[value, label], ...].
func _cycle(text: String, key: String, options: Array, fallback: String) -> Button:
	var b: Button = Ui.quiet(Button.new())
	b.custom_minimum_size = Vector2(0, Ui.BUTTON_H)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var refresh: Callable = func() -> void:
		var cur: String = str(Save.get_value(key, fallback))
		var label: String = str(options[0][1])
		for o: Array in options:
			if str(o[0]) == cur:
				label = str(o[1])
		b.text = "%s:  %s" % [text, label]
		b.accessibility_name = b.text
	refresh.call()
	b.pressed.connect(func() -> void:
		var cur: String = str(Save.get_value(key, fallback))
		var i: int = 0
		for k: int in options.size():
			if str(options[k][0]) == cur:
				i = k
		Save.set_value(key, str(options[(i + 1) % options.size()][0]))
		refresh.call()
		Sfx.play("tap"))
	return b
