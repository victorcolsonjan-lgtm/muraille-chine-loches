class_name Being
extends Node3D
## Corps d'une créature sculptée (models/etres) : matières, pièces articulées, animations et machine à états.
## Les clips portent les noms attendus par NpcMotion : idle_breathe, hover_drift, quest_beckon, talk_gesticulate,
## talk_warn, give_item, quest_complete, quest_abandoned, glitch_twitch ; plus attack et vanish pour les spectres.

const GHOSTS := {
	"neige": Color(0.55, 0.82, 1.0), "mineur": Color(0.35, 0.95, 0.8), "banshee": Color(0.3, 1.0, 0.85),
	"revenant": Color(0.4, 0.9, 1.0), "braises": Color(1.0, 0.38, 0.06), "ciel": Color(0.62, 0.45, 1.0),
}

@export var kind := "neige"

var parts: Dictionary[String, Node3D] = {}
var is_ghost := false
## Points d'attache communs à tous les personnages : head, hand_r, hand_l, hud.
var sockets := {}
var tree: AnimationTree
var player: AnimationPlayer
var _ghost_mats: Array[ShaderMaterial] = []
var _veil: ShaderMaterial
var _twitch_left := 0.0


func _ready() -> void:
	is_ghost = GHOSTS.has(kind)
	var model := (load("res://models/etres/%s.glb" % kind) as PackedScene).instantiate() as Node3D
	model.name = "Modele"
	add_child(model)
	for node in model.find_children("*", "MeshInstance3D"):
		var m := node as MeshInstance3D
		parts[String(m.name)] = m
		for i in m.mesh.get_surface_count():
			var source := m.mesh.surface_get_material(i) as StandardMaterial3D
			m.set_surface_override_material(i, _ghost_material(source.resource_name, m.position.y) if is_ghost else MaterialLibrary.body(source, 0.44, true))
	# tout suit le tronc : la tête et les bras se penchent avec lui
	for id in parts:
		if id != "corps":
			parts[id].reparent(parts["corps"])
	sockets = HumanoidMercenaryBuilder.equip(self, model)
	_build_clips()
	_build_tree()
	_add_life()


func _ghost_material(slot: String, pivot: float) -> ShaderMaterial:
	var mat := MaterialLibrary.spirit(GHOSTS[kind], 0.96 if kind == "revenant" else 0.84, 0.9 if slot == "lueur" else 0.0, pivot)
	_ghost_mats.append(mat)
	return mat


## Repère au centre de la tête, qui suit l'animation : ancre commune du HUD et des exécutions.
func head_anchor() -> Node3D:
	return sockets["head"]


## Allure au sol, pour les corps qui ont des jambes.
func walk(_velocity: Vector3) -> void:
	pass


func set_vanish(v: float) -> void:
	for mat in _ghost_mats:
		mat.set_shader_parameter("vanish", v)


func set_hurt(v: float) -> void:
	for mat in _ghost_mats:
		mat.set_shader_parameter("hurt", v)


## Tressaillement surréel (SURREAL_TWITCH, garde brisée, exécution) : le liseré s'embrase et le corps se déchire.
func set_twitch(v: float) -> void:
	if is_ghost:
		for mat in _ghost_mats:
			mat.set_shader_parameter("twitch", v)
		return
	if _veil == null:
		_veil = MaterialLibrary.spirit(Color(0.62, 0.35, 1.0), 0.0)
	_veil.set_shader_parameter("twitch", v)
	for id in parts:
		(parts[id] as MeshInstance3D).material_overlay = _veil if v > 0.01 else null


func _process(delta: float) -> void:
	if _twitch_left > 0.0:
		_twitch_left -= delta
		set_twitch(clampf(_twitch_left / 0.4, 0.0, 1.0))


## Joue un état par son nom.
func gesture(clip: StringName, restart := false) -> void:
	if clip in [&"glitch_twitch", &"broken", &"executed"]:
		_twitch_left = 0.55 if clip == &"glitch_twitch" else 1.1
	var playback := tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
	if restart:
		playback.start(clip)
	else:
		playback.travel(clip)


