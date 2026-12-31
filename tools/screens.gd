extends Node
## Screenshot set for docs. Args after --: out_dir [tall] [name,name...]. Drives main.gd through
## its own methods. Needs --fixed-fps 60: frames between shots are played but not drawn.

var main: Node
var out: String
var only: PackedStringArray = PackedStringArray()
var tall: bool = false


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out = args[0]
	for a: String in args.slice(1):
		if a == "tall":
			tall = true
		else:
			only = a.split(",")
	DirAccess.make_dir_recursive_absolute(out)
	if tall:
		get_window().size = Vector2i(1080, 2400)
	_save({}, {})
	RenderingServer.render_loop_enabled = false
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _frames(20)
	if tall:
		# Camera cutout above, 24 dp swipe bar below, at 420 dpi.
		main.call("apply_safe_area", Vector2(1080, 2400), Rect2(0, 100, 1080, 2300), 63.0)
	await _shot("01-first-run")
	main.call("start_game", 0)
	await _frames(30)
	_launch(0)
	await _frames(20)
	await _shot("02-level1")
	var stars: Dictionary = {}
	for i: int in 9:
		stars[str(i)] = 2 + i % 2
	var today: int = HueDaily.day_number(HueDaily.today_key())
	var daily: Dictionary = {}
	for d: int in [1, 2, 4, 5]:
		daily[HueDaily.key_from_day(today - d)] = {"won": true, "stars": 3, "rollers": 14, "tray": 1, "tray_size": 5}
	_save(stars, {
		"daily_results": daily, "run": {"current": 4, "best": 6},
		"streak": {"current": 5, "best": 8, "total": 12, "freezes": 1, "last": today - 1},
		"stats": {"cleared": 14, "wiped": 870, "pins": 21, "best_lap": 9, "dailies": 6, "three_star": 7, "goal_sets": 3, "days": 12, "nohint_wins": 11, "colours": {"4": 300}},
	})
	main.call("open_app")
	for item: Array in [["show_title", "03-home"], ["show_levels", "04-levels"], ["show_gallery", "05-gallery"], ["show_looks", "06-looks"], ["show_stats", "07-awards"], ["show_settings", "08-settings"]]:
		main.call(item[0])
		await _frames(40)
		await _shot(item[1])
		var scroll: TouchScroll = main.get("_scroll")
		if item[1] in ["03-home", "04-levels", "06-looks", "08-settings"]:
			scroll.scroll_vertical = 100000
			await _frames(5)
			await _shot(item[1] + "-end")
	main.call("start_game", 10)
	await _frames(30)
	for k: int in 4:
		_launch(k)
		await _frames(9)
	await _frames(20)
	await _shot("09-busiest")
	main.call("start_game", 5)
	await _frames(30)
	var view: HueView = main.get("_game")
	view.praise.cheer("Superb!", view.board.size * Vector2(0.5, 0.42), view.colors[4])
	await _frames(20)
	await _shot("10-praise")
	main.call("start_game", 2)
	await _frames(20)
	view = main.get("_game")
	view.launches = 9
	view.best_lap = 7
	view.board.win_burst("Clean canvas!")
	await _frames(62)
	await _shot("11-clean")
	main.call("_on_finished", true, 2, "Tray peaked at 2 of 5.")
	await _frames(45)
	await _shot("12-win-early")
	await _frames(120)
	await _shot("13-win")
	main.call("start_game", 6)
	await _frames(20)
	view = main.get("_game")
	for i: int in view.game.board.cells.size():
		if i % 9 != 0:
			view.game.board.cells[i] = HueBoard.EMPTY
	main.call("_on_finished", false, 0, "A red roller, 4 paint had no free slot.")
	await _frames(90)
	await _shot("14-loss")
	main.get_node("/root/Save").get("data")["looks"] = {"backdrop": "back_dusk", "belt": "belt_ember", "finish": "finish_gloss"}
	main.call("start_game", 9)
	await _frames(40)
	await _shot("15-look")
	main.call("start_daily", "")
	await _frames(20)
	main.call("show_help")
	await _frames(20)
	await _shot("16-help")
	get_tree().quit()


func _save(stars: Dictionary, extra: Dictionary) -> void:
	var save: Node = get_node("/root/Save")
	var d: Dictionary = {"version": 1, "stars": stars, "sound": false, "haptics": true, "graphics": "high", "tips": ["pins", "tray", "wipe"]}
	d.merge(extra)
	save.set("data", d)


func _launch(i: int) -> void:
	var view: HueView = main.get("_game")
	if view != null and i < view.lane_buttons.size():
		view.call("_try_lane", i)


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	if not only.is_empty() and not only.has(name):
		return
	RenderingServer.render_loop_enabled = true
	for i: int in 4:
		await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	RenderingServer.render_loop_enabled = false
	print("shot ", name)
