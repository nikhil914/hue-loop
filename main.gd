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
	var lvl: HueLevel = levels.levels[level]
	return "%d · %s" % [level + 1, lvl.title]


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


func title_hero() -> Control:
	if reduce_motion() or HueView.graphics_mode() in ["simple", "saver"]:
		return super.title_hero()
	var hero: HueHero = HueHero.new()
	hero.custom_minimum_size = Vector2(0, 240 if Save.total_stars() > 0 else 300)
	return hero


func help_content() -> Control:
	return HueHelp.build(levels.colors, levels.pin_color)


func star_rules() -> String:
	return HueHelp.star_rules()


func win_title() -> String:
	return "Clean canvas!"


func lose_title() -> String:
	return "Tray overflowed"


func lose_tip() -> String:
	return "Tip: send rollers whose colour is showing at the edge, and keep a slot free."


func extra_screens() -> Array:
	if Save.total_stars() == 0:
		return []
	return [["Looks", show_looks], ["Stats", show_stats]]


# Home ------------------------------------------------------------------

func home_cards(box: VBoxContainer) -> void:
	if Save.total_stars() == 0:
		return
	var today: String = HueDaily.today_key()
	if bool(_open.get("welcome_back", false)):
		box.add_child(Ui.label("Welcome back! Today's picture and three new goals are ready.", Ui.FONT_SMALL, Ui.GOOD))
	if str(_open.get("streak_event", "")).begins_with("freeze"):
		box.add_child(Ui.label("Your streak was kept with a freeze.", Ui.FONT_SMALL, Ui.MUTED))
	_open = {}
	box.add_child(_daily_card(today))
	box.add_child(_goals_card(today))


func _card(title: String) -> Array:
	var panel: PanelContainer = Ui.panel(Ui.PANEL)
	var v: VBoxContainer = Ui.vbox(Ui.GAP_M)
	v.add_child(Ui.label(title, Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	panel.add_child(v)
	return [panel, v]


func _daily_card(today: String) -> Control:
	var c: Array = _card("Today's picture")
	var v: VBoxContainer = c[1]
	var streak: Dictionary = Save.data["streak"]
	v.add_child(Ui.label(HueStreak.text(streak), Ui.FONT_TINY, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var results: Dictionary = Save.data["daily_results"]
	var row: HBoxContainer = Ui.hbox(Ui.GAP_M)
	if results.has(today):
		var r: Dictionary = results[today]
		var line: String = ("★".repeat(int(r["stars"])) + "☆".repeat(3 - int(r["stars"]))) if bool(r["won"]) else "Finished"
		v.add_child(Ui.label("Done today: %s · %d rollers" % [line, int(r["rollers"])], Ui.FONT_SMALL, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
		var practice: Button = Ui.quiet(Ui.button("Practice", func() -> void: start_daily(today)))
		practice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(practice)
		var copy: Button = Ui.quiet(Ui.button("Copy result", func() -> void: pass))
		copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var text: String = HueDaily.share_text(today, r)
		copy.pressed.connect(func() -> void:
			DisplayServer.clipboard_set(text)
			copy.text = "Copied")
		row.add_child(copy)
	else:
		var play: Button = Ui.button("Play today's picture", func() -> void: start_daily(today))
		play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(play)
	var past: Button = Ui.quiet(Ui.button("Past days", _show_archive))
	row.add_child(past)
	v.add_child(row)
	return c[0]


func _show_archive() -> void:
	var box: VBoxContainer = Ui.vbox(Ui.GAP_M)
	box.add_child(Ui.label("Past days", Ui.FONT_BIG, accent()))
	box.add_child(Ui.label("Play the last week's pictures for practice. Your results stay as they were.", Ui.FONT_TINY, Ui.MUTED))
	var results: Dictionary = Save.data["daily_results"]
	var first: Button = null
	for key: String in HueDaily.archive(HueDaily.today_key()):
		var note: String = ""
		if results.has(key):
			var r: Dictionary = results[key]
			note = "  " + (("★".repeat(int(r["stars"])) + "☆".repeat(3 - int(r["stars"]))) if bool(r["won"]) else "finished")
		var k: String = key
		var b: Button = Ui.quiet(Ui.button(key + note, func() -> void: start_daily(k)))
		box.add_child(b)
		if first == null:
			first = b
	box.add_child(Ui.button("Close", _close_overlay))
	_show_sheet(box)
	if first != null:
		first.grab_focus.call_deferred()


func _goals_card(today: String) -> Control:
	var c: Array = _card("Today's goals")
	var v: VBoxContainer = c[1]
	var goals: Dictionary = HueGoals.for_day(Save.data.get("goals"), today)
	Save.data["goals"] = goals
	var ids: Array = goals["ids"]
	for i: int in ids.size():
		var id: String = ids[i]
		var row: HBoxContainer = Ui.hbox(Ui.GAP_M)
		var done: bool = HueGoals.done(goals, id)
		var label: String = HueGoals.text(id)
		if HueGoals.target(id) > 1:
			label += "  %d/%d" % [HueGoals.progress(goals, id), HueGoals.target(id)]
		var l: Label = Ui.label(("Done: " if done else "") + label, Ui.FONT_SMALL, Ui.GOOD if done else Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		if not done and not bool(goals["swapped"]):
			var slot: int = i
			var swap: Button = Ui.quiet(Ui.button("Swap", func() -> void:
				var g: Dictionary = Save.data["goals"]
				if HueGoals.swap(g, slot):
					Save.flush()
				show_title()))
			swap.custom_minimum_size = Vector2(0, Ui.BUTTON_H * 0.8)
			swap.accessibility_name = "Swap goal: %s" % HueGoals.text(id)
			row.add_child(swap)
		v.add_child(row)
	var points: int = int((Save.data["stats"] as Dictionary).get("goal_sets", 0))
	v.add_child(Ui.label("Finish all three for a look point. Points so far: %d" % points, Ui.FONT_TINY, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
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
	Save.flush()
	return report


func result_extras(box: VBoxContainer, won: bool, report: Dictionary) -> void:
	if report.is_empty():
		return
	var lines: VBoxContainer = Ui.vbox(Ui.GAP_S)
	if won and _daily == "":
		var best: int = int(report.get("best", 0))
		if bool(report.get("new_best", false)):
			lines.add_child(Ui.label("New best: %d rollers" % best, Ui.FONT_SMALL, Ui.GOOD))
		else:
			lines.add_child(Ui.label("Rollers used: %d · best %d" % [int(report["launches"]), best], Ui.FONT_SMALL, Ui.TEXT))
	if bool(report.get("practice", false)):
		lines.add_child(Ui.label("Practice round: today's result stays as it was.", Ui.FONT_TINY, Ui.MUTED))
	var event: String = str(report.get("streak_event", ""))
	if event != "":
		var cur: int = int((report["streak"] as Dictionary).get("current", 0))
		var text: String = "Streak: %d day%s" % [cur, "" if cur == 1 else "s"]
		if event.begins_with("freeze"):
			text += ". Your streak was kept with a freeze."
		lines.add_child(Ui.label(text, Ui.FONT_SMALL, Ui.GOLD))
	if bool(report.get("first_win", false)):
		lines.add_child(Ui.label("Daily picture and daily goals unlocked", Ui.FONT_SMALL, Ui.GOOD))
	for g: String in report.get("goals_done", PackedStringArray()):
		lines.add_child(Ui.label("Goal done: %s" % g, Ui.FONT_TINY, Ui.GOOD))
	if bool(report.get("goal_point", false)):
		lines.add_child(Ui.label("All three goals done: one look point", Ui.FONT_TINY, Ui.GOLD))
	for id: String in report.get("unlocked", PackedStringArray()):
		lines.add_child(Ui.label("New look: %s (%s)" % [HueLooks.name_of(id), HueLooks.SLOT_NAMES[HueLooks.ITEMS[id][0]]], Ui.FONT_TINY, Ui.GOLD))
	for a: Array in report.get("achievements", []):
		lines.add_child(Ui.label("Achievement: %s" % HueAchievements.title(a[0], int(a[1])), Ui.FONT_TINY, Ui.GOLD))
	if bool(report.get("gallery_complete", false)):
		lines.add_child(Ui.label("Every picture is clean. The gallery is complete.", Ui.FONT_SMALL, Ui.GOOD))
	var nxt: Dictionary = report.get("next", {})
	if not nxt.is_empty():
		var id: String = nxt["id"]
		var bar_box: Control = Control.new()
		bar_box.custom_minimum_size = Vector2(0, 52)
		var bar: ProgressBar = ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = int(nxt["need"])
		bar.value = int(nxt["have"])
		bar.set_anchors_preset(Control.PRESET_FULL_RECT)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_box.add_child(bar)
		var l: Label = Ui.label("Next look, %s: %d/%d" % [HueLooks.name_of(id), int(nxt["have"]), int(nxt["need"])], Ui.FONT_TINY, Ui.TEXT)
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.add_theme_color_override("font_outline_color", Ui.BG)
		l.add_theme_constant_override("outline_size", 6)
		bar_box.add_child(l)
		bar_box.accessibility_name = "%s. %s" % [l.text, HueLooks.need_text(id)]
		lines.add_child(bar_box)
	if lines.get_child_count() > 0:
		box.add_child(lines)
	else:
		lines.free()


# Looks -----------------------------------------------------------------

func show_looks() -> void:
	_set_screen("looks")
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	box.add_child(_top_bar("Looks", show_title))
	box.add_child(Ui.label("Every look is earned by playing. Colours and rules stay the same in all of them.", Ui.FONT_TINY, Ui.MUTED))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list: VBoxContainer = Ui.vbox(Ui.GAP_M)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var prog: Dictionary = HueJournal.progress(Save.data)
	var on: Dictionary = HueLooks.equipped(Save.data.get("looks", {}), prog)
	var focus: Button = null
	for slot: String in HueLooks.SLOTS:
		list.add_child(Ui.label(HueLooks.SLOT_NAMES[slot], Ui.FONT_SMALL, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
		for id: String in HueLooks.ids_in(slot):
			var b: Button = _look_row(id, slot, on[slot] == id, HueLooks.unlocked(id, prog), prog)
			list.add_child(b)
			if focus == null and not b.disabled:
				focus = b
	scroll.add_child(list)
	box.add_child(scroll)
	_root.add_child(box)
	if focus != null:
		focus.grab_focus.call_deferred()


func _look_row(id: String, slot: String, equipped: bool, owned: bool, prog: Dictionary) -> Button:
	var b: Button = Ui.quiet(Button.new())
	b.custom_minimum_size = Vector2(0, Ui.BUTTON_H)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", Ui.FONT_SMALL)
	var state: String = "In use" if equipped else "Use"
	b.text = "        %s  ·  %s" % [HueLooks.name_of(id), state]
	if not owned:
		var p: Vector2i = HueLooks.progress_of(id, prog)
		b.text = "        %s  ·  %s (%d/%d)" % [HueLooks.name_of(id), HueLooks.need_text(id), p.x, p.y]
		b.disabled = true
		b.add_theme_color_override("font_disabled_color", Ui.MUTED)
	b.accessibility_name = b.text.strip_edges()
	var sw: ColorRect = ColorRect.new()
	sw.color = _swatch(id) if owned else Ui.LINE
	sw.position = Vector2(Ui.GAP, (Ui.BUTTON_H - 56) * 0.5)
	sw.size = Vector2(56, 56)
	sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(sw)
	if equipped:
		var ring: StyleBoxFlat = Ui.box(Ui.PANEL_HI)
		ring.border_color = accent()
		ring.set_border_width_all(5)
		b.add_theme_stylebox_override("normal", ring)
	b.pressed.connect(func() -> void:
		var saved: Dictionary = Save.data.get("looks", {})
		saved[slot] = id
		Save.data["looks"] = saved
		Save.flush()
		Sfx.play("tap")
		show_looks())
	return b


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
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	box.add_child(_top_bar("Stats", show_title))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list: VBoxContainer = Ui.vbox(Ui.GAP_M)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var st: Dictionary = HueJournal.stats(Save.data)
	var streak: Dictionary = Save.data["streak"]
	var fav: int = HueJournal.favourite_colour(Save.data)
	var rows: Array = [
		["Days played", str(int(st.get("days", 0)))],
		["Streak", "%d (best %d)" % [int(streak["current"]), int(streak["best"])]],
		["Pictures cleaned", str(int(st.get("cleared", 0)))],
		["Gallery", "%d of %d" % [int(st["gallery"]), level_count()]],
		["Daily pictures", str(int(st.get("dailies", 0)))],
		["Tiles wiped", str(int(st.get("wiped", 0)))],
		["Pins freed", str(int(st.get("pins", 0)))],
		["Best lap", "%d tiles" % int(st.get("best_lap", 0))],
		["Favourite colour", HueArt.colour_name(fav) if fav >= 0 else "none yet"],
	]
	for r: Array in rows:
		var row: HBoxContainer = Ui.hbox(Ui.GAP_M)
		var a: Label = Ui.label(r[0], Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(a)
		var b: Label = Ui.label(r[1], Ui.FONT_SMALL, Ui.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		b.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(b)
		row.accessibility_name = "%s: %s" % [r[0], r[1]]
		list.add_child(row)
	list.add_child(Ui.label("Achievements", Ui.FONT, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	for id: String in HueAchievements.LIST:
		var t: int = HueAchievements.tier(id, st)
		var all: int = HueAchievements.tiers_of(id)
		var panel: PanelContainer = Ui.panel(Ui.PANEL)
		var v: VBoxContainer = Ui.vbox(Ui.GAP_S)
		var name: String = HueAchievements.title(id, t) if t > 0 else String(HueAchievements.LIST[id][0])
		v.add_child(Ui.label("%s  %s" % [name, "★".repeat(t) + "☆".repeat(all - t)], Ui.FONT_SMALL, Ui.TEXT if t > 0 else Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
		var line: String = HueAchievements.goal_text(id, st)
		if t < all:
			line += "  (%d/%d)" % [mini(HueAchievements.value(id, st), HueAchievements.target(id, st)), HueAchievements.target(id, st)]
		else:
			line = "Done: " + line
		v.add_child(Ui.label(line, Ui.FONT_TINY, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
		panel.add_child(v)
		panel.accessibility_name = "%s. %s" % [name, line]
		list.add_child(panel)
	list.add_child(Ui.label("Kept on this phone only.", Ui.FONT_TINY, Ui.MUTED))
	scroll.add_child(list)
	box.add_child(scroll)
	_root.add_child(box)
