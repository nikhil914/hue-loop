extends Node
## Store screenshots and the raw picture for the feature graphic. Args after --: out_dir.
## Plays real games with the hint picker, so every number on screen comes from play.

var main: Node
var out: String


func _ready() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var stars: Dictionary = {}
	for i: int in 9:
		stars[str(i)] = 3 if i % 3 != 1 else 2
	var save: Node = get_node("/root/Save")
	save.set("data", {"version": 1, "stars": stars, "sound": false, "haptics": false, "graphics": "high", "tips": ["launch", "pins", "tray", "wipe"]})
	save.call("flush")
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _frames(10)
	main.call("start_game", 10)
	await _play(0.55)
	await _shot("play-flower")
	main.call("start_game", 5)
	await _play(0.8)
	await _shot("play-cup")
	main.call("start_game", 8)
	await _play(0.7)
	await _shot("play-cat")
	# Played twice: the first win also lists a pile of one-time achievements.
	for i: int in 2:
		main.call("start_game", 9)
		await _play(-1.0)
		await _frames(90)
	await _shot("results")
	main.call("show_gallery")
	await _frames(15)
	await _shot("gallery")
	main.call("show_title")
	await _frames(20)
	await _shot("home")
	get_tree().quit()


## Launches hinted rollers until the share of tiles left drops to stop_at. Below 0 plays to the end.
func _play(stop_at: float) -> void:
	await _frames(10)
	var view: HueView = main.get("_game")
	var total: int = view.game.board.tiles_left()
	for i: int in 6000:
		if view.game.state != HueGame.State.PLAYING:
			return
		if view.game.belt.size() >= 2 and float(view.game.board.tiles_left()) / total <= stop_at:
			return
		var move: Dictionary = HueHint.best(view.game) if view.game.belt.size() < 3 and i % 12 == 0 else {}
		if not move.is_empty():
			view.call("_try_lane" if move["from"] == "lane" else "_try_tray", int(move["index"]))
		await get_tree().process_frame


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_tree().root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.save_png(out.path_join(shot_name + ".png"))
	print("shot ", shot_name)
