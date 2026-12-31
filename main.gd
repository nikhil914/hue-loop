extends Shell

var levels: HueLevelSet = load("res://data/levels.tres")
var _open: Dictionary = {}


func app_title() -> String:
	return "Hue Loop"


func tagline() -> String:
	return "Send paint rollers round the canvas and wipe the picture clean."


func accent() -> Color:
	return Color("#4f8ff0")


func level_count() -> int:
	return levels.levels.size()


func level_name(level: int) -> String:
	return "%d · %s" % [level + 1, levels.levels[level].title]


func level_title(level: int) -> String:
	return levels.levels[level].title


func level_tag(level: int) -> String:
	return HuePacks.tag(levels.levels[level])


func packs() -> Array:
	var out: Array = []
	for p: int in HuePacks.count(level_count()):
		var s: Vector2i = HuePacks.span(p, level_count())
		out.append([HuePacks.name_of(p), s.x, s.y])
	return out


func play_tint() -> Array[Color]:
	var st: Dictionary = HueLooks.style(HueLooks.equipped(Save.data.get("looks", {}), HueJournal.progress(Save.data)))
	return [st["back_top"], st["back_bottom"]]


func _run() -> int:
	return int(HueRun.read(Save.data.get("run"))["current"])


func open_app() -> void:
	HueJournal.ensure(Save.data)
	_open = HueJournal.open_day(Save.data, HueDaily.today_key())
	Save.flush()


## A first launch goes straight to the first picture; the title comes after the first win.
func first_screen() -> void:
	if Save.total_stars() == 0:
		start_game(0)
	else:
		show_title()


func make_game(level: int) -> Control:
	var lvl: HueLevel = levels.levels[level]
	var view: HueView = HueView.new()
	view.setup(lvl, levels, level)
	view.extra_hints = HueRun.extra_hints(_run())
	if HueJournal.wants_hint_offer(Save.data, level):
		view.stuck_hint = true
		HueJournal.mark_hint_offer(Save.data, level)
		Save.flush()
	return view


func make_daily(key: String) -> Control:
	var k: String = key if key != "" else HueDaily.today_key()
	_daily = k
	var view: HueView = HueView.new()
	view.setup(HueDaily.make(levels, k), levels, -1)
	view.extra_hints = HueRun.extra_hints(_run())
	return view


func daily_title(key: String) -> String:
	var k: String = key if key != "" else HueDaily.today_key()
	if (Save.data.get("daily_results", {}) as Dictionary).has(k):
		return "Practice · %s" % k
	return "Daily · %s" % ("today" if k == HueDaily.today_key() else k)


func level_preview(level: int, reveal: int) -> Control:
	var pic: HuePicture = HuePicture.new()
	pic.level = levels.levels[level]
	pic.level_set = levels
	pic.reveal = reveal
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic


func gallery_picture(level: int, reveal: int) -> Control:
	var pic: HuePicture = level_preview(level, reveal)
	pic.framed = true
	return pic


func title_mark() -> Control:
	var mark: HueWordmark = HueWordmark.new()
	mark.still = reduce_motion()
	return mark


func title_hero() -> Control:
	if reduce_motion() or HueView.graphics_mode() in ["simple", "saver"]:
		return super.title_hero()
	var hero: HueHero = HueHero.new()
	hero.custom_minimum_size = Vector2(0, 400)
	return hero


func help_content() -> Control:
	return HueHelp.build(levels.colors, levels.pin_color)


func star_tip(stars: int) -> String:
	match stars:
		2:
			return "For 3 stars, never let the tray hold more than one roller."
		1:
			return "For 2 stars, never let the tray fill."
	return ""


func win_title() -> String:
	return "Clean canvas!"


func lose_title() -> String:
	return "Tray overflowed"


func lose_headline(report: Dictionary) -> String:
	return "So close!" if int(report.get("percent", 0)) >= 80 else lose_title()


func lose_tip() -> String:
	return "Tip: send rollers whose colour is showing at the edge, and keep a slot free."


func extra_screens() -> Array:
	return [["looks", "brush", "Looks", show_looks], ["stats", "trophy", "Awards", show_stats]]


# Home ------------------------------------------------------------------

func home_pills(row: HBoxContainer) -> void:
	var streak: Dictionary = HueStreak.read(Save.data.get("streak"))
	for item: Array in [
		["star", str(Save.total_stars()), Ui.GOLD, "%d of %d stars" % [Save.total_stars(), level_count() * 3]],
		["flame", str(_run()), Ui.HOT, "Winning run: %d" % _run()],
		["calendar", str(int(streak["current"])), Color("#7fd4ff"), HueStreak.text(streak)],
	]:
		var p: PanelContainer = Ui.pill(item[0], item[1], item[2], Color(Ui.INK, 0.45), 92)
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		p.accessibility_name = item[3]
		row.add_child(p)


func home_cards(box: VBoxContainer) -> void:
	if Save.total_stars() == 0:
		return
	var today: String = HueDaily.today_key()
	var note: String = ""
	if bool(_open.get("welcome_back", false)):
		note = "Welcome back! Today's picture and three new goals are ready."
	if str(_open.get("streak_event", "")).begins_with("freeze"):
		note += ("\n" if note != "" else "") + "Your streak was kept with a freeze."
	_open = {}
	if note != "":
		box.add_child(Ui.label(note, Ui.FONT_SMALL, Ui.GOOD))
	if _run() > 0:
		box.add_child(Ui.label("%d won in a row · %s" % [_run(), HueRun.text(_run())], Ui.FONT_SMALL, Ui.GOLD))
	box.add_child(_daily_card(today))
	box.add_child(_goals_card(today))
	var nxt: Dictionary = HueLooks.next_unlock(HueJournal.progress(Save.data))
	if not nxt.is_empty():
		box.add_child(_next_look_card(nxt))


