class_name Shell
extends Control
## Base main scene: home, level map, gallery, settings, help, game host, results and back handling.
## Each app extends this and overrides the hooks in the first block.

const GALLERY_COLUMNS: int = 3
const CARD_PICTURE: int = 230
## Seconds after a touch that menus stay at 60 fps before resting at 30.
const AWAKE: float = 2.5
const SHAKE: Array = [["full", "Full"], ["low", "Low"], ["off", "Off"]]
const PRIVACY_URL: String = "https://nikhil914.github.io/hue-loop/privacy/"
const GRAPHICS: Array = [["auto", "Auto"], ["high", "High"], ["balanced", "Balanced"], ["saver", "Saver"], ["simple", "Simple board"]]

var _page: PageBack
var _frame: VBoxContainer
var _root: MarginContainer
var _nav: NavBar
var _scroll: TouchScroll
var _awake: float = AWAKE
## Page margins now in use: left, top, right, bottom.
var _margins: Vector4i = Vector4i(Ui.PAD, Ui.PAD, Ui.PAD, Ui.PAD)
var _overlay: Control
var _back: BackGate = BackGate.new()
var _screen: String = ""
var _level: int = 0
var _game: Control
## Date key while a daily is in play, "" for a picture.
var _daily: String = ""
## Scroll place to go back to when a page is rebuilt, or -1.
var _kept_scroll: int = -1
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


## Game name at the top of the home screen.
func title_mark() -> Control:
	return Ui.title(app_title(), Ui.FONT_HUGE)


## Pills along the top of the home screen.
func home_pills(_row: HBoxContainer) -> void:
	pass


## Difficulty tag of a level: "", "Tricky" or "Hard".
func level_tag(_level_index: int) -> String:
	return ""


## Name without the number.
func level_title(level: int) -> String:
	return level_name(level)


## Packs on the map and in the gallery: [[name, first level, one past the last], ...].
func packs() -> Array:
	return [["", 0, level_count()]]


## Page colours of the play screen: [top, bottom].
func play_tint() -> Array[Color]:
	return [Ui.PAGE_TOP, Ui.PAGE_BOTTOM]


## Line under one or two stars that says how to get more.
func star_tip(_stars: int) -> String:
	return ""


## Headline of a lost try.
func lose_headline(_report: Dictionary) -> String:
	return lose_title()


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


## More tabs: [[id, icon, label, callable], ...].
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
	_page = PageBack.new()
	_page.still = reduce_motion()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_page)
	_frame = Ui.vbox(0)
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_root = MarginContainer.new()
	_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_root)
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
	_sync_nav()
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
	if _screen != "game" and _awake > 0.0:
		_awake -= delta
		if _awake <= 0.0:
			Engine.max_fps = 30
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
	_wake()
	var key: InputEventKey = event as InputEventKey
	if key != null and KEY_BACK in [key.keycode, key.physical_keycode]:
		_back.key(key.pressed, Time.get_ticks_msec())


## Full frame rate while something happens, so scrolling and transitions stay smooth.
func _wake() -> void:
	_awake = AWAKE
	Engine.max_fps = 60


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
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var top: HBoxContainer = Ui.hbox(12)
	home_pills(top)
	top.add_child(Ui.spacer())
	top.add_child(Ui.icon_button("settings", "Settings", show_settings))
	box.add_child(top)
	box.add_child(title_mark())
	box.add_child(title_hero())
	var cur: int = current_level()
	if level_count() > 0:
		var name_row: HBoxContainer = Ui.hbox(Ui.GAP_M)
		name_row.alignment = BoxContainer.ALIGNMENT_CENTER
		var l: Label = Ui.title(level_name(cur), Ui.FONT_TITLE)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		name_row.add_child(l)
		if level_tag(cur) != "":
			name_row.add_child(tag_pill(level_tag(cur)))
		box.add_child(name_row)
	var play: Button = Ui.button("Play", func() -> void: start_game(cur))
	play.custom_minimum_size = Vector2(700, 190)
	play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play.add_theme_font_size_override("font_size", 84)
	play.add_theme_constant_override("outline_size", 16)
	play.accessibility_name = "Play %s" % level_name(cur) if level_count() > 0 else "Play"
	Ui.candy(play, Ui.GO, 18)
	box.add_child(play)
	home_cards(box)
	box.add_child(Ui.spacer())
	_show_page(null, box)
	play.grab_focus.call_deferred()
	if not reduce_motion():
		play.resized.connect(func() -> void: play.pivot_offset = play.size * 0.5)
		var tw: Tween = play.create_tween().set_loops()
		tw.tween_property(play, "scale", Vector2(1.02, 1.02), 0.9).set_trans(Tween.TRANS_SINE)
		tw.tween_property(play, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)


