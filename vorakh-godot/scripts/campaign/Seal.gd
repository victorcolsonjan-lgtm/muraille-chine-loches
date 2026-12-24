class_name Seal
extends StaticBody3D
## Sceau de la Convergence : voile de runes qui bloque un passage tant que l'histoire ne l'ouvre pas.
## Il dit toujours pourquoi il est fermé et quelle quête l'ouvre.

const SHADER := "shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform float open : hint_range(0.0, 1.0) = 0.0;
uniform vec2 span = vec2(6.0, 6.0);
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void fragment() {
	vec2 p = UV * span;
	vec2 g = p * vec2(1.6, 1.1) + vec2(0.0, TIME * 0.12);
	vec2 id = floor(g); vec2 f = fract(g) - 0.5;
	float k = h(id);
	float bar = step(abs(f.x + (k - 0.5) * 0.3), 0.035) * step(abs(f.y), 0.32);
	float arm = step(abs(f.y - (h(id + 3.0) - 0.5) * 0.5 - f.x * (k - 0.5) * 2.0), 0.035) * step(abs(f.x), 0.24);
	float rune = max(bar, arm) * (0.35 + 0.65 * sin(TIME * 1.3 + k * 30.0) * 0.5 + 0.3);
	float edge = smoothstep(0.12, 0.0, min(min(UV.x, 1.0 - UV.x), 1.0 - UV.y));
	float mist = 0.10 + 0.07 * sin(p.y * 2.0 - TIME * 1.1 + sin(p.x * 1.7 + TIME * 0.6) * 1.5);
	float burn = h(floor(p * 9.0));
	if (burn < open) { discard; }
	ALBEDO = (vec3(0.52, 0.22, 1.0) * (mist + edge * 0.8) + vec3(0.85, 0.6, 1.0) * rune * 0.9) * (1.0 + open * 3.0);
}"

var seal_id := ""
var level_needed := 1
var quests_needed: Array = []
var leads_to := ""
var size := Vector3(6, 6, 1)
var is_open := false

var _mat := ShaderMaterial.new()
var _shape := CollisionShape3D.new()
var _light := OmniLight3D.new()
var _quiet := 0.0


static func make(id: String, data: Dictionary) -> Seal:
	var s := Seal.new()
	s.name = "Sceau_" + id
	s.seal_id = id
	s.position = data["pos"]
	s.rotation.y = data.get("yaw", 0.0)
	s.size = data["size"]
	s.level_needed = data["level"]
	s.quests_needed = data["quests"]
	s.leads_to = data["to"]
	return s


func _ready() -> void:
	add_to_group(&"seals")
	collision_layer = 1
	var form := BoxShape3D.new()
	form.size = size
	_shape.shape = form
	_shape.position.y = size.y / 2
	add_child(_shape)
	var shader := Shader.new()
	shader.code = SHADER
	_mat.shader = shader
	_mat.set_shader_parameter("span", Vector2(size.x, size.y))
	var veil := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(size.x, size.y)
	veil.mesh = quad
	veil.material_override = _mat
	veil.position.y = size.y / 2
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(veil)
	_light.light_color = Color(0.6, 0.35, 1.0)
	_light.light_energy = 2.4
	_light.omni_range = 9.0
	_light.position.y = 2.2
	add_child(_light)
	QuestManager.quest_resolved.connect(func(_i: StringName, _c: StringName) -> void: refresh.call_deferred(true))
	refresh(false)


func reason() -> String:
	return Campaign.missing(level_needed, quests_needed)


func refresh(animated: bool) -> void:
	var now := reason() == ""
	if now == is_open:
		visible = not is_open or visible
		return
	is_open = now
	_shape.set_deferred(&"disabled", is_open)
	if not is_open:
		visible = true
		_mat.set_shader_parameter("open", 0.0)
	elif animated:
		var t := create_tween()
		t.tween_method(func(v: float) -> void: _mat.set_shader_parameter("open", v), 0.0, 1.0, 3.0)
		t.parallel().tween_property(_light, ^"light_energy", 0.0, 3.0)
		t.tween_callback(hide)
	else:
		visible = false


func _physics_process(delta: float) -> void:
	_quiet -= delta
	if is_open or _quiet > 0.0:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	var p := to_local(player.global_position)
	if absf(p.x) < size.x / 2 + 1.5 and absf(p.z) < 3.4 and absf(p.y) < 4.0:
		_quiet = 9.0
		QuestManager.message.emit("Le sceau vers %s reste fermé.\n%s" % [leads_to, reason()])