## Card with an icon, a title and a short note on the right. Returns [card, body].
func _card(icon: String, title: String, note: String, tint: Color = Ui.GOLD) -> Array:
	var panel: PanelContainer = Ui.panel(Ui.PANEL)
	var v: VBoxContainer = Ui.vbox(Ui.GAP_M)
	var head: HBoxContainer = Ui.hbox(14)
	head.add_child(Ui.glyph(icon, 60, tint))
	var l: Label = Ui.strong(title, Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l)
	if note != "":
		var n: Label = Ui.strong(note, Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
		n.autowrap_mode = TextServer.AUTOWRAP_OFF
		head.add_child(n)
	v.add_child(head)
	panel.add_child(v)
	return [panel, v]


func _daily_card(today: String) -> Control:
	var streak: Dictionary = Save.data["streak"]
	var cur: int = int(streak["current"])
	var c: Array = _card("calendar", "Today's picture", "%d-day streak" % cur if cur > 0 else "", Color("#7fd4ff"))
	var v: VBoxContainer = c[1]
	var results: Dictionary = Save.data["daily_results"]
	v.add_child(WeekRow.from_results(results, today))
	var row: HBoxContainer = Ui.hbox(Ui.GAP_M)
	if results.has(today):
		var r: Dictionary = results[today]
		var done: HBoxContainer = Ui.hbox(Ui.GAP_M)
		done.alignment = BoxContainer.ALIGNMENT_CENTER
		if bool(r["won"]):
			done.add_child(Ui.stars(int(r["stars"]), 48.0))
		var l: Label = Ui.label("Done today with %d rollers" % int(r["rollers"]), Ui.FONT_SMALL, Ui.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		done.add_child(l)
		v.add_child(done)
		var practice: Button = Ui.quiet(Ui.button("Practice", func() -> void: start_daily(today)))
		practice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(practice)
		row.add_child(_copy_button(HueDaily.share_text(today, r)))
	else:
		var play: Button = Ui.candy(Ui.button("Play today's", func() -> void: start_daily(today)), Color("#2f8fff"))
		play.accessibility_name = "Play today's picture"
		play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(play)
	row.add_child(Ui.quiet(Ui.button("Past days", _show_archive)))
	v.add_child(row)
	return c[0]


func _show_archive() -> void:
	var box: VBoxContainer = Ui.vbox(Ui.GAP_M)
	box.add_child(Ui.title("Past days"))
	box.add_child(Ui.label("Play the last week's pictures for practice. Your results stay as they were.", Ui.FONT_TINY, Ui.MUTED))
	var results: Dictionary = Save.data["daily_results"]
	var first: Button = null
	for key: String in HueDaily.archive(HueDaily.today_key()):
		var k: String = key
		var b: Button = Ui.quiet(Ui.button(key, func() -> void: start_daily(k)))
		b.custom_minimum_size.y = 120
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.accessibility_name = key
		if results.has(key):
			var r: Dictionary = results[key]
			b.accessibility_name = "%s, %s" % [key, "%d stars" % int(r["stars"]) if bool(r["won"]) else "finished"]
			var row: StarRow = Ui.stars(int(r["stars"]), 44.0)
			row.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
			row.position = Vector2(-190, -30)
			row.size = Vector2(160, 48)
			b.add_child(row)
		box.add_child(b)
		if first == null:
			first = b
	box.add_child(Ui.button("Close", _close_overlay))
	_show_sheet(box)
	if first != null:
		first.grab_focus.call_deferred()


func _goals_card(today: String) -> Control:
	var goals: Dictionary = HueGoals.for_day(Save.data.get("goals"), today)
	Save.data["goals"] = goals
	var ids: Array = goals["ids"]
	var finished: int = 0
	for id: String in ids:
		finished += 1 if HueGoals.done(goals, id) else 0
	var c: Array = _card("goal", "Today's goals", "%d / %d" % [finished, ids.size()], Ui.GOOD)
	var v: VBoxContainer = c[1]
	for i: int in ids.size():
		var id: String = ids[i]
		var done: bool = HueGoals.done(goals, id)
		var row: HBoxContainer = Ui.hbox(Ui.GAP_M)
		var side: VBoxContainer = Ui.vbox(6)
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		side.alignment = BoxContainer.ALIGNMENT_CENTER
		side.add_child(Ui.label(HueGoals.text(id), Ui.FONT_SMALL, Ui.GOOD if done else Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
		side.add_child(Meter.make(HueGoals.progress(goals, id), HueGoals.target(id), Ui.GO, 38, "%d / %d" % [HueGoals.progress(goals, id), HueGoals.target(id)]))
		side.accessibility_name = "%s, %s" % [HueGoals.text(id), "done" if done else "%d of %d" % [HueGoals.progress(goals, id), HueGoals.target(id)]]
		row.add_child(side)
		if done:
			row.add_child(Ui.glyph("check", 80, Ui.GOOD))
		elif not bool(goals["swapped"]):
			var slot: int = i
			row.add_child(Ui.icon_button("swap", "Swap goal: %s" % HueGoals.text(id), func() -> void:
				var g: Dictionary = Save.data["goals"]
				if HueGoals.swap(g, slot):
					Save.flush()
				show_title()))
		v.add_child(row)
	var points: int = int((Save.data["stats"] as Dictionary).get("goal_sets", 0))
	v.add_child(Ui.label("Finish all three for a look point. Points so far: %d" % points, Ui.FONT_TINY, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	return c[0]


func _next_look_card(nxt: Dictionary) -> Control:
	var id: String = nxt["id"]
	var c: Array = _card("gift", "Next look: %s" % HueLooks.name_of(id), "", Color("#ff9bd2"))
	var v: VBoxContainer = c[1]
	v.add_child(Ui.label(HueLooks.need_text(id), Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	v.add_child(Meter.make(int(nxt["have"]), int(nxt["need"]), Ui.GOLD, 44, "%d / %d" % [int(nxt["have"]), int(nxt["need"])]))
	return c[0]


# Results ---------------------------------------------------------------

func record_finish(won: bool, stars: int, _text: String) -> Dictionary:
	var view: HueView = _game as HueView
	if view == null:
		return {}
	var today: String = HueDaily.today_key()
	var info: Dictionary = {
		"level": _level if _daily == "" else -1,
		"daily": _daily,
		"practice": _daily != "" and (Save.data["daily_results"] as Dictionary).has(_daily),
		"won": won,
		"stars": stars,
		"launches": view.launches,
		"wiped": view.wiped_by_colour,
		"pins": view.pins_freed,
		"best_lap": view.best_lap,
		"most_in_tray": view.game.most_in_tray,
		"tray_size": view.game.tray_size,
		"hints_used": view.hints_used,
		"board_w": view.game.board.w,
		"level_count": level_count(),
	}
	var report: Dictionary = HueJournal.record(Save.data, info, today)
	report["launches"] = view.launches
	report["best_lap"] = view.best_lap
	report["percent"] = view.percent_cleaned()
	Save.flush()
	return report


func result_extras(box: VBoxContainer, won: bool, report: Dictionary) -> void:
	if report.is_empty():
		return
	if won:
		box.add_child(_result_picture())
		var best: bool = bool(report.get("new_best", false))
		var tiles: HBoxContainer = Ui.hbox(Ui.GAP_M)
		tiles.add_child(_number_tile("brush", str(int(report["launches"])), "New best!" if best else "Rollers", Ui.GOOD if best else Color("#7fd4ff")))
		tiles.add_child(_number_tile("restart", str(int(report["best_lap"])), "Best lap", Color("#ff9bd2")))
		tiles.add_child(_number_tile("flame", str(int(report["run"])), "Wins in a row", Ui.HOT))
		box.add_child(tiles)
	else:
		var left: HuePicture = _result_picture()
		left.cells = (_game as HueView).game.board.cells
		box.add_child(left)
		var pct: int = int(report.get("percent", 0))
		box.add_child(Meter.make(pct, 100, Ui.HOT, 64, "%d%% cleaned" % pct))
	var before: int = int(report.get("run_before", 0))
	var now: int = int(report.get("run", 0))
	if won and HueRun.extra_hints(now) > HueRun.extra_hints(before):
		_result_line(box, "flame", "%d in a row! %s" % [now, HueRun.text(now)], Ui.HOT)
	elif not won and now < before and now > 0:
		_result_line(box, "flame", "Your winning run steps back to %d" % now, Ui.HOT)
	if bool(report.get("practice", false)):
		_result_line(box, "calendar", "Practice round: today's result stays as it was", Ui.MUTED)
	var event: String = str(report.get("streak_event", ""))
	if event != "":
		var cur: int = int((report["streak"] as Dictionary).get("current", 0))
		_result_line(box, "calendar", "%d-day streak%s" % [cur, ", kept with a freeze" if event.begins_with("freeze") else ""], Color("#7fd4ff"))
	if bool(report.get("first_win", false)):
		_result_line(box, "gift", "Daily picture and goals unlocked", Ui.GOOD)
	for id: String in report.get("unlocked", PackedStringArray()):
		_result_line(box, "gift", "New look: %s" % HueLooks.name_of(id), Ui.GOLD)
	if bool(report.get("goal_point", false)):
		_result_line(box, "goal", "All three goals done: one look point", Ui.GOLD)
	else:
		for g: String in report.get("goals_done", PackedStringArray()):
			_result_line(box, "goal", "Goal done: %s" % g, Ui.GOOD)
	for a: Array in report.get("achievements", []):
		_result_line(box, "trophy", "Award: %s" % HueAchievements.title(a[0], int(a[1])), Ui.GOLD)
	if bool(report.get("gallery_complete", false)):
		_result_line(box, "gallery", "Every picture is clean. The gallery is complete", Ui.GOOD)
	var nxt: Dictionary = report.get("next", {})
	if won and not nxt.is_empty():
		var id: String = nxt["id"]
		var was: Dictionary = report.get("next_before", {})
		var have: int = int(nxt["have"])
		var bar: Meter = Meter.make(have, int(nxt["need"]), Ui.GOLD, 60, "Next look, %s: %d / %d" % [HueLooks.name_of(id), have, int(nxt["need"])])
		bar.accessibility_name = "%s. %s" % [bar.text, HueLooks.need_text(id)]
		box.add_child(bar)
		if str(was.get("id", "")) == id and int(was["have"]) < have and not reduce_motion():
			bar.value = int(was["have"])
			bar.glide = true
			bar.create_tween().tween_callback(func() -> void: bar.value = have).set_delay(1.1)


func _result_picture() -> HuePicture:
	var pic: HuePicture = HuePicture.new()
	pic.level = (_game as HueView).level
	pic.level_set = levels
	pic.reveal = 2
	pic.framed = true
	pic.custom_minimum_size = Vector2(0, 380)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic


func _number_tile(icon: String, number: String, caption: String, tint: Color) -> Control:
	var p: PanelContainer = Ui.panel(Ui.PANEL)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v: VBoxContainer = Ui.vbox(0)
	var row: HBoxContainer = Ui.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(Ui.glyph(icon, 52, tint))
	var n: Label = Ui.strong(number, Ui.FONT_TITLE)
	n.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(n)
	v.add_child(row)
	v.add_child(Ui.label(caption, Ui.FONT_TINY, Ui.MUTED))
	p.add_child(v)
	p.accessibility_name = "%s: %s" % [caption, number]
	return p


func _result_line(box: VBoxContainer, icon: String, text: String, tint: Color) -> void:
	var p: PanelContainer = Ui.pill(icon, text, tint, Color(Ui.PANEL, 0.9), 72)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.accessibility_name = text
	box.add_child(p)
	Ui.pop_in(p, 0.9 + 0.12 * box.get_child_count() * 0.5, reduce_motion())


# Looks -----------------------------------------------------------------

func show_looks() -> void:
	_set_screen("looks")
	var list: VBoxContainer = Ui.vbox(Ui.GAP)
	var prog: Dictionary = HueJournal.progress(Save.data)
	var on: Dictionary = HueLooks.equipped(Save.data.get("looks", {}), prog)
	var owned: int = 0
	list.add_child(Ui.label("Every look is earned by playing. The rules stay the same in all of them.", Ui.FONT_TINY, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	for slot: String in HueLooks.SLOTS:
		list.add_child(Ui.strong(HueLooks.SLOT_NAMES[slot], Ui.FONT, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
		var grid: GridContainer = GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", Ui.GAP_M)
		grid.add_theme_constant_override("v_separation", Ui.GAP_M)
		for id: String in HueLooks.ids_in(slot):
			var have: bool = HueLooks.unlocked(id, prog)
			owned += 1 if have else 0
			grid.add_child(_look_card(id, slot, on[slot] == id, have, prog))
		list.add_child(grid)
	_show_page(_tab_header("Looks", "brush", "%d / %d" % [owned, HueLooks.ITEMS.size()]), list)


func _look_card(id: String, slot: String, equipped: bool, owned: bool, prog: Dictionary) -> Button:
	var b: Button = Ui.quiet(Button.new())
	b.custom_minimum_size = Vector2(0, 270)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.disabled = not owned
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var face: CandyBox = b.get_theme_stylebox(state) as CandyBox
		face.shine = 0.0
		if equipped:
			face.edge = Ui.GOLD
	var v: VBoxContainer = Ui.vbox(10)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 24
	v.offset_right = -24
	v.offset_top = 22
	v.offset_bottom = -30
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var sw: LookSwatch = LookSwatch.new()
	sw.slot = slot
	sw.color = _swatch(id)
	sw.locked = not owned
	sw.custom_minimum_size = Vector2(0, 92)
	v.add_child(sw)
	v.add_child(Ui.strong(HueLooks.name_of(id), Ui.FONT_BODY, Ui.TEXT if owned else Ui.MUTED))
	if owned:
		v.add_child(Ui.strong("In use" if equipped else "Tap to use", Ui.FONT_TINY, Ui.GOLD if equipped else Ui.MUTED))
		b.accessibility_name = "%s, %s" % [HueLooks.name_of(id), "in use" if equipped else "tap to use"]
	else:
		var p: Vector2i = HueLooks.progress_of(id, prog)
		var need: Label = Ui.label(HueLooks.need_text(id), Ui.FONT_TINY, Ui.MUTED)
		need.add_theme_constant_override("line_spacing", -4)
		v.add_child(need)
		v.add_child(Meter.make(p.x, p.y, Ui.GOLD, 36, "%d / %d" % [p.x, p.y]))
		b.custom_minimum_size.y = 330
		b.accessibility_name = "%s, locked. %s, %d of %d" % [HueLooks.name_of(id), HueLooks.need_text(id), p.x, p.y]
	_ignore_mouse(v)
	b.add_child(v)
	b.pressed.connect(func() -> void:
		var saved: Dictionary = Save.data.get("looks", {})
		saved[slot] = id
		Save.data["looks"] = saved
		Save.flush()
		Sfx.play("coin")
		Sfx.haptic("select")
		show_looks())
	return b


## Children of a card button must not take its touches.
func _ignore_mouse(n: Control) -> void:
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: Node in n.get_children():
		if c is Control:
			_ignore_mouse(c as Control)


func _swatch(id: String) -> Color:
	var st: Dictionary = HueLooks.STYLE[id]
	if st.has("belt"):
		return (st["belt_edge"] as Color).lightened(0.2)
	if st.has("back_top"):
		return st["back_top"]
	match id:
		"sleeve_wool":
			return Color("#ece3d2")
		"sleeve_sponge":
			return Color("#f2d35b")
		"sleeve_brush":
			return Color("#a0703f")
		"finish_gloss":
			return Color("#8fc4ff")
		"finish_chalk":
			return Color("#d8dbe2")
	return Color("#8a90a0")


# Stats -----------------------------------------------------------------

func show_stats() -> void:
	_set_screen("stats")
	var list: VBoxContainer = Ui.vbox(Ui.GAP)
	var st: Dictionary = HueJournal.stats(Save.data)
	var streak: Dictionary = Save.data["streak"]
	var fav: int = HueJournal.favourite_colour(Save.data)
	var medals: int = 0
	var all_medals: int = 0
	var awards: VBoxContainer = Ui.vbox(Ui.GAP_M)
	for id: String in HueAchievements.LIST:
		medals += HueAchievements.tier(id, st)
		all_medals += HueAchievements.tiers_of(id)
		awards.add_child(_award_card(id, st))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", Ui.GAP_M)
	grid.add_theme_constant_override("v_separation", Ui.GAP_M)
	for r: Array in [
		["brush", str(int(st.get("cleared", 0))), "Pictures cleaned", Color("#7fd4ff")],
		["goal", str(int(st.get("wiped", 0))), "Tiles wiped", Ui.GOOD],
		["restart", str(int(st.get("best_lap", 0))), "Best lap", Color("#ff9bd2")],
		["flame", str(int(HueRun.read(Save.data.get("run"))["best"])), "Best run", Ui.HOT],
		["calendar", str(int(streak["best"])), "Best streak", Color("#7fd4ff")],
		["star", str(int(st.get("dailies", 0))), "Daily pictures", Ui.GOLD],
	]:
		grid.add_child(_number_tile(r[0], r[1], r[2], r[3]))
	list.add_child(grid)
	var days: int = int(st.get("days", 0))
	list.add_child(Ui.label("%d day%s played · %d pins freed%s" % [days, "" if days == 1 else "s", int(st.get("pins", 0)), " · favourite colour %s" % HueArt.colour_name(fav) if fav >= 0 else ""], Ui.FONT_TINY, Ui.MUTED))
	list.add_child(awards)
	list.add_child(Ui.label("Kept on this phone only.", Ui.FONT_TINY, Ui.MUTED))
	_show_page(_tab_header("Awards", "trophy", "%d / %d" % [medals, all_medals]), list)


func _award_card(id: String, st: Dictionary) -> Control:
	var t: int = HueAchievements.tier(id, st)
	var all: int = HueAchievements.tiers_of(id)
	var panel: PanelContainer = Ui.panel(Ui.PANEL)
	var row: HBoxContainer = Ui.hbox(Ui.GAP)
	var medal: Medal = Medal.new()
	medal.tier = t
	medal.tiers = all
	medal.custom_minimum_size = Vector2(130, 150)
	row.add_child(medal)
	var v: VBoxContainer = Ui.vbox(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var name: String = HueAchievements.title(id, t) if t > 0 else String(HueAchievements.LIST[id][0])
	v.add_child(Ui.strong(name, Ui.FONT_BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var line: String = HueAchievements.goal_text(id, st)
	v.add_child(Ui.label(line, Ui.FONT_TINY, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var need: int = HueAchievements.target(id, st)
	var have: int = mini(HueAchievements.value(id, st), need)
	v.add_child(Meter.make(have, need, Ui.GOLD if t >= all else Ui.GO, 38, "Done" if t >= all else "%d / %d" % [have, need]))
	row.add_child(v)
	panel.add_child(row)
	panel.accessibility_name = "%s. %s. %s" % [name, line, "Done" if t >= all else "%d of %d" % [have, need]]
	return panel
