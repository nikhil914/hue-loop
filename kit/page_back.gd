class_name PageBack
extends ColorRect
## Page background: a two-colour gradient with soft paint tiles drifting across it.

const CODE: String = """
shader_type canvas_item;
uniform vec4 top_color : source_color;
uniform vec4 bottom_color : source_color;
uniform float aspect = 1.78;
uniform float drift = 0.0;
void fragment() {
	vec3 c = mix(top_color.rgb, bottom_color.rgb, smoothstep(0.0, 1.0, UV.y));
	vec2 p = vec2(UV.x, UV.y * aspect);
	p = mat2(vec2(0.906, 0.423), vec2(-0.423, 0.906)) * p * 3.4 + vec2(drift, -drift * 0.6);
	vec2 id = floor(p);
	vec2 q = abs(fract(p) - 0.5);
	float pick = fract(sin(dot(mod(id, 64.0), vec2(12.9898, 78.233))) * 43.7585);
	float half_size = 0.2 + 0.16 * pick;
	float d = length(max(q - half_size + 0.1, 0.0)) - 0.1;
	c += vec3(0.055, 0.05, 0.075) * smoothstep(0.02, -0.01, d) * step(0.45, pick) * (1.0 - UV.y * 0.6);
	COLOR = vec4(c, 1.0);
}
"""

static var _shader: Shader

var still: bool = false
var _drift: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = _shader
	material = m
	tint(Ui.PAGE_TOP, Ui.PAGE_BOTTOM)
	resized.connect(func() -> void: m.set_shader_parameter("aspect", size.y / maxf(size.x, 1.0)))


func tint(top: Color, bottom: Color) -> void:
	(material as ShaderMaterial).set_shader_parameter("top_color", top)
	(material as ShaderMaterial).set_shader_parameter("bottom_color", bottom)


func _process(delta: float) -> void:
	if still:
		return
	_drift = fmod(_drift + delta * 0.035, 640.0)
	(material as ShaderMaterial).set_shader_parameter("drift", _drift)