func _add_life() -> void:
	var glow := OmniLight3D.new()
	glow.light_color = GHOSTS[kind] if is_ghost else Color(1.0, 0.68, 0.32)
	glow.light_energy = 0.9 if is_ghost else 0.7
	glow.omni_range = 4.5
	glow.position = Vector3(0, 1.1, 0.5)
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 25.0
	glow.distance_fade_length = 8.0
	add_child(glow)
	if not is_ghost and kind != "heraut":
		return
	var motes := GPUParticles3D.new()
	motes.amount = 26
	motes.lifetime = 2.2
	motes.position.y = 0.5
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.45, 0.6, 0.35)
	p.gravity = Vector3(0, 0.5 if kind == "braises" else (-0.25 if kind == "neige" else 0.12), 0)
	p.initial_velocity_max = 0.25
	motes.process_material = p
	motes.draw_pass_1 = InteriorBuilder.unit_mesh("gem")
	motes.material_override = InteriorBuilder.glow_material(glow.light_color, 2.2)
	p.scale_min = 0.012
	p.scale_max = 0.035
	motes.visibility_range_end = 30.0
	add_child(motes)


# ---------------- animations

func _track(clip: Animation, part: String, prop: String, times: Array, values: Array) -> void:
	if not parts.has(part):
		return
	var t := clip.add_track(Animation.TYPE_VALUE)
	clip.track_set_path(t, NodePath("%s:%s" % [get_path_to(parts[part]), prop]))
	clip.track_set_interpolation_type(t, Animation.INTERPOLATION_CUBIC)
	for i in times.size():
		clip.track_insert_key(t, times[i], values[i])


## Rotation (degrés) d'une pièce ; un bras droit reçoit le miroir du gauche si mirror est vrai.
func _turn(clip: Animation, part: String, times: Array, degrees_: Array) -> void:
	_track(clip, part, "rotation", times, degrees_.map(func(v: Vector3) -> Vector3: return v * PI / 180.0))