## Puts a page on show: an optional fixed header over content that scrolls.
## Rebuilding the page that is already open keeps its place.
func _show_page(header: Control, content: Control) -> TouchScroll:
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	if header != null:
		box.add_child(header)
	# Space for shadows, and so the last card can scroll clear of the tabs.
	var pad: MarginContainer = Ui.margin(content, 0)
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_bottom", Ui.GAP)
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll = TouchScroll.new(pad)
	box.add_child(_scroll)
	_root.add_child(box)
	if _kept_scroll > 0:
		_scroll.restore(_kept_scroll)
	return _scroll


static func tag_color(tag: String) -> Color:
	return Color("#ff7a7a") if tag == "Hard" else Ui.WARN


static func tag_pill(tag: String) -> PanelContainer:
	var p: PanelContainer = Ui.pill("", tag, Ui.INK, tag_color(tag), 56)
	var sb: StyleBoxFlat = p.get_theme_stylebox("panel") as StyleBoxFlat
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	for l: Node in p.find_children("*", "Label", true, false):
		(l as Label).add_theme_color_override("font_color", Ui.INK)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p


## Header of a tab page: a large title with a pill on the right.
func _tab_header(title: String, icon: String, note: String) -> HBoxContainer:
	var row: HBoxContainer = Ui.hbox(Ui.GAP_M)
	row.custom_minimum_size = Vector2(0, 120)
	var l: Label = Ui.title(title, Ui.FONT_BIG)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	if note != "":
		var p: PanelContainer = Ui.pill(icon, note)
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(p)
	return row


func _star_note() -> String:
	return "%d / %d" % [Save.total_stars(), level_count() * 3]


func show_levels() -> void:
	_set_screen("levels")
	var map: LevelMap = LevelMap.new()
	var open: Array[bool] = Progress.open_levels(cleared())
	var cur: int = current_level()
	for p: Array in packs():
		map.add_banner(_pack_banner(p))
		for i: int in range(int(p[1]), int(p[2])):
			map.add_stop(_map_stop(i, open[i], i == cur))
	var scroll: TouchScroll = _show_page(_tab_header("Levels", "star", _star_note()), map)
	if level_count() > 0 and _kept_scroll < 0:
		_center_on(scroll, map.stop(cur))


func _center_on(scroll: TouchScroll, c: Control) -> void:
	# Two frames: one for the page to get its size, one for the map to place its stops.
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(c) and c.is_inside_tree():
		scroll.scroll_vertical = int(c.position.y + c.size.y * 0.5 - scroll.size.y * 0.5)
		c.grab_focus()


func _map_stop(i: int, open: bool, current: bool) -> LevelMap.Stop:
	var s: LevelMap.Stop = LevelMap.Stop.new()
	var stars: int = Save.stars(i)
	s.number = i + 1
	s.stars = stars
	s.tag = level_tag(i)
	s.still = reduce_motion()
	if stars > 0:
		s.kind = LevelMap.Stop.Kind.CLEARED
		var pic: Control = level_preview(i, 2)
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.offset_left = 34
		pic.offset_top = 26
		pic.offset_right = -34
		pic.offset_bottom = -52
		s.add_child(pic)
	elif open:
		s.kind = LevelMap.Stop.Kind.CURRENT if current else LevelMap.Stop.Kind.OPEN
	s.disabled = not open
	s.add_top()
	s.pressed.connect(func() -> void:
		Sfx.play("tap")
		Sfx.haptic("tick")
		start_game(i))
	s.accessibility_name = "%s, %s%s" % [level_name(i), ("%d stars" % stars) if stars > 0 else ("open" if open else "locked"), ", " + s.tag if s.tag != "" else ""]
	return s


