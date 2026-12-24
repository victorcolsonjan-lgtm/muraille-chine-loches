class_name EmberTrail
extends MeshInstance3D
## Traînée de braise derrière une articulation. `power` (0..1) règle son éclat ; à 0 elle s'éteint et ne coûte rien.

const CODE := "shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D masks : repeat_enable, filter_linear_mipmap;
uniform float power = 1.0;
void fragment() {
	float n = texture(masks, vec2(UV.x * 0.5 - TIME * 0.9, UV.y * 0.22)).r;
	float body = smoothstep(0.0, 0.5, UV.y) * smoothstep(1.0, 0.5, UV.y);
	float life = 1.0 - UV.x;
	float core = pow(body, 3.0) * life;
	ALBEDO = mix(vec3(1.0, 0.22, 0.02), vec3(3.4, 1.7, 0.5), core);
	ALPHA = clamp(body * life * smoothstep(0.25, 0.75, n + life * 0.35), 0.0, 1.0) * power;
}"
const SPAN := 0.26

var source: Node3D
var width := 0.075
var power := 0.0

var _points: Array = [] # [position, âge]
var _im := ImmediateMesh.new()
var _mat := ShaderMaterial.new()


func _init(from: Node3D, w: float) -> void:
	source = from
	width = w
	top_level = true
	mesh = _im
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	_mat.shader = ImpactFx._once("trainee", func() -> Shader:
		var s := Shader.new()
		s.code = CODE
		return s)
	_mat.set_shader_parameter("masks", MaterialLibrary.texture("masques"))
	material_override = _mat
	custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400))


func _process(delta: float) -> void:
	power = move_toward(power, 0.0, delta * 1.4)
	for p: Array in _points:
		p[1] += delta
	while not _points.is_empty() and _points[-1][1] > SPAN:
		_points.pop_back()
	_im.clear_surfaces()
	visible = power > 0.02
	if not visible or MaterialLibrary.quality() == 0:
		_points.clear()
		return
	global_transform = Transform3D.IDENTITY
	_points.push_front([source.global_position, 0.0])
	var cam := get_viewport().get_camera_3d()
	if _points.size() < 3 or cam == null:
		return
	_mat.set_shader_parameter("power", power)
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _points.size():
		var at: Vector3 = _points[i][0]
		var along: Vector3 = _points[mini(i + 1, _points.size() - 1)][0] - _points[maxi(i - 1, 0)][0]
		var side: Vector3 = along.cross(cam.global_position - at).normalized() * width * (1.0 - 0.35 * _points[i][1] / SPAN)
		var u: float = _points[i][1] / SPAN
		_im.surface_set_uv(Vector2(u, 0))
		_im.surface_add_vertex(at + side)
		_im.surface_set_uv(Vector2(u, 1))
		_im.surface_add_vertex(at - side)
	_im.surface_end()