func _build_clips() -> void:
	player = AnimationPlayer.new()
	add_child(player)
	player.root_node = NodePath("..")
	var lib := AnimationLibrary.new()
	var base_y := 0.0
	var z := Vector3.ZERO
	for name_: StringName in [&"idle_breathe", &"hover_drift", &"quest_beckon", &"talk_gesticulate", &"talk_warn", &"give_item", &"quest_complete", &"quest_abandoned", &"glitch_twitch", &"attack", &"attack_heavy", &"guard", &"broken", &"executed"]:
		var c := Animation.new()
		var lift := 0.0
		var body: Array = [[0.0, 1.0], [z, z]]
		var head: Array = [[0.0, 1.0], [z, z]]
		var right: Array = [[0.0, 1.0], [z, z]]
		var left: Array = [[0.0, 1.0], [z, z]]
		c.loop_mode = Animation.LOOP_LINEAR
		c.length = 1.0
		match name_:
			&"idle_breathe":
				c.length = 3.6
				body = [[0.0, 1.8, 3.6], [z, Vector3(1.6, 0, 0.6), z]]
				head = [[0.0, 0.9, 2.2, 3.6], [z, Vector3(2, 5, 0), Vector3(-1, -6, 2), z]]
				right = [[0.0, 1.8, 3.6], [z, Vector3(-3, 0, -2), z]]
				left = [[0.0, 1.6, 3.6], [z, Vector3(-2.5, 0, 3), z]]
			&"hover_drift":
				c.length = 4.0
				lift = 0.09
				body = [[0.0, 1.3, 2.7, 4.0], [z, Vector3(3, 2, 2), Vector3(-1, -2, -2), z]]
				head = [[0.0, 1.0, 2.6, 4.0], [z, Vector3(4, 9, 4), Vector3(-3, -8, -5), z]]
				right = [[0.0, 1.4, 2.8, 4.0], [z, Vector3(-12, 0, -9), Vector3(5, 0, 3), z]]
				left = [[0.0, 1.0, 2.5, 4.0], [z, Vector3(6, 0, -3), Vector3(-10, 0, 9), z]]
			&"quest_beckon":
				c.length = 1.1
				c.loop_mode = Animation.LOOP_NONE
				head = [[0.0, 0.5, 1.1], [z, Vector3(12, 0, 6), Vector3(3, 0, 0)]]
				right = [[0.0, 0.3, 0.55, 0.8, 1.1], [z, Vector3(-62, 0, -10), Vector3(-42, 0, 6), Vector3(-60, 0, -8), Vector3(-12, 0, 0)]]
				body = [[0.0, 0.5, 1.1], [z, Vector3(5, 0, 0), z]]
			&"talk_gesticulate":
				c.length = 3.0
				head = [[0.0, 0.7, 1.5, 2.2, 3.0], [z, Vector3(7, 6, 3), Vector3(-3, -5, -3), Vector3(6, 3, 0), z]]
				right = [[0.0, 0.6, 1.2, 2.0, 3.0], [Vector3(-12, 0, 0), Vector3(-38, 0, -14), Vector3(-20, 0, 4), Vector3(-44, 0, -6), Vector3(-12, 0, 0)]]
				left = [[0.0, 0.9, 1.7, 3.0], [z, Vector3(-16, 0, 8), Vector3(-5, 0, 0), z]]
				body = [[0.0, 1.5, 3.0], [z, Vector3(3, 4, 0), z]]
			&"talk_warn":
				c.length = 1.6
				head = [[0.0, 0.3, 0.8, 1.6], [Vector3(-6, 0, 0), Vector3(-8, 16, 0), Vector3(-8, -16, 0), Vector3(-6, 0, 0)]]
				right = [[0.0, 0.4, 0.9, 1.6], [Vector3(-70, 0, 0), Vector3(-84, 0, -8), Vector3(-72, 0, 6), Vector3(-70, 0, 0)]]
				body = [[0.0, 0.8, 1.6], [Vector3(-4, 0, 0), Vector3(-7, 0, 0), Vector3(-4, 0, 0)]]
			&"give_item":
				c.length = 1.6
				c.loop_mode = Animation.LOOP_NONE
				head = [[0.0, 0.6, 1.6], [z, Vector3(16, 0, 0), Vector3(6, 0, 0)]]
				right = [[0.0, 0.5, 1.2, 1.6], [z, Vector3(-58, 0, 6), Vector3(-58, 0, 6), Vector3(-10, 0, 0)]]
				left = [[0.0, 0.5, 1.2, 1.6], [z, Vector3(-40, 0, -4), Vector3(-40, 0, -4), z]]
				body = [[0.0, 0.6, 1.6], [z, Vector3(10, 0, 0), Vector3(2, 0, 0)]]
			&"quest_complete":
				c.length = 4.4
				head = [[0.0, 1.4, 3.0, 4.4], [Vector3(10, 0, 0), Vector3(20, 0, 0), Vector3(8, 0, 0), Vector3(10, 0, 0)]]
				right = [[0.0, 2.2, 4.4], [Vector3(-14, 0, 10), Vector3(-18, 0, 12), Vector3(-14, 0, 10)]]
				body = [[0.0, 2.2, 4.4], [Vector3(3, 0, 0), Vector3(6, 0, 0), Vector3(3, 0, 0)]]
			&"quest_abandoned":
				c.length = 5.0
				head = [[0.0, 2.5, 5.0], [Vector3(24, -14, 0), Vector3(28, -18, 0), Vector3(24, -14, 0)]]
				right = [[0.0, 2.5, 5.0], [Vector3(6, 0, 6), Vector3(8, 0, 8), Vector3(6, 0, 6)]]
				left = [[0.0, 2.5, 5.0], [Vector3(6, 0, -6), Vector3(8, 0, -8), Vector3(6, 0, -6)]]
				body = [[0.0, 2.5, 5.0], [Vector3(6, -8, 0), Vector3(8, -8, 0), Vector3(6, -8, 0)]]
			&"glitch_twitch":
				c.length = 0.55
				c.loop_mode = Animation.LOOP_NONE
				head = [[0.0, 0.06, 0.14, 0.2, 0.3, 0.42, 0.55], [z, Vector3(0, 55, 20), Vector3(-20, -60, 0), Vector3(25, 40, -28), Vector3(0, -30, 24), Vector3(10, 18, 0), z]]
				right = [[0.0, 0.1, 0.22, 0.34, 0.55], [z, Vector3(-80, 0, -30), Vector3(20, 0, 10), Vector3(-50, 0, -20), z]]
				left = [[0.0, 0.08, 0.2, 0.36, 0.55], [z, Vector3(-40, 0, 40), Vector3(-90, 0, 10), Vector3(10, 0, 20), z]]
				body = [[0.0, 0.1, 0.25, 0.4, 0.55], [z, Vector3(-12, 18, 0), Vector3(8, -20, 6), Vector3(-4, 9, 0), z]]
			&"attack": # armer 0,55 s, frapper, revenir
				c.length = 1.25
				c.loop_mode = Animation.LOOP_NONE
				body = [[0.0, 0.5, 0.66, 1.25], [z, Vector3(-16, 22, 0), Vector3(24, -20, 0), z]]
				head = [[0.0, 0.5, 0.66, 1.25], [z, Vector3(-14, -10, 0), Vector3(12, 10, 0), z]]
				right = [[0.0, 0.5, 0.66, 0.85, 1.25], [z, Vector3(-150, 0, -30), Vector3(-35, 0, 20), Vector3(-10, 0, 10), z]]
				left = [[0.0, 0.5, 0.66, 1.25], [z, Vector3(-70, 0, 34), Vector3(-60, 0, -10), z]]
			&"attack_heavy": # deux bras au ciel, 0,95 s, puis écrasement
				c.length = 1.8
				c.loop_mode = Animation.LOOP_NONE
				body = [[0.0, 0.7, 0.86, 1.0, 1.3, 1.8], [z, Vector3(-24, 0, 0), Vector3(-26, 0, 0), Vector3(38, 0, 0), Vector3(34, 0, 0), z]]
				head = [[0.0, 0.7, 1.0, 1.8], [z, Vector3(-20, 0, 0), Vector3(18, 0, 0), z]]
				right = [[0.0, 0.65, 0.86, 1.0, 1.3, 1.8], [z, Vector3(-168, 0, -14), Vector3(-172, 0, -14), Vector3(-30, 0, 8), Vector3(-28, 0, 8), z]]
				left = [[0.0, 0.65, 0.86, 1.0, 1.3, 1.8], [z, Vector3(-168, 0, 14), Vector3(-172, 0, 14), Vector3(-30, 0, -8), Vector3(-28, 0, -8), z]]
			&"guard":
				c.length = 1.4
				body = [[0.0, 0.7, 1.4], [Vector3(-6, 14, 0), Vector3(-7, 15, 0), Vector3(-6, 14, 0)]]
				right = [[0.0, 0.7, 1.4], [Vector3(-96, 0, 42), Vector3(-99, 0, 44), Vector3(-96, 0, 42)]]
				left = [[0.0, 0.7, 1.4], [Vector3(-78, 0, -40), Vector3(-81, 0, -42), Vector3(-78, 0, -40)]]
				head = [[0.0, 0.7, 1.4], [Vector3(8, -10, 0), Vector3(9, -10, 0), Vector3(8, -10, 0)]]
			&"broken":
				c.length = 1.3
				body = [[0.0, 0.65, 1.3], [Vector3(20, 0, -5), Vector3(24, 0, 6), Vector3(20, 0, -5)]]
				head = [[0.0, 0.65, 1.3], [Vector3(30, 10, 0), Vector3(36, -10, 0), Vector3(30, 10, 0)]]
				right = [[0.0, 0.65, 1.3], [Vector3(-14, 0, -10), Vector3(-20, 0, -14), Vector3(-14, 0, -10)]]
				left = [[0.0, 0.65, 1.3], [Vector3(-14, 0, 10), Vector3(-20, 0, 14), Vector3(-14, 0, 10)]]
			&"executed":
				c.length = 1.2
				c.loop_mode = Animation.LOOP_NONE
				body = [[0.0, 0.12, 0.5, 1.2], [z, Vector3(-30, 14, 8), Vector3(-42, 20, 14), Vector3(-50, 22, 16)]]
				head = [[0.0, 0.12, 0.5, 1.2], [z, Vector3(-34, 0, 10), Vector3(-44, 10, 14), Vector3(-44, 10, 14)]]
				right = [[0.0, 0.12, 0.5, 1.2], [z, Vector3(-60, 0, -60), Vector3(-40, 0, -80), Vector3(-30, 0, -84)]]
				left = [[0.0, 0.12, 0.5, 1.2], [z, Vector3(-60, 0, 60), Vector3(-40, 0, 80), Vector3(-30, 0, 84)]]
		_turn(c, "corps", body[0], body[1])
		_turn(c, "tete", head[0], head[1])
		_turn(c, "brasD", right[0], right[1])
		_turn(c, "brasG", left[0], left[1])
		for extra: String in ["2", "3"]: # bras supplémentaires du Voyant et du Héraut, en retard et plus amples
			_turn(c, "brasD" + extra, right[0], (right[1] as Array).map(func(v: Vector3) -> Vector3: return v * (0.45 if extra == "2" else 0.3) + Vector3(0, 0, sin(v.x * 0.1 + float(extra)) * 6)))
			_turn(c, "brasG" + extra, left[0], (left[1] as Array).map(func(v: Vector3) -> Vector3: return v * 0.6 + Vector3(0, 0, sin(v.x * 0.1 + float(extra)) * 6)))
		var n := c.length
		_turn(c, "cloche", [0.0, n * 0.25, n * 0.5, n * 0.75, n], [z, Vector3(0, 0, 13), z, Vector3(0, 0, -13), z])
		_turn(c, "lampe", [0.0, n * 0.5, n], [z, Vector3(4, 0, 5), z])
		for side: String in ["G", "D"]:
			for k in 3:
				var w := 4.0 if (k + (1 if side == "G" else 0)) % 2 else -4.0
				_turn(c, "patte%s%d" % [side, k + 1], [0.0, n * 0.3, n * 0.7, n], [z, Vector3(w, 0, w * 0.5), Vector3(-w * 0.6, w, 0), z])
		if is_ghost or lift > 0.0:
			var h := maxf(lift, 0.07)
			var root := c.add_track(Animation.TYPE_VALUE)
			c.track_set_path(root, ^"Modele:position")
			c.track_set_interpolation_type(root, Animation.INTERPOLATION_CUBIC)
			for q: Array in [[0.0, 0.0], [n * 0.5, 1.0], [n, 0.0]]:
				c.track_insert_key(root, q[0], Vector3(0, base_y + h * q[1] + h * 0.4, 0))
		lib.add_animation(name_, c)
	player.add_animation_library(&"", lib)


## Machine à états : tout état peut mener à tout autre ; l'appel et le don s'enchaînent seuls.
func _build_tree() -> void:
	var machine := AnimationNodeStateMachine.new()
	var names := player.get_animation_list()
	for i in names.size():
		var node := AnimationNodeAnimation.new()
		node.animation = names[i]
		machine.add_node(names[i], node, Vector2(200 * (i % 4), 120 * (i / 4)))
	for from in names:
		for to in names:
			if from == to:
				continue
			var link := AnimationNodeStateMachineTransition.new()
			link.xfade_time = 0.15 if to == "glitch_twitch" else 0.25
			if [from, to] in [["quest_beckon", "talk_gesticulate"], ["give_item", "quest_complete"]]:
				link.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_AT_END
				link.xfade_time = 0.2
			machine.add_transition(from, to, link)
	tree = AnimationTree.new()
	tree.tree_root = machine
	add_child(tree)
	tree.anim_player = tree.get_path_to(player)
	tree.root_node = NodePath("..")
	tree.active = true
	(tree.get("parameters/playback") as AnimationNodeStateMachinePlayback).start(&"hover_drift" if is_ghost else &"idle_breathe")
