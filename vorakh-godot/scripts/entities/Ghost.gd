class_name Ghost
extends CharacterBody3D
## Spectre hostile : ronde, poursuite, attaque annoncée, dissolution. Il ne rapporte pas d'XP et ne garde aucune clé :
## le fuir est toujours permis. Il revient quand Vaelen tombe ou quitte longtemps la région.

enum Mood { PATROL, CHASE, ATTACK, STUNNED, GONE }

## vie, vitesse, dégâts, portée de vue
const KINDS := {
	"neige": [60.0, 3.0, 14.0, 11.0], "mineur": [80.0, 2.6, 18.0, 9.5], "banshee": [50.0, 3.9, 12.0, 12.0],
	"revenant": [110.0, 2.5, 22.0, 10.0], "braises": [70.0, 3.3, 18.0, 11.0], "ciel": [70.0, 3.7, 16.0, 12.0],
}
const LEASH := 17.0
const STRIKE := 1.9
const REST := 40.0

var kind := "neige"
var route: Array[Vector3] = []
var hp := 60.0
var mood: Mood = Mood.PATROL

var _being := Being.new()
var _clock := 0.0
var _struck := false
var _leg := 0
var _hurt := 0.0
var _shape := CollisionShape3D.new()
var _push := Vector3.ZERO


func _ready() -> void:
	add_to_group(&"ghosts")
	collision_layer = 4
	collision_mask = 1
	floor_max_angle = deg_to_rad(50)
	var form := CapsuleShape3D.new()
	form.radius = 0.36
	form.height = 1.7
	_shape.shape = form
	_shape.position.y = 0.9
	add_child(_shape)
	_being.kind = kind
	add_child(_being)
	reset()


## Rend le spectre à sa ronde, entier.
func reset() -> void:
	hp = KINDS[kind][0]
	position = route[0]
	velocity = Vector3.ZERO
	_shape.set_deferred(&"disabled", false)
	_being.set_vanish(0.0)
	_being.set_hurt(0.0)
	visible = true
	_enter(Mood.PATROL)
	reset_physics_interpolation()


func _enter(m: Mood) -> void:
	mood = m
	_clock = 0.0
	_struck = false
	match m:
		Mood.ATTACK: _being.gesture(&"attack")
		Mood.STUNNED: _being.gesture(&"glitch_twitch")
		Mood.GONE: _being.gesture(&"quest_abandoned")
		_: _being.gesture(&"hover_drift")


func alive() -> bool:
	return mood != Mood.GONE


## Coup reçu. Renvoie vrai si le spectre se dissout.
func take_hit(damage: float, from: Vector3) -> bool:
	if not alive():
		return false
	hp -= damage
	_hurt = 1.0
	_push = (global_position - from).slide(Vector3.UP).normalized() * 6.0
	if hp > 0.0:
		Sfx.play(self, &"touche")
		if mood != Mood.ATTACK or _clock < 0.35: # une attaque déjà lancée ne s'interrompt pas
			_enter(Mood.STUNNED)
		return false
	Sfx.play(self, &"dissout")
	_shape.set_deferred(&"disabled", true)
	_enter(Mood.GONE)
	return true


func _physics_process(delta: float) -> void:
	_clock += delta
	_hurt = move_toward(_hurt, 0.0, delta * 4.0)
	_being.set_hurt(_hurt)
	if mood == Mood.GONE:
		_being.set_vanish(clampf(_clock / 1.1, 0.0, 1.0))
		visible = _clock < 1.2
		if _clock > REST:
			var p := get_tree().get_first_node_in_group(&"player") as Node3D
			if p == null or p.global_position.distance_to(to_global_route(0)) > 30.0:
				reset()
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var to := (player.global_position - global_position) if player else Vector3(999, 0, 0)
	var flat := to.slide(Vector3.UP)
	var speed: float = KINDS[kind][1]
	var wish := Vector3.ZERO
	match mood:
		Mood.PATROL:
			var goal := to_global_route(_leg) - global_position
			goal.y = 0
			if goal.length() < 0.7 or _clock > 14.0:
				_leg = (_leg + 1) % route.size()
				_clock = 0.0
			else:
				wish = goal.normalized() * speed * 0.42
			if player and player.is_target() and flat.length() < float(KINDS[kind][3]) and absf(to.y) < 2.4 and _sees(player):
				Sfx.play(self, &"plainte")
				_enter(Mood.CHASE)
		Mood.CHASE:
			if player == null or not player.is_target() or global_position.distance_to(to_global_route(0)) > LEASH or absf(to.y) > 3.5 or flat.length() > 18.0:
				_enter(Mood.PATROL)
			elif flat.length() < STRIKE and absf(to.y) < 1.8:
				_enter(Mood.ATTACK)
			else:
				wish = flat.normalized() * speed
		Mood.ATTACK:
			_face(flat, delta * (5.0 if _clock < 0.45 else 0.0))
			if _clock > 0.5 and not _struck:
				_struck = true
				wish = global_basis.z * 5.0
				if player and flat.length() < STRIKE + 0.55 and absf(to.y) < 1.8 and flat.normalized().dot(global_basis.z) > 0.35:
					player.take_hit(KINDS[kind][2], global_position)
			if _clock > 1.7:
				_enter(Mood.CHASE)
		Mood.STUNNED:
			if _clock > 0.5:
				_enter(Mood.CHASE)
	if mood in [Mood.PATROL, Mood.CHASE] and wish.length() > 0.1:
		_face(wish, delta * 6.0)
	_push = _push.lerp(Vector3.ZERO, 1.0 - exp(-delta * 9.0))
	velocity.x = move_toward(velocity.x, wish.x, delta * 14.0) + _push.x * delta * 20.0
	velocity.z = move_toward(velocity.z, wish.z, delta * 14.0) + _push.z * delta * 20.0
	velocity.y = -0.5 if is_on_floor() else velocity.y - 12.0 * delta
	move_and_slide()
	if position.y < route[0].y - 12.0:
		reset()


func to_global_route(i: int) -> Vector3:
	return (get_parent() as Node3D).to_global(route[i])


func _face(dir: Vector3, amount: float) -> void:
	if dir.length() > 0.05:
		global_rotation.y = lerp_angle(global_rotation.y, atan2(dir.x, dir.z), minf(amount, 1.0))


func _sees(player: Node3D) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.4, 0), player.global_position + Vector3(0, 1.4, 0), 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
