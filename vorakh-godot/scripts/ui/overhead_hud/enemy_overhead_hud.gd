class_name EnemyOverheadHud
extends Node3D
## Au-dessus de la tête : niveau coloré, vie segmentée, posture, icône d'état. Un seul panneau dessiné par shader,
## sans SubViewport : une dizaine de spectres ne coûtent que quelques appels de dessin.

enum Icon { NONE, ALERT, PARRY, DODGE, EXECUTE, GUARD, TARGET, HIDDEN, DOUBT }

const SHADER := "shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform float hp = 1.0; uniform float trail = 1.0; uniform float posture = 0.0; uniform float segments = 4.0;
uniform int icon = 0; uniform float doubt = 0.0; uniform vec3 doubt_color = vec3(1.0); uniform bool skull = false; uniform float fade = 1.0; uniform vec2 icon_at = vec2(0.3, 0.1); uniform vec2 skull_at = vec2(-0.42, 0.08); uniform int arch = 0;
float box(vec2 p, vec2 b) { vec2 d = abs(p) - b; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0); }
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0]), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1]), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -1.2); // repère : 2,0 x 1,2, y vers le haut
	vec4 c = vec4(0.0);
	vec2 q = p - vec2(0.0, -0.2);
	if (box(q, vec2(0.62, 0.055)) < 0.0) {
		float u = (q.x + 0.6) / 1.2;
		c = vec4(0.02, 0.015, 0.03, 0.8);
		if (abs(q.y) < 0.038 && u > 0.0 && u < 1.0) {
			float cut = step(0.03, fract(u * segments)) ;
			if (u < trail) { c = vec4(0.95, 0.85, 0.7, 0.9); }
			if (u < hp) { c = vec4(mix(vec3(0.62, 0.05, 0.05), vec3(0.95, 0.2, 0.13), q.y * 9.0 + 0.5), 0.97); }
			c.rgb *= mix(0.12, 1.0, cut);
		}
	}
	vec2 r = p - vec2(0.0, -0.31);
	if (box(r, vec2(0.52, 0.03)) < 0.0) {
		c = vec4(0.02, 0.015, 0.03, 0.7);
		if (abs(r.x) < 0.5 * posture && abs(r.y) < 0.018) { c = vec4(mix(vec3(0.95, 0.72, 0.25), vec3(1.4, 0.95, 0.5), smoothstep(0.7, 1.0, posture) * (0.5 + 0.5 * sin(TIME * 14.0))), 1.0); }
	}
	vec2 i = p - icon_at;
	float pulse = 0.85 + 0.15 * sin(TIME * 10.0);
	float d = 1.0; vec3 k = vec3(1.0);
	if (icon == 1) { k = vec3(1.0, 0.75, 0.2); d = min(box(i - vec2(0.0, 0.05), vec2(0.028, 0.1)), length(i + vec2(0.0, 0.11)) - 0.036); }
	else if (icon == 2) { k = vec3(1.6, 1.15, 0.35) * pulse; d = abs(abs(i.x) + abs(i.y) - 0.13) - 0.03; d = min(d, length(i) - 0.045); }
	else if (icon == 3) { k = vec3(1.7, 0.12, 0.08) * pulse; d = abs(i.x) + abs(i.y) - 0.17; d = max(d, -(min(box(vec2(i.x + i.y, i.x - i.y) * 0.707, vec2(0.02, 0.09)), box(vec2(i.x - i.y, i.x + i.y) * 0.707, vec2(0.02, 0.09))))); }
	else if (icon == 4) { k = vec3(1.35, 1.2, 1.6) * pulse; d = min(max(abs(i.x) * 3.4 + i.y - 0.08, -i.y - 0.17) , min(box(i - vec2(0.0, 0.085), vec2(0.075, 0.018)), box(i - vec2(0.0, 0.13), vec2(0.02, 0.05)))); d = max(d, i.y - 0.18); d = min(d, abs(length(i) - 0.2) - 0.012); }
	else if (icon == 5) { k = vec3(0.7, 0.85, 1.0); d = max(box(i - vec2(0.0, 0.03), vec2(0.11, 0.1)), abs(i.x) * 0.9 - i.y - 0.13); d = max(d, -(max(box(i - vec2(0.0, 0.03), vec2(0.075, 0.07)), abs(i.x) * 0.9 - i.y - 0.09))); }
	else if (icon == 7) { k = vec3(0.8, 0.8, 0.86); d = abs(length(i * vec2(1.0, 1.7)) - 0.14) - 0.02; d = min(d, length(i) - 0.04); d = min(d, box(vec2(i.x + i.y, i.x - i.y) * 0.707, vec2(0.014, 0.17))); }
	else if (icon == 6) { k = vec3(1.0, 0.25, 0.3); d = abs(length(i) - 0.12) - 0.018; d = min(d, length(i) - 0.035); }
	else if (icon == 8) { // anneau du doute, qui se remplit
		float turn = atan(i.x, i.y) / 6.28318 + 0.5;
		float rim = abs(length(i) - 0.13) - 0.03;
		k = fract(turn + 0.5) < doubt ? doubt_color : vec3(0.18);
		d = min(rim, length(i) - 0.045);
		if (length(i) < 0.07) { k = doubt_color; }
	}
	if (d < 0.02) { float a = smoothstep(0.006, -0.004, d); c = mix(vec4(0.0, 0.0, 0.0, 0.75), vec4(k, 1.0), a); }
	if (skull) {
		vec2 s = p - skull_at;
		float h = min(length(s - vec2(0.0, 0.03)) - 0.105, box(s + vec2(0.0, 0.08), vec2(0.06, 0.05)));
		h = max(h, -(min(length(vec2(abs(s.x) - 0.045, s.y - 0.02)) - 0.03, box(vec2(abs(s.x) - 0.02, s.y + 0.1), vec2(0.007, 0.03)))));
		if (h < 0.018) { c = mix(vec4(0.0, 0.0, 0.0, 0.8), vec4(1.35, 0.12, 0.08, 1.0), smoothstep(0.005, -0.004, h)); }
	}
	if (arch > 0) {
		vec2 a = p - vec2(-0.8, -0.24);
		float dia = abs(a.x) + abs(a.y);
		if (dia < 0.17) {
			c = vec4(vec3(0.05, 0.05, 0.065), 0.92);
			vec2 x1 = vec2(a.x + a.y, a.x - a.y) * 0.707;
			float e = 1.0;
			if (arch == 1) { float th = atan(a.x, a.y); e = length(a) - 0.05 - 0.035 * cos(th * 8.0); }
			else if (arch == 2) { e = max(box(a - vec2(0.0, 0.015), vec2(0.06, 0.055)), abs(a.x) * 0.9 - a.y - 0.075); }
			else if (arch == 3) { e = abs(length(a) - 0.055) - 0.008; e = min(e, min(box(a, vec2(0.008, 0.088)), box(a, vec2(0.088, 0.008)))); }
			else if (arch == 4) { e = min(box(x1, vec2(0.012, 0.085)), box(x1.yx, vec2(0.012, 0.085))); e = min(e, length(vec2(abs(a.x) - 0.05, a.y - 0.045)) - 0.032); }
			else if (arch == 5) { e = min(box(x1, vec2(0.008, 0.1)), box(x1.yx, vec2(0.008, 0.1))); e = min(e, min(box(x1 - vec2(0.0, -0.055), vec2(0.03, 0.007)), box(x1.yx - vec2(0.0, 0.055), vec2(0.03, 0.007)))); }
			else { e = max(abs(abs(a.x) * 1.0 + (a.y - 0.07) * 0.5) - 0.012, abs(a.y) - 0.07); e = min(e, box(a - vec2(0.0, -0.025), vec2(0.035, 0.008))); }
			c.rgb = mix(c.rgb, vec3(0.92, 0.88, 0.8), smoothstep(0.004, -0.004, e));
			c.rgb = mix(c.rgb, vec3(0.62, 0.6, 0.56), smoothstep(0.008, 0.002, abs(dia - 0.155)));
		}
	}
	ALBEDO = c.rgb;
	ALPHA = c.a * fade;
}"

