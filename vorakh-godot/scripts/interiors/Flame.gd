class_name Flame
extends Node3D
## Flamme animée, braises et lumière vacillante, avec fumée facultative.

var _light: OmniLight3D
var _energy := 2.0
var _sheet: MeshInstance3D

static var _shader: Shader
static var _fires := {}
const FIRE := "shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec3 tint : source_color;
instance uniform float seed;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return n(p) * 0.55 + n(p * 2.1 + 3.7) * 0.3 + n(p * 4.3 + 9.1) * 0.15; }
void vertex() { // tourne autour de l'axe vertical pour faire face
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 to = CAMERA_POSITION_WORLD - at; to.y = 0.0; to = normalize(to + vec3(0.0001));
	mat4 m = mat4(vec4(cross(vec3(0, 1, 0), to), 0), vec4(0, 1, 0, 0), vec4(to, 0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
}
void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	float t = TIME * 1.5 + seed;
	p.x += (fbm(vec2(p.x * 3.0 + seed, p.y * 2.4 - t * 1.6)) - 0.5) * 0.42 * p.y;
	float w = 0.27 * pow(max(0.0, 1.0 - p.y), 0.75) * smoothstep(-0.03, 0.16, p.y) + 0.01;
	float body = 1.0 - abs(p.x) / w;
	float lick = fbm(vec2(p.x * 7.0 + seed, p.y * 3.2 - t * 2.4));
	float f = clamp(body * 1.1 + (lick - 0.52) * 2.1 - p.y * 0.55, 0.0, 1.0);
	f *= smoothstep(0.0, 0.10, p.y) * smoothstep(1.0, 0.7, p.y);
	vec3 c = mix(tint * vec3(1.0, 0.35, 0.18), tint, smoothstep(0.0, 0.4, f));
	c = mix(c, mix(tint, vec3(1.0, 0.92, 0.66), 0.75), smoothstep(0.45, 0.95, f));
	ALBEDO = c * f * 3.2;
	ALPHA = f;
}"
var _time := randf() * 20.0


func setup(size: float, color: Color, smoke: bool) -> void:
	_sheet = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.25, 1.9) * size
	quad.center_offset = Vector3(0, 0.78 * size, 0)
	_sheet.mesh = quad
	_sheet.material_override = _fire_material(color)
	_sheet.set_instance_shader_parameter("seed", randf() * 40.0)
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sheet)
	# braises qui s'envolent
	var sparks := CPUParticles3D.new()
	sparks.amount = 9
	sparks.lifetime = 1.5
	sparks.mesh = InteriorBuilder.unit_mesh("gem")
	sparks.material_override = InteriorBuilder.glow_material(color, 4.0)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.22 * size
	sparks.direction = Vector3.UP
	sparks.spread = 22.0
	sparks.gravity = Vector3(0.2, 0.5, 0)
	sparks.initial_velocity_min = 0.6 * size
	sparks.initial_velocity_max = 1.5 * size
	sparks.scale_amount_min = 0.008
	sparks.scale_amount_max = 0.02
	sparks.visibility_range_end = 30.0
	add_child(sparks)
	_energy = 4.6 + size * 2.4
	_light = OmniLight3D.new()
	_light.light_color = color.lerp(Color(1.0, 0.92, 0.72), 0.4)
	_light.omni_range = 9.0 + size * 5.5
	_light.omni_attenuation = 1.2
	_light.position.y = 0.7 * size
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 45.0
	_light.add_to_group(&"feux")
	add_child(_light)
	if smoke:
		var p := CPUParticles3D.new()
		p.amount = 22
		p.lifetime = 5.0
		p.preprocess = 5.0
		p.mesh = InteriorBuilder.unit_mesh("rock")
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.3, 0.28, 0.28, 0.22)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		p.material_override = m
		p.direction = Vector3.UP
		p.spread = 9.0
		p.gravity = Vector3(0.15, 0.25, 0)
		p.initial_velocity_min = 1.0 * size
		p.initial_velocity_max = 1.7 * size
		p.scale_amount_min = 0.5 * size
		p.scale_amount_max = 1.5 * size
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 0.9))
		fade.set_color(1, Color(1, 1, 1, 0))
		p.color_ramp = fade
		p.position.y = size
		add_child(p)


func _process(delta: float) -> void:
	_time += delta
	_light.light_energy = _energy * (0.88 + 0.12 * sin(_time * 9.0) * sin(_time * 5.3))


static func _fire_material(color: Color) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = FIRE
	if not _fires.has(color):
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("tint", color)
		_fires[color] = m
	return _fires[color]
