class_name MercenaryBody
extends Being
## Corps d'un mercenaire : silhouette sculptée sur le squelette de Vaelen, donc ses gestes captés aussi.

static var _moves: AnimationLibrary
static var _skins := {}

## Clip d'attaque choisi par l'IA, et temps voulu avant l'impact.
var strike_clip := &"leger1"
var strike_time := 0.6

var _meshes: Array[MeshInstance3D] = []
var _flash := StandardMaterial3D.new()
var _busy := &""
var _busy_left := 0.0
var _hit_in := 0.0


func _ready() -> void:
	var model := (load("res://models/mercs/%s.glb" % kind) as PackedScene).instantiate() as Node3D
	model.name = "Modele"
	add_child(model)
	sockets = HumanoidMercenaryBuilder.equip(self, model)
	_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flash.albedo_color = Color(1, 0.35, 0.2, 0)
	for node in model.find_children("*", "MeshInstance3D"):
		var m := node as MeshInstance3D
		_meshes.append(m)
		for i in m.mesh.get_surface_count():
			m.set_surface_override_material(i, _skin(m.mesh.surface_get_material(i) as StandardMaterial3D))
	if _moves == null:
		var source := (load("res://models/vaelen.glb") as PackedScene).instantiate()
		_moves = (source.find_child("AnimationPlayer") as AnimationPlayer).get_animation_library(&"").duplicate(true)
		source.free()
		for clip in _moves.get_animation_list():
			_moves.get_animation(clip).loop_mode = Animation.LOOP_LINEAR if clip in [&"repos", &"marche", &"course", &"garde", &"vacille", &"vise"] else Animation.LOOP_NONE
	player = AnimationPlayer.new()
	model.add_child(player)
	player.root_node = NodePath("..")
	player.add_animation_library(&"", _moves)
	player.play(&"repos")
	player.seek(randf() * 3.0)


static func _skin(source: StandardMaterial3D) -> StandardMaterial3D:
	var slot := source.resource_name
	if _skins.has(slot):
		return _skins[slot]
	var mat := source.duplicate() as StandardMaterial3D
	mat.vertex_color_use_as_albedo = true
	if slot == "lueur":
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(2.6, 2.1, 1.6)
	else:
		mat.albedo_color = Color.WHITE * (1.25 if slot == "acier" else 0.95)
		mat.normal_enabled = true
		mat.normal_texture = InteriorBuilder._noise(true)
		mat.normal_scale = { "tissu": 1.0, "cuir": 0.85, "acier": 0.35, "chair": 0.18, "poil": 0.7 }.get(slot, 0.45)
		mat.metallic_specular = 0.4
		if slot == "chair":
			mat.rim_enabled = true
			mat.rim = 0.25
			mat.rim_tint = 0.8
	_skins[slot] = mat
	return mat


## Main droite, d'où partent carreaux et bombes.
func hand(socket := "hand_r") -> Vector3:
	return (sockets[socket] as Node3D).global_position


func set_vanish(v: float) -> void:
	for m in _meshes:
		m.transparency = v


func set_hurt(v: float) -> void:
	_flash.albedo_color.a = v * 0.5
	for m in _meshes:
		m.material_overlay = _flash if v > 0.01 else null


## Traduit les états communs des adversaires en gestes captés.
func gesture(clip: StringName, _restart := false) -> void:
	_busy_left = INF
	match clip:
		&"attack", &"attack_heavy":
			var k: Dictionary = Knight.STRIKES.get(strike_clip, { "hit": 0.6, "length": 1.1, "speed": 1.0 })
			_hit_in = strike_time
			_play(strike_clip, float(k["hit"]) / strike_time, 0.12)
			_busy_left = strike_time + (float(k["length"]) - float(k["hit"])) / 1.2
		&"guard": _play(&"garde", 1.0, 0.18)
		&"broken": _play(&"vacille", 1.0, 0.15)
		&"executed": _play(&"meurt", 1.15, 0.08)
		&"aim": _play(&"vise", 1.0, 0.2)
		&"glitch_twitch":
			_play(&"vacille", 1.6, 0.06)
			_busy_left = 0.45
		_: _busy_left = 0.0


func _play(clip: StringName, speed: float, blend: float) -> void:
	_busy = clip
	player.speed_scale = 1.0
	player.stop(true)
	player.play(clip, blend, speed)


func _process(delta: float) -> void:
	_busy_left -= delta
	if _hit_in > 0.0:
		_hit_in -= delta
		if _hit_in <= 0.0: # après l'armement lent, la lame file
			player.play(_busy, -1, 1.25)


## Vitesse dans le repère du corps : +Z devant.
func walk(v: Vector3) -> void:
	if _busy_left > 0.0:
		return
	var s := Vector2(v.x, v.z).length()
	var clip := &"repos" if s < 0.25 else (&"marche" if s < 2.4 else &"course")
	if player.current_animation != clip:
		player.play(clip, 0.22)
	player.speed_scale = 1.0 if s < 0.25 else (s / (1.24 if s < 2.4 else 3.9)) * (-1.0 if v.z < -0.5 else 1.0)
