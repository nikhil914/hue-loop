extends GutTest

var levels: HueLevelSet = load("res://data/levels.tres")


func _stage(cls: Script, index: int, quality: String = "high") -> HueStage:
	var s: HueStage = cls.new()
	s.game = HueGame.new(levels.levels[index], levels.letters)
	s.colors = levels.colors
	s.pin_color = levels.pin_color
	s.symbols_on_tiles = true
	if s is HueStage3D:
		(s as HueStage3D).quality = quality
	s.size = Vector2(1000, 1100)
	add_child_autofree(s)
	return s


func test_mesh_kit_shapes() -> void:
	var box: ArrayMesh = MeshKit.rounded_box(Vector3(0.9, 0.22, 0.9), 0.1, 2, true)
	assert_between(MeshKit.triangle_count(box), 40, 300, "tile stays cheap")
	var arrays: Array = box.surface_get_arrays(0)
	assert_eq((arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array).size(), (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	assert_true(MeshKit.rounded_box(Vector3(0.9, 0.22, 0.9), 0.1, 2, true) == box, "meshes are shared")
	assert_between(MeshKit.triangle_count(MeshKit.chamfer_cylinder(0.27, 0.92, 0.07, 18)), 100, 400)
	for level: String in HueStage3D.DETAIL:
		var d: Array = HueStage3D.DETAIL[level]
		var cost: int = MeshKit.triangle_count(MeshKit.tile(0.9, 0.22, int(d[0]), int(d[1])))
		assert_between(cost, 30, 90, "%s tile stays cheap" % level)
	for name: String in HueArt.SYMBOLS:
		assert_gt(MeshKit.triangle_count(MeshKit.symbol(name)), 0, name)


func test_stage_cells_line_up_with_2d() -> void:
	for index: int in [0, 4, 10]:
		var s2: HueStage = _stage(HueStage2D, index)
		var s3: HueStage3D = _stage(HueStage3D, index)
		await get_tree().process_frame
		var b: HueBoard = s3.game.board
		var area: Rect2 = Rect2(Vector2.ZERO, s3.size)
		for y: int in b.h:
			for x: int in b.w:
				var c: Vector2i = Vector2i(x, y)
				var r: Rect2 = s3.cell_rect(c)
				assert_true(area.encloses(r), "cell %s inside the board area" % c)
				assert_eq(s3.cell_at(r.get_center()), c, "round trip %s" % c)
				if x + 1 < b.w:
					assert_lt(r.get_center().x, s3.cell_rect(c + Vector2i.RIGHT).get_center().x)
					assert_lt(s2.cell_center(c).x, s2.cell_center(c + Vector2i.RIGHT).x)
				if y + 1 < b.h:
					assert_lt(r.get_center().y, s3.cell_rect(c + Vector2i.DOWN).get_center().y)
					assert_false(r.intersects(s3.cell_rect(c + Vector2i.DOWN)), "rows do not overlap")


func test_front_tile_never_hides_the_one_behind() -> void:
	var s: HueStage3D = _stage(HueStage3D, 10)
	await get_tree().process_frame
	var b: HueBoard = s.game.board
	for y: int in range(0, b.h - 1):
		for x: int in b.w:
			var behind: Vector2 = s.cell_rect(Vector2i(x, y)).get_center()
			var front: Rect2 = s.tile_screen_rect(Vector2i(x, y + 1))
			assert_false(front.has_point(behind), "cell %d,%d visible" % [x, y])


func test_tile_shade_runs_from_dark_foot_to_bright_top() -> void:
	var arrays: Array = MeshKit.tile(0.9, 0.22, 3, 2).surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var foot: float = 0.0
	var top: float = 1.0
	for i: int in verts.size():
		if verts[i].y < -0.1:
			foot = maxf(foot, cols[i].r)
		elif verts[i].y > 0.109:
			top = minf(top, cols[i].r)
	assert_gt(top, foot + 0.3)


func test_rollers_follow_the_belt_round_corners() -> void:
	var s: HueStage3D = _stage(HueStage3D, 0)
	await get_tree().process_frame
	var b: HueBoard = s.game.board
	for stop: int in b.stop_count():
		assert_almost_eq(s.ride_point(stop, 0.0), s.stop_world(stop), Vector3.ONE * 0.001)
		assert_almost_eq(s.ride_point(stop, 1.0), s.stop_world(stop + 1), Vector3.ONE * 0.001)
		var mid: Vector3 = s.ride_point(stop, 0.5)
		var clear: float = maxf(absf(mid.x) - b.w * 0.5, absf(mid.z) - b.h * 0.5)
		assert_gt(clear, 0.45, "stop %d stays off the picture" % stop)


func test_busiest_board_stays_in_budget() -> void:
	var s: HueStage3D = _stage(HueStage3D, 10)
	await get_tree().process_frame
	assert_lte(s.mesh_node_count(), 60)
	assert_lte(s.material_count(), 8)


func test_reduce_motion_turns_off_feel_effects() -> void:
	var s: HueStage3D = HueStage3D.new()
	s.game = HueGame.new(levels.levels[0], levels.letters)
	s.colors = levels.colors
	s.pin_color = levels.pin_color
	s.reduce_motion = true
	s.size = Vector2(800, 900)
	add_child_autofree(s)
	await get_tree().process_frame
	assert_true(s.clock.reduce_motion)
	s.win_burst("Clean canvas!")
	assert_false(s.clock.stopped(), "no hit stop")
	assert_eq(s.clock.shake(), Vector3.ZERO, "no shake")
	assert_false(s.is_busy(), "reveal shown at once")


func test_haptic_pulses_stay_short() -> void:
	for name: String in Sfx.HAPTICS:
		var h: Array = Sfx.HAPTICS[name]
		assert_lte(int(h[0]), Sfx.MAX_PULSE_MS, name)
		assert_between(float(h[1]), 0.0, 1.0, name)
	assert_almost_eq(Sfx.semitone(12), 2.0, 0.0001)
	assert_almost_eq(Sfx.semitone(40), 2.0, 0.0001, "capped at an octave")


func test_graphics_switch_keeps_the_game() -> void:
	var v: HueView = HueView.new()
	v.setup(levels.levels[4], levels, 4)
	v.size = Vector2(1000, 1700)
	add_child_autofree(v)
	v._try_lane(0)
	for i: int in 5:
		v.game.step()
	var cells: PackedInt32Array = v.game.board.cells.duplicate()
	var on_belt: int = v.game.belt.size()
	var before: String = HueView.graphics_mode()
	Save.data["graphics"] = "simple"
	v.rebuild_stage()
	assert_true(v.board is HueStage2D)
	Save.data["graphics"] = "high"
	v.rebuild_stage()
	assert_true(v.board is HueStage3D)
	assert_eq(v.game.board.cells, cells)
	assert_eq(v.game.belt.size(), on_belt)
	assert_eq(v.board.game, v.game)
	Save.data["graphics"] = before if before != "high" else "auto"
