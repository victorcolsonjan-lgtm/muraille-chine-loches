class_name DodgeComponent
extends Node
## Un seul bouton. L'esquive part à l'image même de l'appui ; ce qu'elle devient dépend de la durée de pression,
## du manche, de la place de l'ennemi et de l'instant de son coup :
## appui bref = pas court orienté ; appui tenu = le pas se prolonge en roulade ; au dernier instant = esquive parfaite.

signal started(kind: Kind)
signal perfect(ghost: Ghost)

enum Kind { NONE, NEUTRAL, LEFT, RIGHT, BACK, FORWARD, ROLL }

## geste, durée, distance, invulnérabilité depuis le départ, instant où l'on peut enchaîner
const MOVES := {
	Kind.NEUTRAL: [&"", 0.36, 1.5, 0.26, 0.20],
	Kind.LEFT: [&"esq_g", 0.38, 2.4, 0.28, 0.22],
	Kind.RIGHT: [&"esq_d", 0.38, 2.4, 0.28, 0.22],
	Kind.BACK: [&"esq_ar", 0.42, 2.9, 0.28, 0.26],
	Kind.FORWARD: [&"esq_av", 0.36, 3.0, 0.22, 0.16],
	Kind.ROLL: [&"roulade", 0.62, 4.4, 0.36, 0.44],
}
const HOLD := 0.16 # au-delà, le pas devient roulade
const PERFECT_WINDOW := 0.24 # secondes avant l'impact ennemi
const COUNTER_WINDOW := 1.3
const SPAM := 0.30 # réesquiver aussitôt protège moins

var player: Player
var kind := Kind.NONE
var held := false
var is_perfect := false
var dir := Vector3.ZERO
var safe_left := 0.0
var counter_left := 0.0
## Fenêtre de l'attaque « après esquive ».
var after := 0.0

var _t := 0.0
var _since := 9.0
var _reach := 0.0
var _other := 1.0


func active() -> bool:
	return kind != Kind.NONE


func press() -> void:
	held = true
	if not begin():
		player.combat.keep(&"dodge")


func release() -> void:
	held = false


func ready_to_chain() -> bool:
	return _t >= float(MOVES[kind][4]) if active() else true


func _process(delta: float) -> void:
	safe_left -= delta
	counter_left -= delta
	after -= delta
	_since += delta


func begin() -> bool:
	var c := player.combat
	if not player.is_on_floor() or not c.can_dodge():
		return false
	var wish := player.wish_direction()
	var face := c.to_target().normalized() if c.engaged() else player.body_heading()
	if wish.length() > 0.2:
		dir = wish.normalized()
		var a := rad_to_deg(face.signed_angle_to(dir, Vector3.UP))
		kind = Kind.FORWARD if absf(a) < 50.0 else Kind.BACK if absf(a) > 132.0 else Kind.LEFT if a > 0.0 else Kind.RIGHT
	else: # manche au repos : petit pas de côté, du côté libre
		_other = -_other
		var left := Vector3.UP.cross(face)
		if player.test_move(player.global_transform, left * _other * 1.3 + Vector3(0, 0.05, 0)):
			_other = -_other
		dir = left * _other
		kind = Kind.NEUTRAL
	_start(kind)
	_judge()
	return true


func _start(k: Kind) -> void:
	kind = k
	_t = 0.0
	var m: Array = MOVES[k]
	_reach = _room(float(m[2]))
	var guard_time := float(m[3]) + (0.07 if MercenaryManager.has_trophy(&"ecorcheur") else 0.0)
	if k != Kind.ROLL:
		is_perfect = false
		if _since < SPAM:
			guard_time *= 0.6
	safe_left = maxf(safe_left, guard_time)
	player.combat.enter_dodge()
	var clip: StringName = m[0]
	if k == Kind.NEUTRAL:
		clip = &"esq_g" if _other > 0.0 else &"esq_d"
	player._knight.strike(clip, 1.0 if k != Kind.ROLL else 1.12)
	if k == Kind.ROLL:
		Sfx.play(player, &"roulade")
	else:
		Sfx.play(player, &"esquive")
	started.emit(k)


## Un coup allait porter : le temps se suspend, le contre s'ouvre.
func _judge() -> void:
	for g: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
		if g.time_to_hit() < PERFECT_WINDOW and g.global_position.distance_to(player.global_position) < maxf(3.2, g.reach + 1.0):
			is_perfect = true
			safe_left = maxf(safe_left, 0.45)
			counter_left = COUNTER_WINDOW
			player._knight.strike(&"parfaite", 1.15)
			player.combat.director.slow(0.35, 0.3)
			g.posture = minf(g.max_posture - 1.0, g.posture + 18.0)
			player.combat.focus(g)
			Sfx.play(player, &"parfaite")
			ImpactFx.wave(player.get_parent(), player.global_position + Vector3(0, 0.04, 0), 1.5, Color(0.55, 0.75, 1.0))
			perfect.emit(g)
			return


## Distance libre : ni dans le vide, ni à travers l'adversaire.
func _room(d: float) -> float:
	var c := player.combat
	if kind == Kind.FORWARD and c.engaged():
		var gap := c.to_target()
		if gap.normalized().dot(dir) > 0.7:
			d = clampf(gap.length() - 1.15 - c.target.girth, 0.4, d)
	var space := player.get_world_3d().direct_space_state
	for i in 4:
		var p := player.global_position + dir * d * (i + 1) / 4.0 + Vector3(0, 0.8, 0)
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p - Vector3(0, 3.3, 0), 1)).is_empty():
			return d * i / 4.0
	return d


## Vitesse de cette étape ; termine l'esquive le moment venu.
func step(delta: float) -> Vector3:
	if not active():
		player.combat.leave_dodge()
		return Vector3.ZERO
	_t += delta
	if kind != Kind.ROLL and held and not is_perfect and _t >= HOLD:
		var wish := player.wish_direction()
		if wish.length() > 0.2:
			dir = wish.normalized()
		_start(Kind.ROLL)
	var m: Array = MOVES[kind]
	var u := _t / float(m[1])
	if u >= 1.0:
		finish()
		return dir * _reach / float(m[1]) * 0.4
	return dir * _reach / float(m[1]) * (1.6 - 1.2 * u)


func finish() -> void:
	if not active():
		return
	kind = Kind.NONE
	_since = 0.0
	after = 0.45
	player.combat.leave_dodge()


## Interrompue par une attaque ou une chute.
func cancel() -> void:
	if active():
		kind = Kind.NONE
		_since = 0.0


func reset() -> void:
	kind = Kind.NONE
	held = false
	safe_left = 0.0
	counter_left = 0.0
	after = 0.0
