class_name HueStage3D
extends HueStage
## Painter's workbench in 3D: chunky painted tiles, a rubber belt loop with corner drums,
## paint rollers riding it and stone pins. Rendered in its own SubViewport and shown in a
## TextureRect, so the render scale can drop on weak phones. The view keeps all input.

const PITCH_DEG: float = 62.0
const TILE_SIZE: float = 0.9
const TILE_H: float = 0.22
const BASE_TOP: float = 0.1
const BELT_OFF: float = 0.8
const BELT_W: float = 0.66
const BELT_Y: float = 0.06
const CORNER_R: float = 0.44
## Bench edge, measured from the belt centre line, and the height of the rims that sink the belt.
const BENCH_EDGE: float = 0.5
const RIM_TOP: float = 0.13
const ROLLER_R: float = 0.29
const SLEEVE_L: float = 0.86
## The handle leans up out of the belt, so it never leaves the frame at the sides.
const HANDLE_TILT: float = -0.95
const POPS: int = 32
const PARTS: int = 64
const DROPS: int = 8
const PIN_TIME: float = 0.45
const HOP_TIME: float = 0.24
const KICK_TIME: float = 0.16
const RINGS: int = 6
## Win, in seconds: last tile clears, picture paints back in, lift and burst, gloss, then the sheet.
const WIN_REVEAL: float = 0.2
const WIN_BURST: float = 0.8
const WIN_GLOSS: float = 1.0
const WIN_TIME: float = 1.7
const IDLE_BELT: float = 0.3
## High, Balanced, Saver: shadows, MSAA, render scale, particle share, idle motion.
const QUALITY: Dictionary = {
	"high": [true, Viewport.MSAA_2X, 1.0, 1.0, true],
	"balanced": [false, Viewport.MSAA_2X, 0.85, 0.5, true],
	"saver": [false, Viewport.MSAA_DISABLED, 0.7, 0.0, false],
}
## Feel per level: launch hop, wipe recoil, camera shake, and whether tiles flip with a ring.
const FEEL: Dictionary = {
	"high": [1.0, 1.0, 1.0, true],
	"balanced": [0.6, 0.7, 0.5, true],
	"saver": [0.0, 0.0, 0.0, false],
}
## Mesh detail per level: tile corner segments, tile bevel rings, round sides, box bevel segments.
const DETAIL: Dictionary = {
	"high": [2, 2, 18, 2],
	"balanced": [2, 1, 14, 1],
	"saver": [1, 1, 10, 1],
}
## Sun and ambient energy with and without a shadow pass. The Compatibility renderer adds a
## shadowed light in a second pass that comes out brighter, so each case has its own level and
## every quality shows a paint at the same strength.
const LIGHT_SHADOWED: Vector2 = Vector2(0.5, 0.2)
const LIGHT_PLAIN: Vector2 = Vector2(0.95, 0.42)
const KEY_COLOR: Color = Color("#fff7ec")
const FILL_COLOR: Color = Color("#dfe6f5")
## Ui.BG as fed to the backdrop: the renderer's quick sRGB curve shows darks about three steps low.
const PAGE: Color = Color("#1a1d26")
const BELT_SHADER: String = """
shader_type spatial;
render_mode cull_disabled;
uniform float offset = 0.0;
uniform vec4 belt_color : source_color;
uniform vec4 edge_color : source_color;
void fragment() {
	// One chevron per stop, pointing the way the belt runs, on a tread that darkens into its rims.
	float side = abs(UV.y - 0.5) * 2.0;
	float v = fract(UV.x + side * 0.26 - offset);
	float mark = smoothstep(0.0, 0.05, v) * smoothstep(0.24, 0.19, v) * smoothstep(0.74, 0.66, side);
	float seam = smoothstep(0.8, 0.83, side) * smoothstep(0.93, 0.9, side);
	vec3 c = mix(belt_color.rgb, edge_color.rgb, max(mark, seam * 0.7));
	ALBEDO = c * mix(1.0, 0.45, smoothstep(0.7, 1.0, side)) * COLOR.rgb;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
"""
const BLOB_SHADER: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	ALBEDO = vec3(0.0);
	ALPHA = (1.0 - smoothstep(0.3, 1.0, d)) * 0.62 * COLOR.a;
}
"""
const GLOSS_SHADER: String = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float strength = 0.0;
void fragment() {
	float band = 1.0 - abs(UV.y - 0.5) * 2.0;
	ALBEDO = vec3(1.0, 0.97, 0.9) * band * band * strength;
}
"""
const BACK_SHADER: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 top_color : source_color;
uniform vec4 bottom_color : source_color;
uniform vec4 page_color : source_color;
void fragment() {
	// Melts into the page at the edges, so the board has no box round it.
	vec2 p = min(SCREEN_UV, 1.0 - SCREEN_UV);
	float inside = smoothstep(0.0, 0.2, p.x) * smoothstep(0.0, 0.26, p.y);
	ALBEDO = mix(page_color.rgb, mix(top_color.rgb, bottom_color.rgb, UV.y), inside);
}
"""

var quality: String = "high"
var looks: Dictionary = HueLooks.defaults()
var stamp_text: String = ""
var clock: EffectsClock = EffectsClock.new()
## Camera shake reach in board units, and the roll in degrees, at full trauma.
var shake_offset: float = 0.06
var shake_roll: float = 1.5

var _view: SubViewport
var _tex: TextureRect
var _over: Control
var _cam: Camera3D
var _sun: DirectionalLight3D
var _env: Environment
var _backdrop: MeshInstance3D
var _board: Node3D
var _bench: MeshInstance3D
var _slab: MeshInstance3D
var _belt: MeshInstance3D
var _arrow: MeshInstance3D
var _gloss: MeshInstance3D
var _tiles: MultiMesh
var _pinheads: MultiMesh
var _symbols: Array[MultiMesh] = []
var _drums: MultiMesh
var _sleeves: MultiMesh
var _handles: MultiMesh
var _blobs: MultiMesh
var _aims: MultiMesh
var _targets: MultiMesh
var _pops: MultiMesh
var _parts: MultiMesh
var _drops: MultiMesh
var _labels: Array[Label3D] = []
var _label_charge: PackedInt32Array = PackedInt32Array()

var _m_vc: StandardMaterial3D
var _m_tile: StandardMaterial3D
var _m_sleeve: StandardMaterial3D
var _m_fx: StandardMaterial3D
var _m_belt: ShaderMaterial
var _m_blob: ShaderMaterial
var _m_gloss: ShaderMaterial
var _m_back: ShaderMaterial
var _tints: Dictionary = {}

var _w: int = 0
var _h: int = 0
var _shown: PackedInt32Array = PackedInt32Array()
var _sym_count: PackedInt32Array = PackedInt32Array()
var _roller_marks: PackedInt32Array = PackedInt32Array()
var _initial: PackedInt32Array = PackedInt32Array()
var _tile_colors: PackedColorArray = PackedColorArray()
var _style: Dictionary = {}
var _detail: Array = DETAIL["high"]
var _feel: Array = FEEL["high"]
var _particle_share: float = 1.0
var _idle: bool = true
var _belt_offset: float = 0.0
var _last_frac: float = 0.0
var _t: float = 0.0
var _squash: Dictionary = {}
var _hops: Dictionary = {}
var _aim_n: int = 0
## Scatter only: never shared with the game or its seeds.
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

# Effect pools: fixed size, reused, nothing allocated while playing.
var _pop_cell: Array[Vector2i] = []
var _pop_col: PackedColorArray = PackedColorArray()
var _pop_t: PackedFloat32Array = PackedFloat32Array()
var _pop_len: PackedFloat32Array = PackedFloat32Array()
var _part_pos: PackedVector3Array = PackedVector3Array()
var _part_vel: PackedVector3Array = PackedVector3Array()
var _part_t: PackedFloat32Array = PackedFloat32Array()
var _part_size: PackedFloat32Array = PackedFloat32Array()
var _part_col: PackedColorArray = PackedColorArray()
var _next_part: int = 0
var _blob_n: int = 0
var _drop_pos: PackedVector3Array = PackedVector3Array()
var _drop_t: PackedFloat32Array = PackedFloat32Array()
var _win_t: float = -1.0
var _stamp: float = 0.0
var _confetti_done: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_style = HueLooks.style(looks)
	clock.reduce_motion = reduce_motion
	var q: Array = QUALITY.get(quality, QUALITY["high"])
	_detail = DETAIL.get(quality, DETAIL["high"])
	_feel = FEEL.get(quality, FEEL["high"])
	clock.shake_scale *= float(_feel[2])
	_particle_share = float(q[3])
	_rng.seed = 7
	_idle = bool(q[4]) and not reduce_motion
	_make_materials()
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = q[1]
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_view.handle_input_locally = false
	_view.gui_disable_input = true
	_view.size = Vector2i(8, 8)
	add_child(_view)
	_tex = TextureRect.new()
	_tex.texture = _view.get_texture()
	_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tex)
	_over = Control.new()
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_overlay)
	add_child(_over)
	_build_world(bool(q[0]))
	_build_pools()
	resized.connect(_layout)
	_rebuild_board()
	_layout()


func _make_materials() -> void:
	_m_vc = _lit_material(0.8, 0.25, 0.12)
	# Finishes keep their order from chalk to gloss, moved to the matte end so no paint washes out.
	_m_tile = _lit_material(0.5 + 0.5 * float(_style["tile_rough"]), 0.5 * float(_style["tile_spec"]), 0.0)
	_m_sleeve = _lit_material(maxf(0.78, float(_style["sleeve_rough"])), 0.2, 0.4 * float(_style["sleeve_rim"]))
	_m_fx = StandardMaterial3D.new()
	_m_fx.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_m_fx.vertex_color_use_as_albedo = true
	_m_fx.vertex_color_is_srgb = true
	_m_fx.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_m_fx.cull_mode = BaseMaterial3D.CULL_DISABLED
	_m_fx.no_depth_test = false
	_m_belt = _shader_material(BELT_SHADER)
	# Lifted a little so shadows under the rollers and the chevrons both read.
	_m_belt.set_shader_parameter("belt_color", (_style["belt"] as Color).lightened(0.07))
	_m_belt.set_shader_parameter("edge_color", (_style["belt_edge"] as Color).lightened(0.16))
	_m_blob = _shader_material(BLOB_SHADER)
	_m_gloss = _shader_material(GLOSS_SHADER)
	_m_back = _shader_material(BACK_SHADER)
	_m_back.set_shader_parameter("top_color", _style["back_top"])
	_m_back.set_shader_parameter("bottom_color", _style["back_bottom"])
	_m_back.set_shader_parameter("page_color", PAGE)


static func _lit_material(rough: float, spec: float, rim: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rough
	m.metallic = 0.0
	m.metallic_specular = spec
	m.rim_enabled = rim > 0.0
	m.rim = rim
	m.rim_tint = 0.5
	return m


func _shader_material(code: String) -> ShaderMaterial:
	var sh: Shader = Shader.new()
	sh.code = code
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = sh
	return m


## Warm key from the upper left and a cool fill, shared with the title art.
static func light_rig(sun: DirectionalLight3D, env: Environment, shadows: bool) -> void:
	var level: Vector2 = LIGHT_SHADOWED if shadows else LIGHT_PLAIN
	sun.rotation_degrees = Vector3(-52.0, -145.0, 0.0)
	sun.light_color = KEY_COLOR
	sun.light_energy = level.x
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = FILL_COLOR
	env.ambient_light_energy = level.y


func _build_world(shadows: bool) -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = _style["back_bottom"]
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_env.glow_enabled = false
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = _env
	_view.add_child(we)
	_sun = DirectionalLight3D.new()
	light_rig(_sun, _env, shadows)
	_sun.shadow_enabled = shadows
	_sun.shadow_opacity = 0.68
	_sun.shadow_blur = 1.5
	_sun.shadow_bias = 0.16
	_sun.shadow_normal_bias = 1.6
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 40.0
	_view.add_child(_sun)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.keep_aspect = Camera3D.KEEP_WIDTH
	_cam.near = 0.5
	_cam.far = 60.0
	_cam.rotation = Vector3(-deg_to_rad(PITCH_DEG), 0.0, 0.0)
	_cam.current = true
	_view.add_child(_cam)
	_backdrop = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	_backdrop.mesh = quad
	_backdrop.material_override = _m_back
	_backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_backdrop.position = Vector3(0, 0, -55.0)
	_cam.add_child(_backdrop)
	_board = Node3D.new()
	_view.add_child(_board)
	# The bench and slab catch shadows; drawing them into the shadow map would add nothing.
	_bench = _mesh_node(_m_vc, _view)
	_bench.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_slab = _mesh_node(_m_vc, _board)
	_slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_belt = _mesh_node(_m_belt, _view)
	_arrow = _mesh_node(_m_vc, _view)
	_arrow.mesh = MeshKit.extruded("arrow", PackedVector2Array([Vector2(-0.18, -0.22), Vector2(0.2, 0.0), Vector2(-0.18, 0.22)]), 0.05)
	_gloss = _mesh_node(_m_gloss, _board)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(1, 1)
	_gloss.mesh = plane
	_gloss.visible = false
	_gloss.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _mesh_node(mat: Material, parent: Node) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _multi(mesh: Mesh, count: int, mat: Material, parent: Node, shadows: bool = true) -> MultiMesh:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	for i: int in count:
		mm.set_instance_transform(i, _hidden())
		mm.set_instance_color(i, Color.WHITE)
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mm.set_meta("node", mmi)
	mmi.material_override = mat
	if not shadows:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	return mm


static func _hidden() -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -50, 0))


func _build_pools() -> void:
	var slots: int = 6
	# Moving pieces get blob shadows; only the still board casts real ones.
	var sides: int = int(_detail[2])
	_sleeves = _multi(MeshKit.sleeve(ROLLER_R, SLEEVE_L, sides, int(_style["sleeve_bands"]) * 2), slots, _m_sleeve, _view, false)
	_handles = _multi(MeshKit.roller_frame(SLEEVE_L, mini(sides, 12)), slots, _m_vc, _view, false)
	_blobs = _multi(_flat_quad(), slots + DROPS, _m_blob, _view, false)
	_aims = _multi(MeshKit.beam(), slots, _m_fx, _view, false)
	_targets = _multi(MeshKit.ring(0.33, 0.42, 24), slots + RINGS, _m_fx, _view, false)
	# Reduce motion fades wiped tiles, which needs the see-through material.
	_pops = _multi(_tile_mesh(), POPS, _m_fx if reduce_motion else _m_tile, _view, false)
	var dot: SphereMesh = SphereMesh.new()
	dot.radius = 0.5
	dot.height = 1.0
	dot.radial_segments = 6
	dot.rings = 3
	_parts = _multi(dot, PARTS, _m_fx, _view, false)
	_drops = _multi(_pin_mesh(), DROPS, _m_vc, _view, false)
	_drums = _multi(MeshKit.chamfer_cylinder(0.17, 0.2, 0.06, mini(sides, 14)), 4, _m_vc, _view, false)
	for i: int in POPS:
		_pop_cell.append(Vector2i.ZERO)
	_pop_col.resize(POPS)
	_pop_t.resize(POPS)
	_pop_len.resize(POPS)
	_part_pos.resize(PARTS)
	_part_vel.resize(PARTS)
	_part_t.resize(PARTS)
	_part_size.resize(PARTS)
	_part_col.resize(PARTS)
	_drop_pos.resize(DROPS)
	_drop_t.resize(DROPS)
	var font: Font = HueArt.bold_font()
	for i: int in slots:
		var l: Label3D = Label3D.new()
		l.font = font
		l.font_size = 96
		l.outline_size = 26
		l.pixel_size = 0.0046 if symbols_on_tiles else 0.0056
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.fixed_size = false
		l.modulate = Color.WHITE
		l.outline_modulate = Color(0.08, 0.09, 0.12)
		l.visible = false
		_view.add_child(l)
		_labels.append(l)
	_label_charge.resize(slots)
	_label_charge.fill(-1)


func _flat_quad() -> PlaneMesh:
	var p: PlaneMesh = PlaneMesh.new()
	p.size = Vector2.ONE
	return p


func _tile_mesh() -> ArrayMesh:
	return MeshKit.tile(TILE_SIZE, TILE_H, int(_detail[0]), int(_detail[1]))


func _pin_mesh() -> ArrayMesh:
	return MeshKit.chamfer_cylinder(0.15, 0.12, 0.05, mini(int(_detail[2]), 12))


## Wooden bench with raised rims either side of the belt and a peg at every stop, in one mesh.
## Shades are relative to the bench tint, so the pegs can be the brightest part.
func _bench_mesh(ex: float, ez: float) -> ArrayMesh:
	var seg: int = int(_detail[3])
	var floor_wood: Color = Color(0.5, 0.5, 0.5)
	var rim_wood: Color = Color(0.8, 0.8, 0.8)
	var parts: Array[Array] = [
		[MeshKit.rounded_box(Vector3((ex + BENCH_EDGE) * 2.0, 0.3, (ez + BENCH_EDGE) * 2.0), 0.12, seg, true), Transform3D(Basis.IDENTITY, Vector3(0, -0.17, 0)), floor_wood],
	]
	var hw: float = BELT_W * 0.5
	var inner: float = BELT_OFF - hw - 0.02
	var slab: float = 0.18
	for outer: bool in [true, false]:
		# Each rim is four rails: the long pair covers the corners.
		var a: float = hw + 0.02 if outer else slab - BELT_OFF
		var b: float = BENCH_EDGE if outer else inner - BELT_OFF
		var mid: float = (a + b) * 0.5
		var wide: float = b - a
		for sgn: float in [-1.0, 1.0]:
			parts.append([MeshKit.rounded_box(Vector3((ex + b) * 2.0, 0.2, wide), 0.05, seg, true), Transform3D(Basis.IDENTITY, Vector3(0, RIM_TOP - 0.1, sgn * (ez + mid))), rim_wood])
			parts.append([MeshKit.rounded_box(Vector3(wide, 0.2, (ez + a) * 2.0), 0.05, seg, true), Transform3D(Basis.IDENTITY, Vector3(sgn * (ex + mid), RIM_TOP - 0.1, 0)), rim_wood])
	var peg: ArrayMesh = MeshKit.extruded("peg", PackedVector2Array([Vector2(-0.08, -0.035), Vector2(0.08, -0.035), Vector2(0.08, 0.035), Vector2(-0.08, 0.035)]), 0.04)
	for stop: int in 2 * _w + 2 * _h:
		var t: Vector3 = stop_tangent(stop)
		var at: Vector3 = stop_world(stop) + t.cross(Vector3.DOWN) * (BELT_OFF - (slab + inner) * 0.5)
		parts.append([peg, Transform3D(_side_basis(stop), Vector3(at.x, RIM_TOP, at.z)), Color.WHITE])
	return MeshKit.merged(parts)


## Board slab with a shallow socket under every cell, so cleared cells still read as the picture.
func _slab_mesh() -> ArrayMesh:
	var parts: Array[Array] = [[MeshKit.rounded_box(Vector3(_w + 0.36, 0.26, _h + 0.36), 0.1, int(_detail[3]), true), Transform3D.IDENTITY, Color.WHITE]]
	for y: int in _h:
		for x: int in _w:
			parts.append([MeshKit.patch(), Transform3D(Basis.from_scale(Vector3(0.88, 1.0, 0.88)), Vector3(x + 0.5 - _w * 0.5, 0.134, y + 0.5 - _h * 0.5)), Color(0.78, 0.78, 0.79)])
	return MeshKit.merged(parts)


## Rebuilds everything that depends on the board size.
func _rebuild_board() -> void:
	if game == null or _view == null:
		return
	var b: HueBoard = game.board
	_w = b.w
	_h = b.h
	_initial = b.cells.duplicate()
	_shown = PackedInt32Array()
	_shown.resize(_w * _h)
	_shown.fill(-99)
	_sym_count.resize(HueArt.SYMBOLS.size())
	_roller_marks.resize(HueArt.SYMBOLS.size())
	_tile_colors = PackedColorArray()
	var lift: float = float(_style["tile_lift"])
	for c: Color in colors:
		_tile_colors.append(HueLooks.lifted(c, lift))
	var ex: float = _w * 0.5 + BELT_OFF
	var ez: float = _h * 0.5 + BELT_OFF
	_bench.mesh = _bench_mesh(ex, ez)
	_bench.material_override = _tinted((_style["bench"] as Color).lightened(0.22))
	_slab.mesh = _slab_mesh()
	_slab.position = Vector3(0, BASE_TOP - 0.13, 0)
	_slab.material_override = _tinted(HueLooks.BASE.lightened(0.08))
	_belt.mesh = _belt_mesh(ex, ez)
	_belt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var start: Vector3 = stop_world(0) + Vector3(-0.95, 0.02, 0)
	_arrow.position = Vector3(start.x, BELT_Y + 0.02, start.z)
	_arrow.material_override = _tinted(Color("#d9dde8"))
	var corners: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for i: int in 4:
		var c: Vector2 = corners[i]
		_drums.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(c.x * (ex - CORNER_R), 0.1, c.y * (ez - CORNER_R))))
		_drums.set_instance_color(i, Color("#b4bac8"))
	if _tiles != null:
		(_tiles.get_meta("node") as Node).queue_free()
		(_pinheads.get_meta("node") as Node).queue_free()
		for mm: MultiMesh in _symbols:
			(mm.get_meta("node") as Node).queue_free()
	_symbols.clear()
	_tiles = _board_multi(_tile_mesh(), _m_tile, true)
	_pinheads = _board_multi(_pin_mesh(), _m_vc, false)
	if symbols_on_tiles:
		for name: String in HueArt.SYMBOLS:
			_symbols.append(_board_multi(MeshKit.symbol(name, 0.03), _m_vc, false, _labels.size()))
	_clear_effects()
	_sync_tiles(true)


func _board_multi(mesh: Mesh, mat: Material, shadows: bool, extra: int = 0) -> MultiMesh:
	return _multi(mesh, _w * _h + extra, mat, _board, shadows)


## Draws the first n instances; an empty pool is hidden so it costs no draw call.
static func _show(mm: MultiMesh, n: int) -> void:
	mm.visible_instance_count = n
	(mm.get_meta("node") as Node3D).visible = n > 0


## One plain material per tint, cached, so static parts need no vertex colours of their own.
func _tinted(c: Color) -> StandardMaterial3D:
	var key: String = c.to_html()
	if not _tints.has(key):
		var m: StandardMaterial3D = _m_vc.duplicate()
		m.albedo_color = c
		_tints[key] = m
	return _tints[key]


func _belt_mesh(ex: float, ez: float) -> ArrayMesh:
	var path: PackedVector3Array = PackedVector3Array()
	var tangents: PackedVector3Array = PackedVector3Array()
	# Clockwise on screen: along the bottom (+z) to the right, up the right side, back along the top, down the left.
	var r: float = CORNER_R
	var segs: int = 8
	var centres: Array[Vector2] = [Vector2(ex - r, ez - r), Vector2(ex - r, -ez + r), Vector2(-ex + r, -ez + r), Vector2(-ex + r, ez - r)]
	var starts: Array[float] = [PI * 0.5, 0.0, -PI * 0.5, PI]
	path.append(Vector3(-ex + r, BELT_Y, ez))
	tangents.append(Vector3.RIGHT)
	for k: int in 4:
		var c: Vector2 = centres[k]
		for s: int in segs + 1:
			var a: float = starts[k] - PI * 0.5 * float(s) / segs
			path.append(Vector3(c.x + cos(a) * r, BELT_Y, c.y + sin(a) * r))
			tangents.append(Vector3(sin(a), 0, -cos(a)))
	path.append(path[0])
	tangents.append(tangents[0])
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u: float = 0.0
	var hw: float = BELT_W * 0.5
	for i: int in path.size() - 1:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var na: Vector3 = tangents[i].cross(Vector3.UP)
		var nb: Vector3 = tangents[i + 1].cross(Vector3.UP)
		var u2: float = u + a.distance_to(b)
		var drop: Vector3 = Vector3(0, -0.12, 0)
		MeshKit.add_quad(st, [a - na * hw, b - nb * hw, b + nb * hw, a + na * hw], [Vector2(u, 0), Vector2(u2, 0), Vector2(u2, 1), Vector2(u, 1)], Vector3.UP, Color.WHITE)
		MeshKit.add_quad(st, [a + na * hw, b + nb * hw, b + nb * hw + drop, a + na * hw + drop], [Vector2(u, 1), Vector2(u2, 1), Vector2(u2, 1), Vector2(u, 1)], (na + nb).normalized(), Color(0.7, 0.7, 0.7))
		MeshKit.add_quad(st, [a - na * hw, b - nb * hw, b - nb * hw + drop, a - na * hw + drop], [Vector2(u, 0), Vector2(u2, 0), Vector2(u2, 0), Vector2(u, 0)], -(na + nb).normalized(), Color(0.7, 0.7, 0.7))
		u = u2
	return st.commit()


func reset_game(g: HueGame) -> void:
	game = g
	_win_t = -1.0
	_stamp = 0.0
	_board.position = Vector3.ZERO
	_rebuild_board()
	_layout()


func _clear_effects() -> void:
	_pop_t.fill(0.0)
	_part_t.fill(0.0)
	_drop_t.fill(0.0)
	_win_t = -1.0
	_gloss.visible = false
	_squash.clear()
	_hops.clear()


func _layout() -> void:
	if _view == null or size.x < 2.0 or size.y < 2.0:
		return
	# The viewport itself is sized down and the TextureRect stretches it: works for any scale on
	# every renderer, with no dependence on 3D resolution scaling support.
	var scale: float = float(QUALITY.get(quality, QUALITY["high"])[2])
	_view.size = Vector2i(maxi(2, int(size.x * scale)), maxi(2, int(size.y * scale)))
	var ex: float = _w * 0.5 + BELT_OFF + BENCH_EDGE
	var ez: float = _h * 0.5 + BELT_OFF + BENCH_EDGE
	var p: float = deg_to_rad(PITCH_DEG)
	var vert: float = 2.0 * ez * sin(p) + 0.9 * cos(p)
	var aspect: float = size.x / size.y
	_cam.size = maxf(2.0 * ex, vert * aspect) * 1.015
	var target: Vector3 = Vector3(0, 0.12, 0.08)
	_cam.position = target + Vector3(0, sin(p), cos(p)) * 20.0
	var view_h: float = _cam.size / aspect
	_backdrop.scale = Vector3(_cam.size * 1.2, view_h * 1.2, 1.0)
	_over.queue_redraw()


## World point of a belt stop, at belt height.
func stop_world(stop: int) -> Vector3:
	var s: int = posmod(stop, 2 * _w + 2 * _h)
	var ox: float = -_w * 0.5
	var oz: float = -_h * 0.5
	if s < _w:
		return Vector3(ox + s + 0.5, BELT_Y, -oz + BELT_OFF)
	if s < _w + _h:
		return Vector3(-ox + BELT_OFF, BELT_Y, oz + (_h - 1 - (s - _w)) + 0.5)
	if s < 2 * _w + _h:
		return Vector3(ox + (_w - 1 - (s - _w - _h)) + 0.5, BELT_Y, oz - BELT_OFF)
	return Vector3(ox - BELT_OFF, BELT_Y, oz + (s - 2 * _w - _h) + 0.5)


## Point between a stop and the next one. Round a corner it follows the belt instead of cutting
## across the frame.
func ride_point(stop: int, f: float) -> Vector3:
	var a: Vector3 = stop_world(stop)
	var b: Vector3 = stop_world(stop + 1)
	if stop_tangent(stop) == stop_tangent(stop + 1):
		return a.lerp(b, f)
	var corner: Vector3 = Vector3(b.x, a.y, a.z) if absf(stop_tangent(stop).x) > 0.5 else Vector3(a.x, a.y, b.z)
	return a.lerp(corner, f).lerp(corner.lerp(b, f), f)


## Direction of travel at a stop: right, up the screen, left, down the screen.
func stop_tangent(stop: int) -> Vector3:
	var s: int = posmod(stop, 2 * _w + 2 * _h)
	if s < _w:
		return Vector3.RIGHT
	if s < _w + _h:
		return Vector3.FORWARD
	if s < 2 * _w + _h:
		return Vector3.LEFT
	return Vector3.BACK


func cell_world(c: Vector2i, y: float = BASE_TOP + TILE_H * 0.5) -> Vector3:
	return Vector3(c.x + 0.5 - _w * 0.5, y, c.y + 0.5 - _h * 0.5)


func _to_local(vp: Vector2) -> Vector2:
	return vp * (size / Vector2(_view.size))


func cell_rect(c: Vector2i) -> Rect2:
	if _cam == null or _view == null:
		return Rect2()
	var top: float = BASE_TOP + TILE_H
	var x0: float = c.x - _w * 0.5
	var z0: float = c.y - _h * 0.5
	var r: Rect2 = Rect2(_to_local(_cam.unproject_position(Vector3(x0, top, z0))), Vector2.ZERO)
	for corner: Vector3 in [Vector3(x0 + 1.0, top, z0), Vector3(x0, top, z0 + 1.0), Vector3(x0 + 1.0, top, z0 + 1.0)]:
		r = r.expand(_to_local(_cam.unproject_position(corner)))
	return r


## Screen rect around a whole tile, sides included.
func tile_screen_rect(c: Vector2i) -> Rect2:
	var p: Vector3 = cell_world(c)
	var h: Vector3 = Vector3(TILE_SIZE, TILE_H, TILE_SIZE) * 0.5
	var r: Rect2 = Rect2(_to_local(_cam.unproject_position(p - h)), Vector2.ZERO)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				r = r.expand(_to_local(_cam.unproject_position(p + Vector3(h.x * sx, h.y * sy, h.z * sz))))
	return r


## Screen point to a cell on the board plane, or (-1, -1).
func cell_at(point: Vector2) -> Vector2i:
	var vp: Vector2 = point * (Vector2(_view.size) / size)
	var origin: Vector3 = _cam.project_ray_origin(vp)
	var dir: Vector3 = _cam.project_ray_normal(vp)
	var hit: Variant = Plane(Vector3.UP, BASE_TOP + TILE_H).intersects_ray(origin, dir)
	if hit == null:
		return Vector2i(-1, -1)
	var w: Vector3 = hit
	var c: Vector2i = Vector2i(floori(w.x + _w * 0.5), floori(w.z + _h * 0.5))
	if c.x < 0 or c.y < 0 or c.x >= _w or c.y >= _h:
		return Vector2i(-1, -1)
	return c


func is_busy() -> bool:
	for t: float in _pop_t:
		if t > 0.0:
			return true
	return _win_t >= 0.0 and _win_t < WIN_TIME


func mesh_node_count() -> int:
	return _count_nodes(_view)


func material_count() -> int:
	var seen: Dictionary = {}
	_collect_materials(_view, seen)
	return seen.size()


func _count_nodes(n: Node) -> int:
	var k: int = 1 if (n is MeshInstance3D or n is MultiMeshInstance3D) else 0
	for c: Node in n.get_children():
		k += _count_nodes(c)
	return k


func _collect_materials(n: Node, seen: Dictionary) -> void:
	if n is GeometryInstance3D and (n as GeometryInstance3D).material_override != null:
		var m: Material = (n as GeometryInstance3D).material_override
		var key: Variant = m
		if m is StandardMaterial3D:
			# Tinted copies of the plain material share one shader; count them as one.
			var sm: StandardMaterial3D = m
			key = "lit%.2f%.2f%.2f%s" % [sm.roughness, sm.metallic_specular, sm.rim, sm.shading_mode]
		seen[key] = true
	for c: Node in n.get_children():
		_collect_materials(c, seen)


# Effects -------------------------------------------------------------

func add_wipe(c: Vector2i, colour: int) -> void:
	_add_pop(c, _tile_colors[colour], wipe_seconds(reduce_motion, fast))
	_sync_tiles()
	if reduce_motion or _particle_share <= 0.0:
		return
	var n: int = maxi(2, int(round((4.0 if fast else 8.0) * _particle_share)))
	var life: float = 0.6 if fast else 1.0
	var p: Vector3 = cell_world(c, BASE_TOP + TILE_H + 0.1)
	for k: int in n:
		var a: float = _rng.randf() * TAU
		var sp: float = _rng.randf_range(1.2, 2.6)
		_spawn_part(p, Vector3(cos(a) * sp, _rng.randf_range(2.0, 3.6), sin(a) * sp), _tile_colors[colour], _rng.randf_range(0.09, 0.17), _rng.randf_range(0.45, 0.7) * life)


func add_pin_pop(c: Vector2i) -> void:
	_add_pop(c, pin_color, wipe_seconds(reduce_motion, fast))
	_sync_tiles()
	if reduce_motion:
		return
	for i: int in DROPS:
		if _drop_t[i] <= 0.0:
			_drop_t[i] = PIN_TIME
			_drop_pos[i] = cell_world(c, BASE_TOP + TILE_H + 0.06)
			break


func _add_pop(c: Vector2i, col: Color, len: float) -> void:
	for i: int in POPS:
		if _pop_t[i] <= 0.0:
			_pop_cell[i] = c
			_pop_col[i] = col
			_pop_t[i] = len
			_pop_len[i] = len
			return


func _spawn_part(p: Vector3, v: Vector3, col: Color, sz: float, life: float) -> void:
	var i: int = _next_part
	_next_part = (_next_part + 1) % PARTS
	_part_pos[i] = p
	_part_vel[i] = v
	_part_col[i] = col
	_part_size[i] = sz
	_part_t[i] = life


func win_burst(text: String) -> void:
	clock.hit_stop(0.08)
	clock.add_trauma(0.35)
	stamp_text = text
	_stamp = WIN_TIME
	_confetti_done = false
	_win_t = WIN_TIME if reduce_motion else 0.0
	if reduce_motion:
		_board.position = Vector3(0, 0.12, 0)
	_sync_tiles(true)


func on_launch(r: HueGame.Roller) -> void:
	if not reduce_motion and float(_feel[0]) > 0.0:
		_hops[r] = HOP_TIME


func on_roller_wipe(r: HueGame.Roller, n: int) -> void:
	if not reduce_motion and float(_feel[1]) > 0.0:
		_squash[r] = KICK_TIME
	if n > 0 and n % 4 == 0:
		clock.add_trauma(0.18)


func _process(delta: float) -> void:
	if game == null or _view == null:
		return
	var fx: float = clock.advance(delta)
	_t += fx
	var sh: Vector3 = clock.shake()
	_cam.h_offset = sh.x * shake_offset
	_cam.v_offset = sh.y * shake_offset
	_cam.rotation.z = deg_to_rad(sh.z * shake_roll)
	if not game.belt.is_empty() and game.state == HueGame.State.PLAYING and not reduce_motion:
		if frac < _last_frac:
			_belt_offset += 1.0
		_belt_offset = floorf(_belt_offset) + frac
	elif _idle:
		_belt_offset += delta * IDLE_BELT
	_last_frac = frac
	_m_belt.set_shader_parameter("offset", _belt_offset)
	if _win_t >= 0.0 and _win_t < WIN_TIME:
		_win_t += fx
		_update_win()
	if _stamp > 0.0:
		_stamp = maxf(0.0, _stamp - delta)
		_over.queue_redraw()
	var changed: bool = false
	for i: int in game.board.cells.size():
		if game.board.cells[i] != _shown[i] and _win_t < 0.0:
			changed = true
			break
	if changed:
		_sync_tiles()
	_update_rollers(fx)
	_update_effects(fx)


## Writes the visible tiles, pins and marks into their MultiMeshes, packed at the front, so
## empty cells cost nothing to draw.
func _sync_tiles(_force: bool = false) -> void:
	if _tiles == null:
		return
	var b: HueBoard = game.board
	var reveal: bool = _win_t >= 0.0
	var nt: int = 0
	var np: int = 0
	_sym_count.fill(0)
	for y: int in _h:
		var k: float = _reveal_scale(y) if reveal else 1.0
		for x: int in _w:
			var i: int = y * _w + x
			_shown[i] = b.cells[i]
			var v: int = _initial[i] if reveal else b.cells[i]
			if (reveal and v == HueBoard.PIN) or v == HueBoard.EMPTY or k <= 0.001:
				continue
			var c: Vector2i = Vector2i(x, y)
			_tiles.set_instance_transform(nt, Transform3D(Basis.from_scale(Vector3(k, k, k)), cell_world(c)))
			_tiles.set_instance_color(nt, _tile_colors[v] if v >= 0 else pin_color)
			nt += 1
			if v == HueBoard.PIN:
				_pinheads.set_instance_transform(np, Transform3D(Basis.IDENTITY, cell_world(c, BASE_TOP + TILE_H + 0.06)))
				_pinheads.set_instance_color(np, Color("#4a4f5c"))
				np += 1
			elif v < _symbols.size():
				var n: int = _sym_count[v]
				_symbols[v].set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(0.54, 1.0, 0.54) * k), cell_world(c, BASE_TOP + TILE_H * (0.5 + k * 0.5))))
				_symbols[v].set_instance_color(n, HueArt.ink_for(_tile_colors[v]))
				_sym_count[v] = n + 1
	_show(_tiles, nt)
	_show(_pinheads, np)
	for k: int in _symbols.size():
		_show(_symbols[k], _sym_count[k])


func _reveal_scale(y: int) -> float:
	if reduce_motion:
		return 1.0
	var delay: float = WIN_REVEAL + 0.35 * float(_h - 1 - y) / float(maxi(_h, 1))
	var k: float = clampf((_win_t - delay) / 0.25, 0.0, 1.0)
	return Tween.interpolate_value(0.0, 1.0, k, 1.0, Tween.TRANS_BACK, Tween.EASE_OUT)


func _update_win() -> void:
	_sync_tiles(true)
	if reduce_motion:
		return
	var lift: float = clampf((_win_t - WIN_BURST + 0.1) / 0.35, 0.0, 1.0)
	_board.position = Vector3(0, 0.12 * Tween.interpolate_value(0.0, 1.0, lift, 1.0, Tween.TRANS_CUBIC, Tween.EASE_OUT), 0)
	if _win_t > WIN_BURST and not _confetti_done:
		_confetti_done = true
		var n: int = int(48.0 * _particle_share)
		for k: int in n:
			var col: Color = _tile_colors[_initial_colour(k)]
			var p: Vector3 = Vector3(_rng.randf_range(-_w * 0.4, _w * 0.4), 0.8, _rng.randf_range(-_h * 0.4, _h * 0.4))
			_spawn_part(p, Vector3(_rng.randf_range(-1.5, 1.5), _rng.randf_range(3.0, 5.5), _rng.randf_range(-1.5, 1.5)), col, _rng.randf_range(0.08, 0.14), _rng.randf_range(0.7, 0.9))
	var g: float = clampf((_win_t - WIN_GLOSS) / 0.6, 0.0, 1.0)
	_gloss.visible = g > 0.0 and g < 1.0
	if _gloss.visible:
		var span: float = (_w + _h) * 0.6
		var along: float = lerpf(-span, span, g)
		_gloss.transform = Transform3D(Basis(Vector3.UP, PI * 0.25).scaled(Vector3(span * 2.0, 1.0, 0.9)), Vector3(along * 0.7071, BASE_TOP + TILE_H + 0.02, along * 0.7071))
		_m_gloss.set_shader_parameter("strength", 0.55 * sin(g * PI))


func _initial_colour(k: int) -> int:
	var n: int = _initial.size()
	for step: int in n:
		var v: int = _initial[(k * 7 + step) % n]
		if v >= 0:
			return v
	return 0


func _update_rollers(delta: float) -> void:
	var belt: Array[HueGame.Roller] = game.belt
	var slots: int = _labels.size()
	var na: int = 0
	var nb: int = 0
	_roller_marks.fill(0)
	var lock: float = 1.0 if reduce_motion else 1.0 + 0.09 * sin(_t * 14.0)
	var playing: bool = game.state == HueGame.State.PLAYING
	var f: float = frac if playing else 0.0
	for i: int in slots:
		if i >= belt.size():
			_labels[i].visible = false
			continue
		nb = i + 1
		var r: HueGame.Roller = belt[i]
		var p: Vector3 = ride_point(r.stop, f)
		var basis: Basis = _side_basis(r.stop).slerp(_side_basis(r.stop + 1), f)
		var bob: float = 0.0 if reduce_motion else 0.025 * sin(_t * 9.0 + i * 1.7)
		var sq: float = 0.0
		if _squash.has(r):
			sq = float(_squash[r]) / KICK_TIME * float(_feel[1])
			_squash[r] = float(_squash[r]) - delta
			if float(_squash[r]) <= 0.0:
				_squash.erase(r)
		var kick: Vector3 = basis.z * 0.1 * sq
		var air: float = 0.0
		if _hops.has(r):
			# Up out of the lane, down on the belt, then a short squash as it lands.
			var h: float = 1.0 - float(_hops[r]) / HOP_TIME
			if h < 0.7:
				var fly: float = h / 0.7
				air = 0.5 * sin(fly * PI) * float(_feel[0])
				kick += basis.z * 0.55 * (1.0 - fly) * float(_feel[0])
			else:
				sq = maxf(sq, sin((h - 0.7) / 0.3 * PI) * 1.6 * float(_feel[0]))
			_hops[r] = float(_hops[r]) - delta * (1.5 if fast else 1.0)
			if float(_hops[r]) <= 0.0:
				_hops.erase(r)
		var col: Color = _tile_colors[r.colour]
		var empty: bool = r.charge <= 0
		var k: float = 0.85 if empty else 1.0
		if empty:
			col = col.lerp(Color(0.55, 0.57, 0.62), 0.65)
		var centre: Vector3 = p + kick + Vector3(0, ROLLER_R * k * (1.0 - 0.15 * sq) + 0.04 + bob + air, 0)
		var lay: Basis = basis * Basis(Vector3.BACK, PI * 0.5)
		var s: Vector3 = Vector3(1.0 - 0.15 * sq, 1.0 + 0.12 * sq, 1.0 - 0.15 * sq) * k
		_sleeves.set_instance_transform(i, Transform3D(lay.scaled_local(s), centre))
		_sleeves.set_instance_color(i, col)
		_handles.set_instance_transform(i, Transform3D((basis * Basis(Vector3.RIGHT, HANDLE_TILT)).scaled_local(Vector3.ONE * k), centre))
		_blobs.set_instance_transform(i, Transform3D(basis.scaled_local(Vector3(1.3, 1.0, 0.95) * k), Vector3(p.x, BELT_Y + 0.012, p.z)))
		_blobs.set_instance_color(i, Color(1, 1, 1, 1.0 - bob * 4.0 - air))
		var l: Label3D = _labels[i]
		l.visible = not empty
		if _label_charge[i] != r.charge:
			_label_charge[i] = r.charge
			l.text = str(r.charge)
		var over: Vector3 = Vector3(0, ROLLER_R * k, 0)
		l.position = centre + over
		if not empty and r.colour < _symbols.size():
			# Number and mark share the sleeve, split along its length.
			l.position = centre + over - basis.x * 0.2
			var m: int = _sym_count[r.colour] + _roller_marks[r.colour]
			_symbols[r.colour].set_instance_transform(m, Transform3D(Basis.from_scale(Vector3(0.34, 1.0, 0.34)), centre + over + basis.x * 0.21))
			_symbols[r.colour].set_instance_color(m, HueArt.ink_for(_tile_colors[r.colour]))
			_roller_marks[r.colour] += 1
		var t: Vector2i = game.board.first_visible(r.stop)
		if aim_lines and playing and r.charge > 0 and t.x >= 0 and game.board.at(t) == r.colour:
			var a: Vector3 = Vector3(p.x, BASE_TOP + TILE_H + 0.1, p.z)
			var bpt: Vector3 = cell_world(t, BASE_TOP + TILE_H + 0.1)
			var d: Vector3 = bpt - a
			var side: Vector3 = d.normalized().cross(Vector3.UP) * 0.13
			_aims.set_instance_transform(na, Transform3D(Basis(d, Vector3.UP, side), (a + bpt) * 0.5))
			_aims.set_instance_color(na, Color(_tile_colors[r.colour].lightened(0.2), 0.8))
			_targets.set_instance_transform(na, Transform3D(Basis.from_scale(Vector3.ONE * lock), bpt + Vector3(0, 0.02, 0)))
			_targets.set_instance_color(na, HueArt.ink_for(_tile_colors[r.colour]))
			na += 1
	for c: int in _symbols.size():
		_show(_symbols[c], _sym_count[c] + _roller_marks[c])
	_show(_aims, na)
	_aim_n = na
	_show(_sleeves, nb)
	_show(_handles, nb)
	_blob_n = nb


func _side_basis(stop: int) -> Basis:
	var t: Vector3 = stop_tangent(stop)
	return Basis(t, Vector3.UP, t.cross(Vector3.UP))


func _update_effects(delta: float) -> void:
	var n: int = 0
	var rings: int = _aim_n
	var flips: bool = bool(_feel[3])
	for i: int in POPS:
		if _pop_t[i] <= 0.0:
			continue
		_pop_t[i] = maxf(0.0, _pop_t[i] - delta)
		var k: float = 1.0 - _pop_t[i] / _pop_len[i]
		var col: Color = _pop_col[i]
		if reduce_motion:
			_pops.set_instance_transform(n, Transform3D(Basis.IDENTITY, cell_world(_pop_cell[i])))
			_pops.set_instance_color(n, Color(col, 1.0 - k))
		else:
			var up: float = 0.12 + 0.38 * sin(k * PI * 0.5)
			var spin: Basis = Basis(Vector3.RIGHT, -maxf(0.0, k - 0.24) * PI * 1.1) if flips else Basis.IDENTITY
			_pops.set_instance_transform(n, Transform3D(spin.scaled_local(Vector3.ONE * punch(k)), cell_world(_pop_cell[i]) + Vector3(0, up, 0)))
			_pops.set_instance_color(n, col.lightened(0.45 * (1.0 - k)))
			if flips and rings < _aim_n + RINGS:
				_targets.set_instance_transform(rings, Transform3D(Basis.from_scale(Vector3.ONE * (1.0 + 0.75 * k)), cell_world(_pop_cell[i], BASE_TOP + 0.05)))
				_targets.set_instance_color(rings, Color(col.lightened(0.3), 0.8 * (1.0 - k)))
				rings += 1
		n += 1
	_show(_targets, rings)
	_show(_pops, n)
	n = 0
	for i: int in PARTS:
		if _part_t[i] <= 0.0:
			continue
		_part_t[i] -= delta
		_part_vel[i] += Vector3(0, -9.0, 0) * delta
		_part_vel[i] *= 1.0 - 1.5 * delta
		_part_pos[i] += _part_vel[i] * delta
		var sz: float = _part_size[i] * clampf(_part_t[i] * 3.0, 0.0, 1.0)
		_parts.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * sz), _part_pos[i]))
		_parts.set_instance_color(n, _part_col[i])
		n += 1
	_show(_parts, n)
	n = 0
	var nb: int = _blob_n
	for i: int in DROPS:
		if _drop_t[i] <= 0.0:
			continue
		_drop_t[i] = maxf(0.0, _drop_t[i] - delta)
		var k: float = 1.0 - _drop_t[i] / PIN_TIME
		var y: float = 0.25 * sin(k * PI) - (0.0 if reduce_motion else 0.6 * k * k)
		var p: Vector3 = _drop_pos[i] + Vector3(0, y, 0)
		var sc: float = 1.0 - k
		var tilt: Basis = Basis(Vector3.RIGHT, k * 1.4) if not reduce_motion else Basis.IDENTITY
		_drops.set_instance_transform(n, Transform3D(tilt.scaled_local(Vector3.ONE * sc), p))
		_drops.set_instance_color(n, Color("#4a4f5c"))
		_blobs.set_instance_transform(nb, Transform3D(Basis.from_scale(Vector3(0.4, 1, 0.4) * sc), Vector3(p.x, BASE_TOP + TILE_H + 0.01, p.z)))
		_blobs.set_instance_color(nb, Color(1, 1, 1, sc))
		n += 1
		nb += 1
	_show(_drops, n)
	_show(_blobs, nb)


func _draw_overlay() -> void:
	if _stamp <= 0.0 or stamp_text == "" or _cam == null:
		return
	# Sits on the front rail, so the cleaned picture stays in view.
	var rail: Vector2 = _to_local(_cam.unproject_position(Vector3(0, BELT_Y, _h * 0.5 + BELT_OFF)))
	var age: float = WIN_TIME - _stamp
	draw_stamp(_over, stamp_text, Vector2(size.x * 0.5, rail.y), size, age if not reduce_motion else 1.0)