var _ghost: Ghost
var _mat := ShaderMaterial.new()
var _panel := MeshInstance3D.new()
var _level := Label3D.new()
var _trail := 1.0
var _marked := 0.0


func setup(ghost: Ghost) -> void:
	_ghost = ghost


func _ready() -> void:
	var shader := Shader.new()
	shader.code = SHADER
	_mat.shader = shader
	_mat.render_priority = 5
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 1.2)
	_panel.mesh = quad
	_panel.material_override = _mat
	_panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_panel)
	_level.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_level.font_size = 72
	_level.outline_size = 22
	_level.pixel_size = 0.0032
	_level.render_priority = 6
	_level.outline_render_priority = 5
	_level.position = Vector3(0, 0.09, 0)
	add_child(_level)
	if _ghost.title() != "":
		_level.font_size = 52
	ACQuestDirector.target_marked.connect(func(target: Node3D, _v: bool) -> void:
		if target == _ghost:
			_marked = ACQuestDirector.eagle_pulse_duration)


func caption() -> String:
	return "Lv. %d" % _ghost.level if _ghost.title() == "" else "Lv. %d • %s" % [_ghost.level, _ghost.title()]


func icon() -> Icon:
	if _ghost.executable() and _ghost.mood != Ghost.Mood.PATROL:
		return Icon.EXECUTE
	match _ghost.mood:
		Ghost.Mood.WINDUP: return Icon.DODGE if _ghost.heavy else Icon.PARRY
		Ghost.Mood.ALERT: return Icon.ALERT
	if _ghost.mood == Ghost.Mood.PATROL and _ghost.suspicion >= 1.0:
		return Icon.DOUBT
	if _ghost.guarding:
		return Icon.GUARD
	return Icon.TARGET if ACQuestDirector.is_contract_target(_ghost) else Icon.NONE


