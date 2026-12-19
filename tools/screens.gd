extends Node
## Screenshot set for docs. Args after --: out_dir. Drives main.gd through its own methods.

var main: Node
var out: String


func _ready() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var save: Node = get_node("/root/Save")
	save.set("data", {"version": 1, "stars": {}, "sound": false, "haptics": true})
	save.call("flush")
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _frames(20)
	await _shot("01-first-run")
	main.call("start_game", 0)
	await _frames(10)
	_launch(0)
	await _frames(12)
	await _shot("02-level1")
	var stars: Dictionary = {}
	for i: int in 9:
		stars[str(i)] = 2 + i % 2
	save.set("data", {"version": 1, "stars": stars, "sound": false, "haptics": true, "tips": ["launch", "pins", "tray", "wipe"]})
	save.call("flush")
	main.call("start_game", 5)
	await _frames(10)
	_launch(0)
	await _frames(14)
	await _shot("03-mid-level")
	main.call("start_game", 10)
	await _frames(10)
	for k: int in 4:
		_launch(k)
		await _frames(9)
	await _frames(3)
	await _shot("04-busiest")
	main.call("start_game", 2)
	await _frames(6)
	main.call("_on_finished", true, 2, "Tray peaked at 2 of 5.")
	await _frames(50)
	await _shot("05-results")
	main.call("show_title")
	await _frames(15)
	await _shot("06-home")
	for item: Array in [["show_gallery", "07-gallery"], ["show_looks", "08-looks"], ["show_stats", "09-stats"], ["show_settings", "10-settings"]]:
		if main.has_method(item[0]):
			main.call(item[0])
			await _frames(12)
			await _shot(item[1])
	if main.has_method("start_daily"):
		main.call("start_daily", "")
		await _frames(10)
		_launch(0)
		await _frames(12)
		await _shot("11-daily")
	get_tree().quit()


func _launch(i: int) -> void:
	var view: Node = main.get("_game")
	if view != null and view.has_method("_try_lane") and i < (view.get("lane_buttons") as Array).size():
		view.call("_try_lane", i)


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("shot ", name)
