extends Node
## Visual check set. Args after --: out_dir [name filter]. Each case sets the save, plays to a
## moment and saves one picture. Run with --fixed-fps so the same frame is caught every time.

const STARS: int = 12
## name, level (-1 title), save overrides, moment, moment argument, window height.
const CASES: Array = [
	["sparse", 0, {}, "ride", 26, 1920],
	["dense", 10, {}, "ride", 26, 1920],
	["aim-symbols", 5, {"symbols": true}, "ride", 30, 1920],
	["dense-symbols", 10, {"symbols": true}, "ride", 30, 1920],
	["look-dusk-navy-gloss", 5, {"looks": {"belt": "belt_navy", "finish": "finish_gloss", "backdrop": "back_dusk", "sleeve": "sleeve_sponge"}}, "ride", 26, 1920],
	["look-mint-plum-chalk", 5, {"looks": {"belt": "belt_plum", "finish": "finish_chalk", "backdrop": "back_mint", "sleeve": "sleeve_brush"}, "symbols": true}, "ride", 26, 1920],
	["wipe", 5, {}, "wipe", 5, 1920],
	["wipe-fast", 5, {"fast": true}, "wipe", 3, 1920],
	["wipe-reduce-motion", 5, {"reduce_motion": true}, "wipe", 3, 1920],
	["wipe-shake-off", 5, {"shake": "off"}, "wipe", 5, 1920],
	["tray-tight", 5, {}, "tray", 1, 1920],
	["launch", 5, {}, "launch", 5, 1920],
	["win", 5, {}, "win", 62, 1920],
	["offer", 5, {}, "offer", 0, 1920],
	["balanced", 10, {"graphics": "balanced"}, "ride", 26, 1920],
	["saver", 10, {"graphics": "saver"}, "ride", 26, 1920],
	["simple", 10, {"graphics": "simple"}, "ride", 26, 1920],
	["simple-tray", 5, {"graphics": "simple", "symbols": true}, "tray", 1, 1920],
	["tall", 10, {}, "tray", 2, 2400],
	["hero", -1, {}, "wait", 60, 1920],
	["hero-tall", -1, {}, "wait", 150, 2400],
]

var main: Node


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0]
	var filter: PackedStringArray = args[1].split(",") if args.size() > 1 else PackedStringArray()
	DirAccess.make_dir_recursive_absolute(out)
	for c: Array in CASES:
		if not filter.is_empty() and not filter.has(String(c[0])):
			continue
		await _case(c, out)
	get_tree().quit()


func _case(c: Array, out: String) -> void:
	var save: Node = get_node("/root/Save")
	var stars: Dictionary = {}
	for i: int in STARS:
		stars[str(i)] = 3
	var data: Dictionary = {"version": 1, "stars": stars, "sound": false, "haptics": false, "graphics": "high", "stats": {"goal_sets": 8}, "streak": {"current": 7, "best": 7}, "tips": ["launch", "pins", "tray", "wipe"]}
	data.merge(c[2], true)
	save.set("data", data)
	get_window().size = Vector2i(1080, int(c[5]))
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _frames(4)
	if int(c[5]) > 1920:
		# A tall phone: camera cutout above, 24 dp swipe bar below, at 420 dpi.
		main.call("apply_safe_area", Vector2(1080, 2400), Rect2(0, 100, 1080, 2300), 63.0)
	var level: int = c[1]
	if level >= 0:
		main.call("start_game", level)
		await _frames(4)
		await _moment(String(c[3]), int(c[4]))
	else:
		main.call("show_title")
		await _frames(int(c[4]))
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png(out.path_join(String(c[0]) + ".png"))
	print("shot ", c[0])
	main.queue_free()
	await _frames(2)


func _moment(kind: String, n: int) -> void:
	var view: HueView = main.get("_game")
	match kind:
		"ride":
			for k: int in mini(3, view.lane_buttons.size()):
				view.call("_try_lane", k)
				await _frames(9)
			await _frames(n)
		"launch":
			view.call("_try_lane", 0)
			await _frames(n)
		"offer":
			# Long tip, Simple board offer, a pressed lane and a full belt at once.
			view.toast("Grey pins block the view. They melt when the tiles round them are gone.")
			view.call("_offer_simple")
			while view.game.belt.size() < view.game.belt_size:
				view.game.belt.append(HueGame.Roller.new(4, 5))
				view.game.belt.back().stop = view.game.belt.size() * 4
			view.call("_refresh")
			view.set_process(false)
			await _frames(6)
		"wipe":
			view.call("_try_lane", int(HueHint.best(view.game).get("index", 0)))
			var left: int = view.game.board.tiles_left()
			for i: int in 400:
				if view.game.board.tiles_left() < left - 1:
					break
				await _frames(1)
			await _frames(n)
		"tray":
			# Send lanes round until n slots are left, then let one more roller ride.
			for i: int in 60:
				if view.game.tray_size - view.game.tray.size() <= n or view.game.state != HueGame.State.PLAYING:
					break
				view.call("_try_lane", i % view.lane_buttons.size())
				while not view.game.belt.is_empty() and view.game.state == HueGame.State.PLAYING:
					view.call("_do_step")
			await _frames(40)
			view.call("_try_lane", 1)
			await _frames(20)
		"win":
			view.board.win_burst("Clean canvas!")
			await _frames(n)


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame
