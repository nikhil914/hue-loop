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


func test_busiest_board_stays_in_budget() -> void:
	var s: HueStage3D = _stage(HueStage3D, 10)
	await get_tree().process_frame
	assert_lte(s.mesh_node_count(), 60)
	assert_lte(s.material_count(), 8)
