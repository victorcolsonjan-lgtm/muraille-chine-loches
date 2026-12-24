class_name Horse
extends CharacterBody3D
## Cheval à taille réelle (1,65 m au garrot). On le monte avec E, il marche, trotte et galope.
## Le modèle regarde +Z ; le corps, comme partout dans Godot, avance vers -Z.

const GAITS := { &"pas": 1.55, &"trot": 3.7, &"galop": 9.5 }
const MOUNT_REACH := 2.8

var rider: Player
var speed := 0.0
## Vaelen assis en selle.
var knight: Node3D

var _anim: AnimationPlayer
var _saddle: Node3D
var _gait: StringName = &"repos"


## Matières : poil satiné, crins mats, œil brillant.
static func dress(model: Node3D) -> void:
	for node in model.find_children("*", "MeshInstance3D"):
		var mesh := (node as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i) as StandardMaterial3D
			m.vertex_color_use_as_albedo = true
			match m.resource_name:
				"crin":
					m.metallic_specular = 0.12
					m.roughness = 0.7
				"poil":
					m.metallic_specular = 0.3
					m.albedo_color = Color(1.7, 1.6, 1.55)
					m.roughness = 0.46
				"cuir":
					m.metallic_specular = 0.25


func _ready() -> void:
	add_to_group(&"horses")
	collision_layer = 1
	collision_mask = 1
	floor_max_angle = deg_to_rad(40)
	floor_snap_length = 0.6
	var model := preload("res://models/cheval.glb").instantiate() as Node3D
	model.rotation.y = PI
	add_child(model)
	dress(model)
	_anim = model.find_child("AnimationPlayer") as AnimationPlayer
	for clip in _anim.get_animation_list():
		_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_anim.play(&"repos")
	_saddle = model.find_child("Selle") as Node3D
	_saddle.visible = false
	var seat := BoneAttachment3D.new()
	(model.find_child("Skeleton3D") as Skeleton3D).add_child(seat)
	seat.bone_name = "dos"
	knight = Knight.new()
	seat.add_child(knight)
	knight.position = Vector3(0, -0.73, 0.06)
	(knight as Knight).play(&"selle")
	knight.visible = false
	for q: Array in [[0.36, 1.75, Vector3(0, 1.16, 0.0), Vector3(PI / 2, 0, 0)], [0.2, 0.95, Vector3(0, 1.78, -0.98), Vector3(-0.75, 0, 0)], [0.27, 1.3, Vector3(0, 0.65, -0.42), Vector3.ZERO], [0.27, 1.3, Vector3(0, 0.65, 0.5), Vector3.ZERO]]:
		var shape := CapsuleShape3D.new()
		shape.radius = q[0]
		shape.height = q[1]
		var col := CollisionShape3D.new()
		col.shape = shape
		col.position = q[2]
		col.rotation = q[3]
		add_child(col)


## Place où le cavalier pose le pied : à gauche, sinon à droite si un mur gêne.
func dismount_spot() -> Vector3:
	var space := get_world_3d().direct_space_state
	for side: float in [-1.0, 1.0]:
		var spot := global_position + global_basis * Vector3(side * 1.15, 0.1, 0.1)
		var query := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.2, 0), spot + Vector3(0, 1.1, 0), 1, [get_rid()])
		if space.intersect_ray(query).is_empty():
			return spot
	return global_position + global_basis * Vector3(0, 0.1, 1.9)


func mount(who: Player) -> void:
	rider = who
	knight.visible = true
	_saddle.visible = true


func dismount() -> void:
	rider = null
	knight.visible = false
	_saddle.visible = false


## wish : direction voulue dans le monde (longueur 0..1). Appelée par le cavalier à chaque image physique.
func ride(wish: Vector3, run: bool, jump: bool, delta: float) -> void:
	var goal := 0.0
	if wish.length() > 0.1:
		var yaw := atan2(-wish.x, -wish.z)
		var turn := angle_difference(rotation.y, yaw)
		rotation.y += clampf(turn, -1.0, 1.0) * delta * lerpf(3.2, 1.9, clampf(speed / 9.5, 0.0, 1.0))
		goal = (9.5 if run else 3.7) * clampf(cos(turn) * 0.85 + 0.25, 0.12, 1.0)
	_move(goal, delta)
	if jump and is_on_floor() and speed > 3.0:
		velocity.y = 5.4


func _physics_process(delta: float) -> void:
	if rider == null:
		_move(0.0, delta)


func _move(goal: float, delta: float) -> void:
	speed = move_toward(speed, goal, delta * (5.5 if goal > speed else 9.0))
	var forward := -global_basis.z
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	if not is_on_floor():
		velocity.y -= 14.0 * delta
	move_and_slide()
	if is_on_wall():
		speed = minf(speed, Vector2(get_real_velocity().x, get_real_velocity().z).length() + 0.6)
	_animate()


func _animate() -> void:
	var gait: StringName = &"repos"
	if speed > 6.2:
		gait = &"galop"
	elif speed > 2.5:
		gait = &"trot"
	elif speed > 0.15:
		gait = &"pas"
	if gait != _gait:
		_gait = gait
		_anim.play(gait, 0.3)
	# la cadence suit la vitesse réelle : les sabots ne patinent pas
	_anim.speed_scale = 1.0 if gait == &"repos" else clampf(speed / GAITS[gait], 0.35, 1.7)
	if gait == &"galop":
		(knight as Knight).match_speed(_anim.speed_scale)
	else:
		(knight as Knight).match_speed(0.25 if gait == &"repos" else 0.6)