## pack: [name, first level, one past the last].
func _pack_banner(pack: Array) -> Control:
	var done: int = 0
	var clean: Array[bool] = cleared()
	for i: int in range(int(pack[1]), int(pack[2])):
		if clean[i]:
			done += 1
	var total: int = int(pack[2]) - int(pack[1])
	var card: PanelContainer = Ui.panel(Ui.PANEL)
	var v: VBoxContainer = Ui.vbox(12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var row: HBoxContainer = Ui.hbox(Ui.GAP_M)
	var l: Label = Ui.strong(str(pack[0]), Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	if done == total:
		row.add_child(Ui.glyph("check", 56, Ui.GOOD))
	v.add_child(row)
	v.add_child(Meter.make(done, total, Ui.GOLD if done == total else Color("#2f8fff"), 44, "%d / %d cleaned" % [done, total]))
	card.add_child(v)
	card.accessibility_name = "%s, %d of %d cleaned" % [pack[0], done, total]
	return card


func show_gallery() -> void:
	_set_screen("gallery")
	var clean: Array[bool] = cleared()
	var list: VBoxContainer = Ui.vbox(Ui.GAP)
	for p: Array in packs():
		list.add_child(_pack_banner(p))
		var grid: GridContainer = GridContainer.new()
		grid.columns = GALLERY_COLUMNS
		grid.add_theme_constant_override("h_separation", Ui.GAP_M)
		grid.add_theme_constant_override("v_separation", Ui.GAP_M)
		for i: int in range(int(p[1]), int(p[2])):
			grid.add_child(_gallery_frame(i))
		list.add_child(grid)
	_show_page(_tab_header("Gallery", "gallery", "%d / %d" % [clean.count(true), level_count()]), list)


func _gallery_frame(i: int) -> Control:
	var stars: int = Save.stars(i)
	var inner: VBoxContainer = Ui.vbox(Ui.GAP_S)
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pic: Control = gallery_picture(i, 2 if stars > 0 else 1)
	pic.custom_minimum_size = Vector2(0, CARD_PICTURE)
	inner.add_child(pic)
	inner.add_child(Ui.strong(level_title(i) if stars > 0 else "%d" % (i + 1), Ui.FONT_TINY, Ui.TEXT if stars > 0 else Ui.MUTED))
	if stars > 0:
		var row: StarRow = Ui.stars(stars, 38.0)
		row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		inner.add_child(row)
	inner.accessibility_name = "%s, %d stars" % [level_name(i), stars] if stars > 0 else "Picture %d, not cleaned yet" % (i + 1)
	return inner


## Titled card for a group of settings.
func _section(title: String, rows: Array[Control]) -> PanelContainer:
	var card: PanelContainer = Ui.panel(Ui.PANEL)
	var v: VBoxContainer = Ui.vbox(0)
	v.add_child(Ui.strong(title, Ui.FONT_SMALL, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	for r: Control in rows:
		v.add_child(r)
	card.add_child(v)
	return card


func show_settings() -> void:
	_set_screen("settings")
	var list: VBoxContainer = Ui.vbox(Ui.GAP)
	list.add_child(_section("Sound and touch", [
		_toggle("Sound", "sound", true),
		_toggle("Vibration", "haptics", true),
	]))
	list.add_child(_section("Board", [
		_toggle("Fast belt", "fast", false),
		_toggle("Aim lines", "aim", true),
		_toggle("Colour symbols on tiles", "symbols", false),
	]))
	list.add_child(_section("Graphics", [
		_cycle("Quality", "graphics", GRAPHICS, "auto"),
		_cycle("Shake", "shake", SHAKE, "full"),
		_toggle("Reduce motion", "reduce_motion", false),
	]))
	var more: PanelContainer = Ui.panel(Ui.PANEL)
	var v: VBoxContainer = Ui.vbox(Ui.GAP_M)
	v.add_child(Ui.strong("Help and data", Ui.FONT_SMALL, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	v.add_child(Ui.quiet(Ui.button("How to play", show_help)))
	var tips: Button = Ui.quiet(Ui.button("Replay tips", func() -> void: pass))
	tips.pressed.connect(func() -> void:
		Save.reset_tips()
		tips.text = "Tips will show again")
	v.add_child(tips)
	var about: HBoxContainer = Ui.hbox(Ui.GAP_M)
	for item: Array in [["Privacy policy", func() -> void: OS.shell_open(PRIVACY_URL)], ["Licences", show_licences]]:
		var b: Button = Ui.quiet(Ui.button(item[0], item[1]))
		b.add_theme_font_size_override("font_size", Ui.FONT_BODY)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		about.add_child(b)
	v.add_child(about)
	var reset: Button = Ui.quiet(Ui.button("Reset progress", func() -> void: pass))
	reset.pressed.connect(func() -> void:
		if reset.has_meta("armed"):
			Save.reset_progress()
			reset.remove_meta("armed")
			reset.text = "Progress reset"
			Ui.quiet(reset)
		else:
			reset.set_meta("armed", true)
			reset.text = "Tap again to erase all stars"
			Ui.candy(reset, Color("#d8344f")))
	v.add_child(reset)
	more.add_child(v)
	list.add_child(more)
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	var ver: Label = Ui.label("%s %s" % [app_title(), version], Ui.FONT_TINY, Ui.MUTED)
	if OS.is_debug_build():
		# Debug builds: tap the version five times for the frame overlay.
		ver.mouse_filter = Control.MOUSE_FILTER_PASS
		ver.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
				_version_taps += 1
				if _version_taps >= 5:
					_version_taps = 0
					Save.set_value("perf_overlay", not Save.flag("perf_overlay", false))
					_sync_perf_overlay())
	list.add_child(ver)
	_show_page(_top_bar("Settings", show_title), list)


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
	var text: RichTextLabel = RichTextLabel.new()
	text.fit_content = true
	text.scroll_active = false
	text.add_theme_font_size_override("normal_font_size", Ui.FONT_TINY)
	text.add_theme_color_override("default_color", Ui.MUTED)
	text.text = licence_text()
	_show_text_sheet("Licences", text, "Close")


func show_help() -> void:
	_show_text_sheet("How to play", help_content(), "Got it")


func _show_text_sheet(title: String, content: Control, close_text: String) -> void:
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	box.add_child(Ui.title(title))
	var scroll: TouchScroll = TouchScroll.new(content)
	scroll.custom_minimum_size = Vector2(0, minf(size.y * 0.6, 1150.0))
	box.add_child(scroll)
	var close: Button = Ui.button(close_text, _close_overlay)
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
	box.add_child(_play_bar(title, _leave_game, level_tag(level) if level_count() > 0 else ""))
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


## Top bar of the play screen: Back, title with its tag and Help, sized like its other buttons.
func _play_bar(title: String, on_back: Callable, tag: String = "") -> HBoxContainer:
	var bar: HBoxContainer = Ui.hbox(Ui.GAP_M)
	bar.add_child(Ui.tactile(Ui.icon_button("back", "Back", on_back)))
	var mid: VBoxContainer = Ui.vbox(4)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l: Label = Ui.title(title, Ui.FONT_TITLE)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mid.add_child(l)
	if tag != "":
		var p: PanelContainer = tag_pill(tag)
		p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		mid.add_child(p)
	bar.add_child(mid)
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
	var calm: bool = reduce_motion()
	var body: VBoxContainer = Ui.vbox(Ui.GAP)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var head: Label = Ui.title(win_title() if won else lose_headline(report), 92, Ui.GOLD if won else Ui.TEXT)
	body.add_child(head)
	if won and stars > 0:
		var row: StarRow = Ui.stars(0, 190.0)
		row.custom_minimum_size = Vector2(660, 240)
		row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		row.accessibility_name = "%d of 3 stars" % stars
		body.add_child(row)
		_fill_stars(row, stars)
	if won and star_tip(stars) != "":
		body.add_child(Ui.label(star_tip(stars), Ui.FONT_TINY, Ui.MUTED))
	if not won and text != "":
		body.add_child(Ui.label(text, Ui.FONT_BODY, Ui.TEXT))
	result_extras(body, won, report)
	if not won and lose_tip() != "":
		body.add_child(Ui.label(lose_tip(), Ui.FONT_SMALL, Ui.MUTED))
	Ui.pop_in(head, 0.0, calm)
	var foot: VBoxContainer = Ui.vbox(Ui.GAP_M)
	var has_next: bool = won and level_count() > 0 and _level + 1 < level_count() and is_open(_level + 1) and not daily
	var level: int = _level
	var key: String = _daily
	var again: Callable = func() -> void: start_game(level)
	if daily:
		again = func() -> void: start_daily(key)
	var focus: Button
	if has_next:
		focus = Ui.button("Next: %s" % level_name(level + 1), func() -> void: start_game(level + 1))
	elif daily:
		focus = Ui.button("Done", func() -> void:
			_close_overlay()
			show_title())
	else:
		focus = Ui.button("Play again" if won else "Try again", again)
		if not won:
			Ui.candy(focus, Ui.HOT, 18)
	focus.custom_minimum_size = Vector2(0, 176)
	focus.add_theme_font_size_override("font_size", 60)
	focus.add_theme_constant_override("outline_size", 12)
	foot.add_child(focus)
	var side: HBoxContainer = Ui.hbox(Ui.GAP_M)
	if has_next or daily:
		side.add_child(_side_button("restart", "Practice" if daily else "Replay", again))
	if not daily:
		side.add_child(_side_button("map", "Levels", func() -> void:
			_close_overlay()
			_leave_game()))
	var share: String = str(report.get("share", ""))
	if share == "" and won:
		share = "%s · %s %s · %s" % [app_title(), level_name(level), "★".repeat(stars) + "☆".repeat(3 - stars), text.trim_suffix(".")]
	if share != "":
		side.add_child(_copy_button(share))
	foot.add_child(side)
	_show_results(body, foot, won)
	focus.grab_focus.call_deferred()


func _side_button(icon: String, text: String, on_press: Callable) -> Button:
	var b: Button = Ui.quiet(Ui.button(text, on_press))
	b.add_theme_font_size_override("font_size", Ui.FONT_SMALL)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var g: Glyph = Ui.glyph(icon, 44)
	g.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	g.position = Vector2(24, -28)
	b.add_child(g)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		(b.get_theme_stylebox(state) as StyleBox).content_margin_left = 76
	return b


func _copy_button(text: String) -> Button:
	var b: Button = _side_button("copy", "Copy", func() -> void: DisplayServer.clipboard_set(text))
	b.accessibility_name = "Copy result"
	b.pressed.connect(func() -> void: b.text = "Copied")
	return b


## Full-screen results: the body scrolls if a small phone needs it, the buttons stay put.
func _show_results(body: Control, foot: Control, won: bool) -> void:
	_close_overlay()
	_wake()
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(Ui.INK, 0.97)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	if won:
		var rays: Rays = Rays.new()
		rays.still = reduce_motion()
		rays.set_anchors_preset(Control.PRESET_FULL_RECT)
		rays.anchor_bottom = 0.7
		rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.add_child(rays)
	var m: MarginContainer = Ui.margin(Control.new(), 0)
	m.get_child(0).queue_free()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", _margins.x + Ui.GAP_M)
	m.add_theme_constant_override("margin_top", _margins.y)
	m.add_theme_constant_override("margin_right", _margins.z + Ui.GAP_M)
	m.add_theme_constant_override("margin_bottom", _margins.w)
	var col: VBoxContainer = Ui.vbox(Ui.GAP)
	col.add_child(TouchScroll.new(body))
	col.add_child(foot)
	m.add_child(col)
	shade.add_child(m)
	if won and not reduce_motion():
		shade.add_child(Confetti.new())
	add_child(shade)
	_overlay = shade
	shade.set_meta("results", true)
	shade.modulate.a = 0.0
	shade.create_tween().tween_property(shade, "modulate:a", 1.0, Ui.FAST if reduce_motion() else Ui.BASE)


func _fill_stars(row: StarRow, stars: int) -> void:
	# Bound to the row, so leaving the sheet early ends the count too.
	var tw: Tween = create_tween().bind_node(row)
	for k: int in stars:
		tw.tween_interval(0.25 if k == 0 else 0.3)
		var n: int = k + 1
		tw.tween_callback(func() -> void:
			row.land(n, reduce_motion())
			Sfx.play("star", Sfx.semitone(k * 4))
			Sfx.haptic("select"))


func _ask_quit() -> void:
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	box.add_child(Ui.title("Quit %s?" % app_title()))
	var stay: Button = Ui.button("Keep playing", _close_overlay)
	box.add_child(stay)
	box.add_child(Ui.quiet(Ui.button("Quit", func() -> void: get_tree().quit())))
	_show_sheet(box)
	stay.grab_focus.call_deferred()


## Bottom sheet over a dimmed screen. Tapping the dim area does nothing, so a stray tap never skips a result.
func _show_sheet(content: Control) -> Control:
	_close_overlay()
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(Ui.INK, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	var col: VBoxContainer = VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.add_child(Ui.spacer())
	var panel: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = Ui.card_box(Ui.PANEL, Ui.RADIUS_SHEET)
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
	if not reduce_motion():
		col.offset_top = 90
		col.offset_bottom = 90
		for side: String in ["offset_top", "offset_bottom"]:
			tw.parallel().tween_property(col, side, 0.0, Ui.BASE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_wake()
	return shade


func _close_overlay() -> void:
	if _overlay != null:
		_overlay.queue_free()
		_overlay = null


func _set_screen(name: String) -> void:
	_close_overlay()
	_wake()
	_kept_scroll = -1
	if name == _screen and is_instance_valid(_scroll):
		_kept_scroll = _scroll.scroll_vertical
	var moved: bool = name != _screen
	_screen = name
	_game = null
	_scroll = null
	Ui.clear(_root)
	_sync_nav()
	var tint: Array[Color] = [Ui.PAGE_TOP, Ui.PAGE_BOTTOM]
	if name == "game":
		tint = play_tint()
	_page.tint(tint[0], tint[1])
	_page.still = reduce_motion()
	if moved:
		_root.modulate.a = 0.0
		var tw: Tween = _root.create_tween()
		tw.tween_property(_root, "modulate:a", 1.0, Ui.FAST if reduce_motion() else Ui.BASE)
		if not reduce_motion():
			_root.pivot_offset = _root.size * 0.5
			_root.scale = Vector2(0.97, 0.97)
			tw.parallel().tween_property(_root, "scale", Vector2.ONE, Ui.BASE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _sync_nav() -> void:
	if _nav != null:
		_frame.remove_child(_nav)
		_nav.queue_free()
		_nav = null
	if level_count() > 0 and _screen in ["title", "levels", "gallery", "looks", "stats"] and Save.total_stars() > 0:
		var tabs: Array = [["levels", "map", "Levels", show_levels], ["title", "home", "Home", show_title], ["gallery", "gallery", "Gallery", show_gallery]]
		var extra: Array = extra_screens()
		if extra.size() == 2:
			tabs = [extra[0]] + tabs + [extra[1]]
		_nav = NavBar.make(tabs, _screen, maxi(0, _margins.w - Ui.PAD))
		_frame.add_child(_nav)
	# The tab bar covers the swipe bar itself.
	_root.add_theme_constant_override("margin_bottom", 0 if _nav != null else _margins.w)


func _top_bar(title: String, on_back: Callable) -> HBoxContainer:
	var bar: HBoxContainer = Ui.hbox(Ui.GAP_M)
	bar.add_child(Ui.icon_button("back", "Back", on_back))
	var l: Label = Ui.title(title, Ui.FONT_BIG)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bar.add_child(l)
	var pad: Control = Control.new()
	pad.custom_minimum_size = Vector2(Ui.ICON, 0)
	bar.add_child(pad)
	return bar


func _toggle(text: String, key: String, fallback: bool) -> SwitchRow:
	var b: SwitchRow = SwitchRow.new()
	b.toggle_mode = true
	b.label = text
	var refresh: Callable = func() -> void:
		b.on = Save.flag(key, fallback)
		b.set_pressed_no_signal(b.on)
		b.accessibility_name = "%s, %s" % [text, "on" if b.on else "off"]
	refresh.call()
	b.toggled.connect(func(_on: bool) -> void:
		Save.set_value(key, not Save.flag(key, fallback))
		refresh.call()
		_page.still = reduce_motion()
		Sfx.play("tap")
		Sfx.haptic("tick"))
	return b


## Settings row that steps through fixed choices: [[value, label], ...].
func _cycle(text: String, key: String, options: Array, fallback: String) -> SwitchRow:
	var b: SwitchRow = SwitchRow.new()
	b.label = text
	var refresh: Callable = func() -> void:
		var cur: String = str(Save.get_value(key, fallback))
		b.value = str(options[0][1])
		for o: Array in options:
			if str(o[0]) == cur:
				b.value = str(o[1])
		b.accessibility_name = "%s, %s" % [text, b.value]
	refresh.call()
	b.pressed.connect(func() -> void:
		var cur: String = str(Save.get_value(key, fallback))
		var i: int = 0
		for k: int in options.size():
			if str(options[k][0]) == cur:
				i = k
		Save.set_value(key, str(options[(i + 1) % options.size()][0]))
		refresh.call()
		Sfx.play("tap")
		Sfx.haptic("tick"))
	return b
