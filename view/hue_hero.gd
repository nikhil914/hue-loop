class_name HueHero
extends Control
## Title art in 3D: a paint roller riding a belt loop round a small painted canvas.
## Rendered in its own small SubViewport, only while shown.

const COLORS: Array[Color] = [Color("#ef5350"), Color("#ffa040"), Color("#ffd84d"), Color("#5cc56b"), Color("#4f8ff0"), Color("#ad6fe8")]
const RADIUS: float = 1.55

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
	cam.size = 4.6
	cam.rotation = Vector3(-deg_to_rad(50.0), 0, 0)
	cam.position = Vector3(0, sin(deg_to_rad(50.0)), cos(deg_to_rad(50.0))) * 20.0
	cam.current = true
	_view.add_child(cam)
	var belt: MeshInstance3D = _mesh(MeshKit.ring(RADIUS - 0.3, RADIUS + 0.3, 48), Color("#1f2229"))
	belt.position.y = 0.02
	for y: int in 3:
		for x: int in 3:
			var tile: MeshInstance3D = _mesh(MeshKit.rounded_box(Vector3(0.58, 0.2, 0.58), 0.07, 2, true), COLORS[(x + y * 2) % COLORS.size()])
			tile.position = Vector3((x - 1) * 0.64, 0.1, (y - 1) * 0.64)
	_roller = Node3D.new()
	_view.add_child(_roller)
	var sleeve: MeshInstance3D = MeshInstance3D.new()
	sleeve.mesh = MeshKit.chamfer_cylinder(0.24, 0.8, 0.07, 18)
	_sleeve_mat = _material(COLORS[0])
	sleeve.material_override = _sleeve_mat
	sleeve.rotation = Vector3(0, 0, PI * 0.5)
	_roller.add_child(sleeve)
	var handle: MeshInstance3D = MeshInstance3D.new()
	handle.mesh = MeshKit.roller_handle()
	handle.material_override = _material(Color.WHITE)
	handle.rotation = Vector3(-0.35, 0, 0)
	_roller.add_child(handle)
	resized.connect(_layout)
	_layout()
	_place()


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
	var a: float = _t * 0.9
	var p: Vector3 = Vector3(cos(a), 0, sin(a)) * RADIUS
	_roller.position = p + Vector3(0, 0.3 + 0.03 * sin(_t * 9.0), 0)
	var tangent: Vector3 = Vector3(-sin(a), 0, cos(a))
	_roller.basis = Basis(tangent, Vector3.UP, tangent.cross(Vector3.UP))
	_sleeve_mat.albedo_color = COLORS[int(a / TAU * COLORS.size()) % COLORS.size()] if not still else COLORS[4]
