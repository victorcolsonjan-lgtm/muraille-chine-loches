class_name Knight
extends Node3D
## Vaelen (1,80 m) : armure, épée au dos, cape au vent, marche captée. Regarde +Z.

const GRIP := 38.0
const CAPE_SHADER := "shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tint : source_color, filter_linear_mipmap;
uniform float lift = 0.0;
void vertex() {
	float t = 1.0 - UV.y;
	float w = sin(TIME * 2.6 + t * 5.0 + UV.x * 4.0) * 0.05 + sin(TIME * 4.1 + UV.x * 9.0) * 0.02;
	VERTEX.z -= t * t * lift * 1.1 + w * t * (1.0 + lift);
	VERTEX.y += t * t * lift * 0.62;
	VERTEX.x *= 1.0 + t * 0.25;
}
void fragment() {
	vec4 c = texture(tint, UV);
	if (c.a < 0.5) { discard; }
	ALBEDO = c.rgb * 0.75;
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}"

## Gestes d'arme captés : instant de l'impact, durée utile et vitesse de jeu.
const STRIKES := {
	&"leger1": { "hit": 0.3, "length": 0.85, "speed": 1.25 }, &"leger2": { "hit": 0.58, "length": 1.05, "speed": 1.6 },
	&"leger3": { "hit": 0.42, "length": 1.0, "speed": 1.3 }, &"lourd": { "hit": 0.62, "length": 1.45, "speed": 1.15 },
	&"parade": { "hit": 0.0, "length": 0.7, "speed": 1.5 }, &"bond": { "hit": 0.0, "length": 0.9, "speed": 1.7 },
}

## Points d'attache communs à tous les personnages.
var sockets := {}

var _anim: AnimationPlayer
var _cape: ShaderMaterial
var _skeleton: Skeleton3D
var _sword: Node3D
var _drawn := 0.0
var _busy := 0.0
var _on_guard := false


func _init() -> void:
	var model := preload("res://models/vaelen.glb").instantiate() as Node3D
	add_child(model)
	sockets = HumanoidMercenaryBuilder.equip(self, model)
	_sword = model.find_child("Epee") as Node3D
	_sword.visible = false # au repos, il la porte au dos
	_skeleton = model.find_child("Skeleton3D") as Skeleton3D
	for node in model.find_children("*", "MeshInstance3D"):
		var mesh := (node as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			(node as MeshInstance3D).set_surface_override_material(i, MaterialLibrary.body(mesh.surface_get_material(i) as StandardMaterial3D))
	# l'épée suit la main, lame inclinée vers l'avant du poing
	var hand: Node3D = sockets["hand_r"]
	_sword.get_parent().remove_child(_sword)
	_sword.owner = null
	hand.add_child(_sword)
	_sword.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(GRIP)), Vector3(0, -0.06, 0.02))
	_anim = model.find_child("AnimationPlayer") as AnimationPlayer
	for clip in _anim.get_animation_list():
		_anim.get_animation(clip).loop_mode = Animation.LOOP_NONE if STRIKES.has(StringName(clip)) else Animation.LOOP_LINEAR
	var back := BoneAttachment3D.new()
	_skeleton.add_child(back)
	back.bone_name = "haut"
	var cloth := MeshInstance3D.new()
	cloth.mesh = _cape_mesh()
	_cape = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = CAPE_SHADER
	_cape.shader = shader
	_cape.set_shader_parameter("tint", preload("res://models/cape_vaelen.webp"))
	cloth.material_override = _cape
	cloth.custom_aabb = AABB(Vector3(-1.5, -2, -2.5), Vector3(3, 3, 3))
	back.add_child(cloth)


static func _cape_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 14
	var ny := 12
	for j in ny + 1:
		for i in nx + 1:
			var u := float(i) / nx
			var t := float(j) / ny
			var a := (u - 0.5) * 2.0 * 1.02
			st.set_uv(Vector2(u, 1.0 - t))
			st.add_vertex(Vector3(sin(a) * 0.265, 0.33 - absf(u - 0.5) * 0.06 - t * 1.18, -cos(a) * 0.17 - 0.06 - t * 0.12 - (0.025 if i % 2 else 0.0)))
	for j in ny:
		for i in nx:
			var k := j * (nx + 1) + i
			for v: int in [k, k + 1, k + nx + 1, k + 1, k + nx + 2, k + nx + 1]:
				st.add_index(v)
	st.generate_normals()
	return st.commit()


func play(clip: StringName) -> void:
	_anim.play(clip, 0.25)


func match_speed(scale_factor: float) -> void:
	_anim.speed_scale = scale_factor
	if _anim.current_animation == &"selle":
		_cape.set_shader_parameter("lift", clampf(scale_factor - 0.35, 0.0, 0.8) + 0.12)


## Marche au sol à la vitesse v (m/s), négative à reculons.
func walk(v: float) -> void:
	if _busy > 0.0:
		return
	var way := signf(v) if v != 0.0 else 1.0
	v = absf(v)
	if _on_guard:
		if _anim.current_animation != &"garde":
			play(&"garde")
		_anim.speed_scale = 1.0
		return
	if v < 0.2:
		if _anim.current_animation != &"repos":
			play(&"repos")
		_anim.speed_scale = 1.0
	elif v < 5.2:
		if _anim.current_animation != &"marche" and v < 2.2:
			play(&"marche")
		elif v >= 2.2 and _anim.current_animation != &"course":
			play(&"course")
		_anim.speed_scale = v / (1.24 if _anim.current_animation == &"marche" else 3.6)
	else:
		if _anim.current_animation != &"course":
			play(&"course")
		_anim.speed_scale = v / 4.4
	_anim.speed_scale *= way
	_cape.set_shader_parameter("lift", clampf(v * 0.055, 0.0, 0.5))


## Joue un geste d'arme capté.
func strike(clip: StringName, speed: float) -> void:
	_drawn = 5.0
	_busy = STRIKES[clip]["length"] / speed
	_anim.speed_scale = 1.0
	_anim.stop(true)
	_anim.play(clip, 0.1, speed)


func stop() -> void:
	_busy = 0.0


func guard(on: bool) -> void:
	_on_guard = on
	if on:
		_drawn = 5.0


## Épée au poing tant qu'un spectre le chasse.
func armed(on: bool) -> void:
	if on:
		_drawn = maxf(_drawn, 2.0)


func _process(delta: float) -> void:
	_busy -= delta
	_drawn -= delta
	_sword.visible = _drawn > 0.0
