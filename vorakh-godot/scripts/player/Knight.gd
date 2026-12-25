class_name Knight
extends Node3D
## Vaelen (1,80 m) : armure, épée au dos, cape au vent, marche captée. Regarde +Z.

const CAPE_SHADER := "shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tint : source_color, filter_linear_mipmap;
uniform sampler2D weave : source_color, repeat_enable, filter_linear_mipmap_anisotropic; // laine tissée, cuite dans Blender
uniform sampler2D weave_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float lift = 0.0;
uniform float calm = 0.0; // CapeDampen : pendant un coup de hache, la cape colle au corps
uniform vec4 zone_a[2]; // fourreaux : la cape passe dessous (dos) ou en dedans (hanche)
uniform vec4 zone_b[2];
uniform float floor_y = -10000.0; // la cape s'étale au sol, elle ne le traverse pas
void vertex() {
	float t = UV.y; // 0 aux épaules, 1 aux lambeaux
	float w = sin(TIME * 2.6 + t * 5.0 + UV.x * 4.0) * 0.05 + sin(TIME * 4.1 + UV.x * 9.0) * 0.02;
	float up = lift * (1.0 - 0.8 * calm);
	w *= 1.0 - 0.75 * calm;
	VERTEX.z -= t * t * up * 1.1 + w * t * (1.0 + up);
	VERTEX.y += t * t * up * 0.62;
	VERTEX.x *= 1.0 + t * 0.25;
	for (int i = 0; i < 2; i++) {
		vec3 a = zone_a[i].xyz;
		vec3 d = zone_b[i].xyz - a;
		bool dos = zone_b[i].w < 0.5;
		vec2 p = dos ? VERTEX.xy - a.xy : VERTEX.yz - a.yz;
		vec2 e = dos ? d.xy : d.yz;
		float k = clamp(dot(p, e) / max(dot(e, e), 0.001), 0.0, 1.0);
		float near = 1.0 - smoothstep(zone_a[i].w, zone_a[i].w * 2.6, length(p - e * k));
		if (dos) { VERTEX.z = mix(VERTEX.z, max(VERTEX.z, a.z + d.z * k + 0.034), near); }
		else { VERTEX.x = mix(VERTEX.x, min(VERTEX.x, a.x + d.x * k - 0.034), near); }
	}
	float under = floor_y + 0.02 + 0.015 * sin(UV.x * 40.0) - (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	if (under > 0.0) { VERTEX += transpose(mat3(MODEL_MATRIX)) * vec3(0.0, under, 0.0); }
}
void fragment() {
	vec4 c = texture(tint, UV);
	vec2 fil = UV * vec2(2.0, 3.9);
	vec3 w = texture(weave, fil).rgb;
	if (c.a + (w.g - 0.78) * 0.5 < 0.5) { discard; } // le bord s'effiloche fil à fil
	ALBEDO = c.rgb * w * w * 1.15;
	NORMAL_MAP = texture(weave_n, fil).xyz;
	NORMAL_MAP_DEPTH = 0.9;
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}"

## Gestes d'arme captés : instant de l'impact, durée utile et vitesse de jeu.
const STRIKES := {
	&"hisse": { "hit": 0.3, "length": 0.6, "speed": 1.33 },
	&"leger1": { "hit": 0.3, "length": 0.85, "speed": 1.25 }, &"leger2": { "hit": 0.58, "length": 1.05, "speed": 1.6 },
	&"leger3": { "hit": 0.42, "length": 1.0, "speed": 1.3 }, &"lourd": { "hit": 0.62, "length": 1.45, "speed": 1.15 },
	# une main : épée longue
	&"taille": { "hit": 0.34, "length": 1.0, "speed": 1.12 }, &"revers": { "hit": 0.35, "length": 1.0, "speed": 1.12 },
	&"estoc": { "hit": 0.36, "length": 0.95, "speed": 1.05 }, &"estoc_long": { "hit": 0.62, "length": 1.2, "speed": 1.1 },
	# deux mains : espadon
	&"fauche": { "hit": 0.54, "length": 1.42, "speed": 1.25 }, &"fauche2": { "hit": 0.52, "length": 1.37, "speed": 1.25 },
	&"fendoir": { "hit": 0.68, "length": 1.6, "speed": 1.1 },
	# gestes contextuels, une main puis deux mains
	&"charge1": { "hit": 0.0, "length": 1.6, "speed": 1.0 }, &"brise1": { "hit": 0.22, "length": 1.2, "speed": 1.0 },
	&"elan1": { "hit": 0.34, "length": 1.12, "speed": 1.05 }, &"suite1": { "hit": 0.26, "length": 0.87, "speed": 1.0 },
	&"contre1": { "hit": 0.24, "length": 1.2, "speed": 1.1 }, &"cyclone1": { "hit": 0.46, "length": 1.33, "speed": 1.15 },
	&"aerien1": { "hit": 0.0, "length": 9.0, "speed": 1.5 }, &"aplomb1": { "hit": 0.1, "length": 1.07, "speed": 1.0 },
	&"charge2": { "hit": 0.0, "length": 1.6, "speed": 1.0 }, &"brise2": { "hit": 0.246, "length": 1.33, "speed": 1.0 },
	&"elan2": { "hit": 0.38, "length": 1.25, "speed": 1.05 }, &"suite2": { "hit": 0.29, "length": 0.98, "speed": 1.0 },
	&"contre2": { "hit": 0.27, "length": 1.33, "speed": 1.1 }, &"cyclone2": { "hit": 0.52, "length": 1.5, "speed": 1.15 },
	&"aerien2": { "hit": 0.0, "length": 9.0, "speed": 1.5 }, &"aplomb2": { "hit": 0.1, "length": 1.07, "speed": 1.0 },
	# le corps seul
	&"esq_g": { "hit": 0.0, "length": 0.45, "speed": 1.0 }, &"esq_d": { "hit": 0.0, "length": 0.45, "speed": 1.0 },
	&"esq_ar": { "hit": 0.0, "length": 0.5, "speed": 1.0 }, &"esq_av": { "hit": 0.0, "length": 0.47, "speed": 1.0 },
	&"parfaite": { "hit": 0.0, "length": 0.6, "speed": 1.15 }, &"roulade": { "hit": 0.0, "length": 0.72, "speed": 1.12 },
	&"demitour": { "hit": 0.0, "length": 0.42, "speed": 1.15 }, &"vacille": { "hit": 0.0, "length": 0.85, "speed": 1.7 },
	&"atterrit": { "hit": 0.0, "length": 1.2, "speed": 1.0 },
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

## Jambes : lames articulées, traînées, joints qui rougeoient au frottement.
var legs := ArticulatedLegs.new()
var biome: StringName = &"interieur"
var strain := 0.0
var low := false
var _friction: StandardMaterial3D
var _trails: Array[EmberTrail] = []
var _joints := {}
var _pending: Array = [] # [délai, os, force]
var _skid := 0.0

## Tenue de l'épée. two_hands : espadon à deux mains ; sinon épée longue, main gauche libre.
var hold := SwordHold.new()
var two_hands := false
var _long: Node3D
var _axe := WarAxe.new()
var _arms := {}
## Fourreaux : état, sockets et gestes pour sortir ou ranger la lame.
var sheath := SwordSheath.new()
var cape_calm := 0.0
## La caméra est tout près : la cape cesse de battre devant elle.
var cape_near := 0.0
## Démarche tranquille (voir StrideWarp).
var swagger := 0.0
var _calm := 0.0


func _init() -> void:
	var model := preload("res://models/vaelen.glb").instantiate() as Node3D
	add_child(model)
	sockets = HumanoidMercenaryBuilder.equip(self, model)
	_sword = model.find_child("Epee") as Node3D
	_skeleton = model.find_child("Skeleton3D") as Skeleton3D
	for node in model.find_children("*", "MeshInstance3D"):
		var mesh := (node as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var source := mesh.surface_get_material(i) as StandardMaterial3D
			(node as MeshInstance3D).set_surface_override_material(i, _friction_material() if source.resource_name == "friction" else MaterialLibrary.body(source))
	_long = model.find_child("EpeeLongue") as Node3D
	for blade: Node3D in [_sword, _long]:
		blade.owner = null
	_anim = model.find_child("AnimationPlayer") as AnimationPlayer
	for clip in _anim.get_animation_list():
		_anim.get_animation(clip).loop_mode = Animation.LOOP_NONE if STRIKES.has(StringName(clip)) else Animation.LOOP_LINEAR
	for pose: StringName in [&"garde1", &"pare1", &"garde2", &"pare2"]:
		_arms[pose] = SwordHold.arms_of(_anim.get_animation(pose))
	hold.carry_pose = (_arms[&"garde1"] as Dictionary).duplicate()
	_skeleton.add_child(hold) # avant les plaques des jambes, qui suivent la flexion finale
	_skeleton.add_child(legs)
	for bone: String in ["genouD", "genouG", "orteilsD", "orteilsG", "tassetteD", "tassetteG", "mainD"]:
		var at := BoneAttachment3D.new()
		_skeleton.add_child(at)
		at.bone_name = bone
		_joints[bone] = at
	for bone: String in ["genouD", "genouG", "tassetteD"]:
		var trail := EmberTrail.new(_joints[bone], 0.05)
		add_child(trail)
		_trails.append(trail)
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
	_cape.set_shader_parameter("weave", MaterialLibrary.texture("tissu_c"))
	_cape.set_shader_parameter("weave_n", MaterialLibrary.texture("tissu_n"))
	cloth.material_override = _cape
	cloth.custom_aabb = AABB(Vector3(-1.5, -2, -2.5), Vector3(3, 3, 3))
	back.add_child(cloth)
	sheath.setup(self)
	add_child(sheath)


static func _cape_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 28
	var ny := 30
	for j in ny + 1:
		for i in nx + 1:
			var u := float(i) / nx
			var t := float(j) / ny
			var a := (u - 0.5) * 2.0 * 1.02
			st.set_uv(Vector2(u, t))
			st.add_vertex(Vector3(sin(a) * 0.265, 0.33 - absf(u - 0.5) * 0.06 - t * 1.18, -cos(a) * 0.17 - 0.06 - t * 0.12 - (0.0125 - 0.0125 * cos(i * PI / 2.0))))
	for j in ny:
		for i in nx:
			var k := j * (nx + 1) + i
			for v: int in [k, k + 1, k + nx + 1, k + 1, k + nx + 2, k + nx + 1]:
				st.add_index(v)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## Change de posture ; l'arme change de main au geste suivant.
func stance(two: bool) -> void:
	if two == two_hands:
		return
	two_hands = two
	sheath.swap()


## Bassin et pieds : le premier passe avant la tenue de l'épée, les seconds après, et les plaques des jambes en dernier.
func warp_with(first: StrideWarp, last: GroundFeet) -> void:
	_skeleton.add_child(first)
	_skeleton.move_child(first, hold.get_index())
	_skeleton.add_child(last)
	_skeleton.move_child(last, legs.get_index())


func has_clip(clip: StringName) -> bool:
	return _anim.has_animation(clip)


func blade() -> Node3D:
	return sheath._blade()


func _stance_clip() -> StringName:
	return &"%s%d" % ["pare" if _on_guard else "garde", 2 if two_hands else 1]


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
	if v < 0.2:
		var still: StringName = _stance_clip() if (sheath.ready_to_fight() or _on_guard) and not low else &"repos"
		if _anim.current_animation != still:
			play(still)
		_anim.speed_scale = 1.0
	elif v < 5.2:
		if _anim.current_animation != &"marche" and v < 2.2:
			play(&"marche")
		elif v >= 2.2 and _anim.current_animation != &"course":
			play(&"course")
		_anim.speed_scale = v / (1.24 * (1.0 + StrideWarp.LONGER * swagger) if _anim.current_animation == &"marche" else 3.6)
	else:
		var fast: StringName = &"sprint" if v > 8.2 or v > 7.8 and _anim.current_animation == &"sprint" else &"course"
		if _anim.current_animation != fast:
			var at := _anim.current_animation_position if _anim.current_animation in [&"course", &"sprint"] else 0.0
			play(fast)
			_anim.seek(at) # même foulée, elle s'ouvre
		_anim.speed_scale = v / (4.9 if fast == &"sprint" else 4.4)
	_anim.speed_scale *= way
	_cape.set_shader_parameter("lift", maxf(clampf(v * 0.055, 0.0, 0.5), 0.2 * swagger))


## Joue un geste d'arme capté.
func strike(clip: StringName, speed: float) -> void:
	if not clip in [&"demitour", &"vacille", &"hisse"] and not (clip in SwordHold.BODY_ONLY or clip == &"roulade"):
		_drawn = maxf(_drawn, 4.0)
		sheath.force()
	_busy = STRIKES[clip]["length"] / speed
	_anim.speed_scale = 1.0
	_anim.stop(true)
	_anim.play(clip, 0.1, speed)


## Les deux mains libres, tout de suite : les lames retournent à leur place.
func stow() -> void:
	_drawn = 0.0
	_on_guard = false
	if sheath._in_hand:
		sheath._store(sheath._blade())
	sheath._go(SwordSheath.State.HOLSTERED)


## Escalade : v en m/s, négatif en descente, nul accroché.
func climb(v: float) -> void:
	_drawn = 0.0
	if _busy > 0.0:
		return
	if _anim.current_animation != &"grimpe":
		_anim.play(&"grimpe", 0.16)
	_anim.speed_scale = v / ClimbComponent.CLIP_SPEED


func stop() -> void:
	_busy = 0.0


## Le fer a heurté la pierre : le geste repart en arrière.
func recoil() -> void:
	_busy = 0.3
	_anim.speed_scale = -0.55


func _friction_material() -> StandardMaterial3D:
	_friction = StandardMaterial3D.new()
	_friction.albedo_color = Color(0.05, 0.035, 0.03)
	_friction.roughness = 0.6
	_friction.emission_enabled = true
	_friction.emission = Color(1.0, 0.30, 0.05)
	_friction.emission_energy_multiplier = 0.0
	return _friction


## En l'air : jambes repliées, prêt à recevoir.
func airborne() -> void:
	if _busy <= 0.0 and _anim.current_animation != &"chute" and not _on_guard:
		_anim.speed_scale = 1.0
		_anim.play(&"chute", 0.18)


## Réception. force : 0..1. Au-delà de 0.6, trois appuis au sol ; en dessous, un simple choc sous les pieds.
func land(force: float) -> void:
	if force < 0.6:
		_pending = [[0.0, "", force]]
		return
	var had := _drawn if sheath.state != SwordSheath.State.HOLSTERED else 0.0
	strike(&"atterrit", 1.0)
	_drawn = maxf(had, 1.4) # le poing se plante avec la lame, puis elle retourne au fourreau
	_anim.seek(0.05, true)
	strain = 1.0
	_skid = 0.32
	for t in _trails:
		t.power = 1.0
	_pending = [[0.06, "orteilsG", force], [0.09, "orteilsD", force * 0.8], [0.12, "mainD", force * 0.45]]


func joint(bone: String) -> Vector3:
	return (_joints[bone] as Node3D).global_position


## Déclenche les chocs prévus et entretient étincelles, joints rouges et traînées.
func _legs_fx(delta: float) -> void:
	var stage := get_parent().get_parent() if get_parent() is CharacterBody3D else get_parent()
	for hit: Array in _pending:
		hit[0] -= delta
		if hit[0] > 0.0:
			continue
		var at := joint(hit[1]) if hit[1] != "" else global_position
		at.y = global_position.y
		var skid := global_basis.z * (0.7 if hit[1] == "orteilsG" else -0.5 if hit[1] == "orteilsD" else 0.0)
		ImpactFx.ground(stage, at, hit[2], biome, skid)
		if hit[1] == "orteilsG":
			for bone: String in ["genouG", "genouD"]:
				ImpactFx.sparks(stage, joint(bone) + global_basis.z * 0.06, 46, global_basis.z + Vector3.UP * 0.4, 95.0, 4.2, 0.6)
			ImpactFx.sparks(stage, joint("tassetteD"), 18, Vector3.UP - global_basis.z, 60.0, 2.6, 0.7)
	_pending = _pending.filter(func(h: Array) -> bool: return h[0] > 0.0)
	if _skid > 0.0:
		_skid -= delta
		if Engine.get_process_frames() % 2 == 0:
			var toe := joint("orteilsD")
			ImpactFx.sparks(stage, Vector3(toe.x, global_position.y + 0.03, toe.z), 9, Vector3.UP * 0.5 - global_basis.z, 40.0, 4.6, 0.5)
	# un genou qui plie vite sous charge fait rougir ses joints
	var fast := maxf(legs.speed[0], legs.speed[1])
	strain = maxf(move_toward(strain, 0.0, delta * 0.9), smoothstep(13.0, 24.0, fast) * 0.5)
	_friction.emission_energy_multiplier = strain * strain * 2.4


func guard(on: bool) -> void:
	_on_guard = on
	if on:
		_drawn = maxf(_drawn, 4.0)
		sheath.force()


## Un danger approche : il dégaine. Plus rien : il range, après un temps.
func armed(on: bool) -> void:
	if on:
		_drawn = maxf(_drawn, 2.5)


func _process(delta: float) -> void:
	_busy -= delta
	_drawn -= delta
	_calm = move_toward(_calm, maxf(cape_calm, cape_near), delta * 6.0)
	_cape.set_shader_parameter("calm", _calm)
	_hold_sword(delta)
	legs.crouch = move_toward(legs.crouch, 1.0 if low and _busy <= 0.0 and not _on_guard else 0.0, delta * 5.0)
	_legs_fx(delta)


## Ce que la main tient, et ce que les pieds font.
func _hold_sword(delta: float) -> void:
	sheath.ask(_drawn > 0.0, _busy > 0.0 or _on_guard)
	sheath.riding = _anim.current_animation == &"selle"
	sheath.rolling = _anim.current_animation == &"roulade"
	sheath.step(delta)
	var out := sheath._in_hand
	if is_inside_tree():
		var z := sheath.zones()
		_cape.set_shader_parameter("zone_a", z[0])
		_cape.set_shader_parameter("zone_b", z[1])
		_cape.set_shader_parameter("floor_y", global_position.y)
	var now := StringName(_anim.current_animation)
	hold.clip = now
	hold.two_hands = two_hands and now != &"atterrit" and now != &"chute" and now != &"bond" and now != &"selle" and now != &"roulade"
	hold.armed = move_toward(hold.armed, 1.0 if out else 0.0, delta * 6.0)
	hold.plant = now in SwordHold.OWN_WRIST and not now in SwordHold.TRAVEL
	var walking := out and (_busy <= 0.0 and now in [&"marche", &"course", &"sprint", &"repos"] or now in SwordHold.BODY_ONLY)
	hold.carry = move_toward(hold.carry, 1.0 if walking else 0.0, delta * 6.0)
	var goal: Dictionary = _arms[_stance_clip()]
	for bone: String in goal:
		hold.carry_pose[bone] = (hold.carry_pose[bone] as Quaternion).slerp(goal[bone], 1.0 - exp(-delta * 10.0))