func _process(delta: float) -> void:
	_marked -= delta
	var cam := get_viewport().get_camera_3d()
	if cam == null or not _ghost.alive():
		visible = false
		return
	var far := cam.global_position.distance_to(global_position)
	visible = far < 26.0 or _marked > 0.0
	if not visible:
		return
	global_position = _ghost.hud_position() + Vector3(0, 0.12, 0)
	# lisible de loin sans grossir de près
	scale = Vector3.ONE * clampf(far / 8.0, 0.55, 4.0 if _marked > 0.0 else 2.2)
	var hp := clampf(_ghost.hp / _ghost.max_hp, 0.0, 1.0)
	_trail = move_toward(maxf(_trail, hp), hp, delta * 0.6)
	var threat := DifficultyScaler.threat(_ghost.level, Campaign.level())
	_mat.set_shader_parameter("hp", hp)
	_mat.set_shader_parameter("trail", _trail)
	_mat.set_shader_parameter("posture", clampf(_ghost.posture / _ghost.max_posture, 0.0, 1.0))
	_mat.set_shader_parameter("segments", 4.0 + _ghost.stats["ai_tier"])
	_mat.set_shader_parameter("icon", icon())
	_mat.set_shader_parameter("doubt", _ghost.suspicion / 100.0)
	var tone := FortHud.tone(_ghost.mind())
	_mat.set_shader_parameter("doubt_color", Vector3(tone.r, tone.g, tone.b) * 1.3)
	_mat.set_shader_parameter("skull", threat["skull"])
	_mat.set_shader_parameter("fade", 1.0 if _marked > 0.0 else clampf((26.0 - far) / 6.0, 0.0, 1.0))
	_level.text = caption()
	_level.modulate = threat["color"]
	_level.no_depth_test = _marked > 0.0
	_level.offset = _offset(threat["skull"])


func _offset(skull: bool) -> Vector2:
	if _ghost.title() != "":
		return Vector2(0, 24)
	return Vector2(0 if skull else -40, 0)
