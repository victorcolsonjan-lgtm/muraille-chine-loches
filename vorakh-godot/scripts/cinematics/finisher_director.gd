class_name FinisherDirector
extends Node
## Met en scène les exécutions : alignement, geste, arrêt sur l'impact, ralenti, caméra, enchaînement, nettoyage.
## Seul endroit du jeu qui touche à Engine.time_scale.

signal finished(chain_open: bool)

var player: Player
var camera := ACFinisherCamera.new()
var victim: Ghost
var running := false

var _slow_left := 0.0
var _next := Vector2(1.0, 0.0)
var _clock := 0.0
var _hit_at := 0.0
var _end_at := 0.0
var _struck := false
var _final := false
var _from := Vector3.ZERO
var _to := Vector3.ZERO


func _ready() -> void:
	add_child(camera)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


## Ralenti bref, compté en temps réel.
func slow(scale: float, seconds: float, then_scale := 1.0, then_seconds := 0.0) -> void:
	Engine.time_scale = scale
	_next = Vector2(then_scale, then_seconds)
	_slow_left = seconds


func _process(delta: float) -> void:
	if _slow_left > 0.0:
		_slow_left -= delta / Engine.time_scale
		if _slow_left <= 0.0:
			if _next.y > 0.0:
				slow(_next.x, _next.y)
			else:
				Engine.time_scale = 1.0


## Où poser les pieds face à la victime, ou Vector3.INF si un mur ou le vide l'interdit.
func stand_point(target: Ghost) -> Vector3:
	var away := (player.global_position - target.global_position).slide(Vector3.UP)
	away = away.normalized() if away.length() > 0.1 else -target.global_basis.z
	var spot := target.global_position + away * (0.89 + target.girth)
	var space := player.get_world_3d().direct_space_state
	var up := Vector3(0, 0.9, 0)
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(player.global_position + up, spot + up, 1)).is_empty():
		return Vector3.INF
	for i in 4: # du sol sous chaque pas
		var p := player.global_position.lerp(spot, (i + 1) / 4.0)
		var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + up, p - Vector3(0, 1.3, 0), 1))
		if ground.is_empty():
			return Vector3.INF
		if i == 3:
			spot = ground["position"]
	return spot


func execute(target: Ghost, clip: StringName, chained := false) -> bool:
	if running or not target.alive():
		return false
	var spot := stand_point(target)
	if spot == Vector3.INF:
		return false
	running = true
	victim = target
	_struck = false
	_clock = 0.0
	_from = player.global_position
	_to = spot
	victim.hold(_from)
	player.set_collision_mask_value(1, false) # l'alignement est vérifié, pas de choc parasite
	var speed := 1.35 if chained else 1.15
	var data := Knight.STRIKES[clip] as Dictionary
	_hit_at = float(data["hit"]) / speed
	_end_at = float(data["length"]) / speed
	player._knight.strike(clip, speed)
	Sfx.play(player, &"lame")
	ACQuestDirector.register_execution(player, victim, clip)
	_final = ACQuestDirector.hunters() == 0
	camera.begin(player, victim, _final)
	return true


func _physics_process(delta: float) -> void:
	if not running:
		return
	if not is_instance_valid(victim) or not victim.is_inside_tree() or player.hp <= 0.0:
		cancel()
		return
	_clock += delta
	player.velocity = Vector3.ZERO
	player.global_position = _from.lerp(_to, smoothstep(0.0, minf(0.22, _hit_at * 0.8), _clock))
	var face := (victim.global_position - player.global_position).slide(Vector3.UP)
	if face.length() > 0.05:
		player._knight.rotation.y = lerp_angle(player._knight.rotation.y, atan2(face.x, face.z), 0.4)
	if _clock >= _hit_at and not _struck:
		_struck = true
		slow(0.12 if _final else 0.2, 0.42 if _final else 0.2)
		player.shake(0.5 if _final else 0.3)
		burst(victim.head_position() - Vector3(0, 0.45, 0), victim.aura(), 60 if _final else 34)
		victim.die(true)
	if _clock >= _end_at:
		_clean()
		ACQuestDirector.rearm_chain()
		finished.emit(ACQuestDirector.chain_ready())


## Rend tout en l'état, même en cours de route.
func cancel() -> void:
	if running and is_instance_valid(victim) and victim.is_inside_tree() and victim.alive():
		victim.release()
	_clean()
	finished.emit(false)


func _clean() -> void:
	running = false
	victim = null
	player.set_collision_mask_value(1, true)
	camera.finish()


## Éclats lumineux à l'impact.
func burst(at: Vector3, color: Color, amount: int) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = 0.7
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 6.5
	p.gravity = Vector3(0, -5, 0)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.2
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.05)
	p.mesh = quad
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(color.r * 2.5, color.g * 2.5, color.b * 2.5)
	p.material_override = m
	player.get_parent().add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)
