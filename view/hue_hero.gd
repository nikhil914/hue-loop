class_name HueHero
extends Control
## Title art in 3D: a paint roller riding a belt loop round a small painted canvas.
## Rendered in its own small SubViewport, only while shown.

const COLORS: Array[Color] = [Color("#ef5350"), Color("#ffa040"), Color("#ffd84d"), Color("#5cc56b"), Color("#4f8ff0"), Color("#ad6fe8")]
const RADIUS: float = 1.42
const SLEEVE_L: float = 0.74

var still: bool = false

var _view: SubViewport
var _roller: Node3D
var _sleeve_mat: StandardMaterial3D
var _t: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_2X
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_view.gui_disable_input = true
	add_child(_view)
	var tex: TextureRect = TextureRect.new()
	tex.texture = _view.get_texture()
	tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tex)
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#f4f1ee")
	env.ambient_light_energy = 0.2
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	_view.add_child(we)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -145.0, 0.0)
	sun.light_energy = 0.52
	_view.add_child(sun)
	var cam: Camera3D = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.5
	cam.rotation = Vector3(-deg_to_rad(50.0), 0, 0)
	cam.position = Vector3(0, sin(deg_to_rad(50.0)), cos(deg_to_rad(50.0))) * 20.0
	cam.current = true
	_view.add_child(cam)
	_mesh(_loop_mesh(), Color.WHITE)
	for y: int in 3:
		for x: int in 3:
			var tile: MeshInstance3D = _mesh(MeshKit.tile(0.56, 0.17, 3, 2), COLORS[(x + y * 2) % COLORS.size()])
			tile.position = Vector3((x - 1) * 0.6, 0.2, (y - 1) * 0.6)
	_roller = Node3D.new()
	_view.add_child(_roller)
	var sleeve: MeshInstance3D = MeshInstance3D.new()
	sleeve.mesh = MeshKit.sleeve(0.26, SLEEVE_L, 18, 0)
	_sleeve_mat = _material(COLORS[0])
	sleeve.material_override = _sleeve_mat
	# The sleeve's bright side is +X: turn it up.
	sleeve.rotation = Vector3(0, 0, PI * 0.5)
	_roller.add_child(sleeve)
	var handle: MeshInstance3D = MeshInstance3D.new()
	handle.mesh = MeshKit.roller_frame(SLEEVE_L, 12)
	handle.material_override = _material(Color.WHITE)
	handle.rotation = Vector3(HueStage3D.HANDLE_TILT, 0, 0)
	_roller.add_child(handle)
	resized.connect(_layout)
	_layout()
	_place()


## Wooden disc, sunk belt with chevrons and the canvas block the tiles sit on, as one mesh.
func _loop_mesh() -> ArrayMesh:
	var wood: Color = Color("#8a6244")
	var flat: Basis = Basis.IDENTITY
	var parts: Array[Array] = [
		[MeshKit.chamfer_cylinder(RADIUS + 0.42, 0.24, 0.05, 48), Transform3D(flat, Vector3(0, -0.12, 0)), wood],
		[MeshKit.ring(RADIUS - 0.3, RADIUS + 0.3, 48), Transform3D(flat, Vector3(0, 0.01, 0)), Color("#2b2f3a")],
		[MeshKit.rounded_box(Vector3(1.92, 0.2, 1.92), 0.08, 2, true), Transform3D(flat, Vector3(0, 0.02, 0)), Color("#262b3a")],
	]
	var mark: ArrayMesh = MeshKit.extruded("chevron", PackedVector2Array([Vector2(-0.12, -0.16), Vector2(-0.03, -0.16), Vector2(0.08, 0.0), Vector2(-0.03, 0.16), Vector2(-0.12, 0.16), Vector2(-0.01, 0.0)]), 0.01)
	for i: int in 16:
		var a: float = TAU * i / 16.0
		parts.append([mark, Transform3D(Basis(Vector3.UP, PI * 0.5 - a), Vector3(cos(a), 0.0, sin(a)) * RADIUS + Vector3(0, 0.015, 0)), Color("#4d5568")])
	return MeshKit.merged(parts)


func _mesh(mesh: Mesh, col: Color) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _material(col)
	_view.add_child(mi)
	return mi


func _material(col: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_color = col
	m.roughness = 0.75
	m.metallic_specular = 0.3
	return m


func _layout() -> void:
	if _view != null and size.y > 1.0:
		_view.size = Vector2i(int(size.y * 1.1), int(size.y))


func _process(delta: float) -> void:
	if still:
		return
	_t += delta
	_place()


func _place() -> void:
	# Same way round as the belt in play, with the handle on the outside.
	var turn: float = _t * 0.9
	var a: float = -turn
	var p: Vector3 = Vector3(cos(a), 0, sin(a)) * RADIUS
	_roller.position = p + Vector3(0, 0.3 + 0.03 * sin(_t * 9.0), 0)
	var tangent: Vector3 = Vector3(sin(a), 0, -cos(a))
	_roller.basis = Basis(tangent, Vector3.UP, tangent.cross(Vector3.UP))
	_sleeve_mat.albedo_color = COLORS[int(turn / TAU * COLORS.size()) % COLORS.size()] if not still else COLORS[4]
