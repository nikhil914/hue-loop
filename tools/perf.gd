extends Node
## Draw calls and primitives for three play states: small board, biggest board, busiest moment.
## Frame times under a software renderer mean nothing; the counts do.

var main: Node


func _ready() -> void:
	var save: Node = get_node("/root/Save")
	save.set("data", {"version": 1, "stars": {"0": 3}, "sound": false, "haptics": false, "tips": ["launch", "pins", "tray", "wipe"]})
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _frames(10)
	print("state, draw calls, primitives, objects, board draw calls, board primitives")
	main.call("start_game", 0)
	await _frames(20)
	_report("small board (8x7)")
	main.call("start_game", 10)
	await _frames(20)
	_report("biggest board (12x12)")
	for k: int in 4:
		_launch(k)
		await _frames(9)
	var view: Node = main.get("_game")
	var stage: Node = view.get("board")
	for k: int in 6:
		stage.call("add_wipe", Vector2i(k + 3, 4), 5)
	stage.call("win_burst", "")
	await _frames(4)
	_report("busiest (4 rollers, 6 wipes, win burst)")
	get_tree().quit()


func _launch(i: int) -> void:
	var view: Node = main.get("_game")
	view.call("_try_lane", i)


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


func _report(name: String) -> void:
	var calls: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var prims: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var objs: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	var board_calls: int = 0
	var board_prims: int = 0
	var view: Node = main.get("_game")
	var stage: Node = view.get("board") if view != null else null
	if stage != null and stage.get("_view") is SubViewport:
		var rid: RID = (stage.get("_view") as SubViewport).get_viewport_rid()
		for kind: int in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
			board_calls += RenderingServer.viewport_get_render_info(rid, kind, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
			board_prims += RenderingServer.viewport_get_render_info(rid, kind, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
	print("%s, %d, %d, %d, %d, %d" % [name, calls, prims, objs, board_calls, board_prims])
