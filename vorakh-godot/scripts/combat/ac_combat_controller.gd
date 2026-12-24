class_name ACCombatController
extends Node
## Combat de Vaelen, enfant du joueur : verrouillage souple, cercle de garde, coups enchaînés, parade, esquive,
## saut par-dessus, escalade d'un rebord, exécution et enchaînement. Le joueur reste seul maître de sa physique.

signal parry_succeeded(ghost: Ghost)

enum State { FREE, STRIKE, GUARD, DODGE, REEL, VAULT, FINISHER }

## Enchaînements de chaque posture ; le troisième coup conclut. À deux mains : plus lent, plus large, plus lourd.
const ONE := { "lights": [&"taille", &"revers", &"estoc"], "heavy": &"estoc_long", "damage": 1.0, "posture": 1.0, "reach": 2.5, "arc": 0.1, "guard": 1.0, "parry": 0.0 }
const TWO := { "lights": [&"fauche", &"fauche2", &"fendoir"], "heavy": &"fendoir", "damage": 1.4, "posture": 1.7, "reach": 3.0, "arc": -0.25, "guard": 0.7, "parry": -0.03 }
const SIGHT := 9.0
const ADVANCE := 3.4 # distance maximale rattrapée par un coup
const DODGE_TIME := 0.38
const DODGE_SAFE := 0.32
const BUFFER := 0.35

var player: Player
var director := FinisherDirector.new()
var state: State = State.FREE
var target: Ghost
## Garde tenue (bouton maintenu). Sa pression ouvre la fenêtre de parade.
var guard_held := false
var guard := 100.0
var two_hands := false

var _t := 0.0
var _clip := &""
var _hit_at := 0.0
var _end_at := 0.0
var _landed := false
var _heavy := false
var _combo := 0
var _combo_left := 0.0
var _buffer := &""
var _buffer_left := 0.0
var _guard_age := 9.0
var _dir := Vector3.ZERO
var _path: Array[Vector3] = []
var _scan := 0.0
var _safe := 0.0


func _ready() -> void:
	director.player = player
	add_child(director)
	director.finished.connect(_on_finisher_over)


# ---- cible

func _process(delta: float) -> void:
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.1
		_pick()


func _pick() -> void:
	var look := player.aim_direction()
	var best := INF
	var chosen: Ghost = null
	for g: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
		var to := g.global_position - player.global_position
		if not g.alive() or to.length() > SIGHT or absf(to.y) > 2.5:
			continue
		var facing := to.slide(Vector3.UP).normalized().dot(look)
		if not g.hunting() and (facing < 0.5 or to.length() > 4.5):
			continue
		var score := to.length() - facing * 3.0 - (1.2 if g == target else 0.0) - (1.0 if g.mood == Ghost.Mood.BROKEN else 0.0)
		if score < best:
			best = score
			chosen = g
	target = chosen


## Un spectre le chasse de près : posture de combat.
func engaged() -> bool:
	return is_instance_valid(target) and target.hunting()


func style() -> Dictionary:
	return TWO if two_hands else ONE


## Passe de l'épée longue à une main à l'espadon à deux mains, et retour.
func switch_stance() -> bool:
	if not state in [State.FREE, State.GUARD]:
		return false
	two_hands = not two_hands
	_combo = 0
	player._knight.stance(two_hands)
	Sfx.play(player, &"arme")
	return true


func _to_target() -> Vector3:
	return (target.global_position - player.global_position).slide(Vector3.UP) if is_instance_valid(target) and target.alive() else Vector3.ZERO


# ---- ordres

func light() -> void:
	_order(&"light")


func heavy() -> void:
	_order(&"heavy")


func _order(what: StringName) -> void:
	if state in [State.FREE, State.GUARD]:
		_start_strike(what)
	else:
		_buffer = what
		_buffer_left = BUFFER


func press_guard() -> void:
	guard_held = true
	_guard_age = 0.0
	if state == State.FREE or state == State.STRIKE and _landed:
		_enter(State.GUARD)


func release_guard() -> void:
	guard_held = false


func dodge() -> void:
	if not player.is_on_floor() or state in [State.DODGE, State.VAULT, State.FINISHER, State.REEL]:
		return
	var move := player.wish_direction()
	_dir = move.normalized() if move.length() > 0.2 else (-_to_target().normalized() if engaged() else player.global_basis.z)
	_enter(State.DODGE)
	_safe = DODGE_SAFE + (0.07 if MercenaryManager.has_trophy(&"ecorcheur") else 0.0)
	Sfx.play(player, &"esquive")
	# esquive au dernier instant : le temps se suspend
	for g: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
		if g.time_to_hit() < 0.24 and g.global_position.distance_to(player.global_position) < 3.2:
			director.slow(0.35, 0.3)
			g.posture = minf(g.max_posture - 1.0, g.posture + 18.0)
			break


## Saut contextuel. Renvoie vrai si le saut ordinaire ne doit pas avoir lieu.
func jump() -> bool:
	if state in [State.FINISHER, State.VAULT, State.REEL]:
		return true
	return engaged() and _vault_target() or _climb()


func _enter(s: State) -> void:
	state = s
	_t = 0.0
	player._knight.guard(s == State.GUARD)


func _start_strike(what: StringName) -> void:
	_heavy = what == &"heavy"
	_buffer = &""
	if try_execute():
		return
	if _combo_left <= 0.0:
		_combo = 0
	_clip = style()["heavy"] if _heavy else style()["lights"][_combo % 3]
	_combo = 0 if _heavy else _combo + 1
	var data: Dictionary = Knight.STRIKES[_clip]
	var speed: float = data["speed"]
	_hit_at = data["hit"] / speed
	_end_at = data["length"] / speed
	_landed = false
	_enter(State.STRIKE)
	player._knight.strike(_clip, speed)
	var to := _to_target()
	_dir = to.normalized() if to.length() > 0.1 else player.aim_direction()
	Sfx.play(player, &"lame")


## Exécute la cible prête, ou enchaîne sur la suivante pendant la fenêtre.
func try_execute() -> bool:
	if director.running:
		return true
	var clip: StringName = style()["heavy"] if _heavy else style()["lights"][2]
	if ACQuestDirector.chain_ready():
		var next := _nearest(SIGHT, func(g: Ghost) -> bool: return g.hunting())
		if next and director.stand_point(next) != Vector3.INF and ACQuestDirector.consume_chain_charge():
			_enter(State.FINISHER)
			return director.execute(next, style()["lights"][randi() % 3], true)
	var ready_ := _nearest(3.4, func(g: Ghost) -> bool: return g.executable() and (g.hunting() or (g.global_position - player.global_position).slide(Vector3.UP).normalized().dot(player.aim_direction()) > 0.2))
	if ready_ == null or not director.execute(ready_, clip):
		return false
	_enter(State.FINISHER)
	return true


func _nearest(reach: float, test: Callable) -> Ghost:
	var best := reach
	var out: Ghost = null
	for g: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
		var to := g.global_position - player.global_position
		if g.alive() and to.length() < best and absf(to.y) < 1.8 and test.call(g):
			best = to.length()
			out = g
	return out


func _on_finisher_over(chain_open: bool) -> void:
	_safe = 0.45
	_combo_left = 0.0
	_enter(State.FREE)
	if chain_open and _buffer != &"":
		_start_strike(_buffer)


# ---- coups reçus

## Renvoie "parry", "block", "dodge" ou "hit".
func receive(ghost: Ghost) -> StringName:
	if _safe > 0.0 or state in [State.FINISHER, State.VAULT]:
		return &"dodge"
	if ghost == null or ghost.heavy or not guard_held or state != State.GUARD:
		return &"hit"
	if player._knight.global_basis.z.dot((ghost.global_position - player.global_position).slide(Vector3.UP).normalized()) < -0.2:
		return &"hit" # dans le dos
	var window: float = ghost.stats["parry_window"]
	window += 0.04 if MercenaryManager.has_trophy(&"duelliste") else 0.0
	window += float(style()["parry"])
	if ACQuestDirector.active_contract:
		window += ACQuestDirector.active_contract.counter_window_bonus
	if _guard_age <= window:
		guard = 100.0
		_safe = 0.35
		player._knight.strike(&"parade", 1.5)
		_enter(State.FREE)
		_combo = 2 # la riposte part sur le coup le plus fort
		_combo_left = 1.2
		director.slow(0.08, 0.09, 0.25, 0.3) # arrêt bref, puis ralenti
		player.shake(0.35)
		director.burst(player.global_position + _to_target().normalized() * 0.8 + Vector3(0, 1.3, 0), Color(1.0, 0.75, 0.35), 40)
		Sfx.play(player, &"parade")
		parry_succeeded.emit(ghost)
		return &"parry"
	guard -= (26.0 if MercenaryManager.has_trophy(&"avantgarde") else 36.0) * float(style()["guard"])
	player.shake(0.15)
	Sfx.play(player, &"garde")
	if guard <= 0.0:
		guard = 45.0
		reel(0.0)
	return &"block"


## Déséquilibré : une demi-seconde sans agir.
func reel(protection := 0.75) -> void:
	_safe = protection
	_buffer = &""
	player._knight.stop()
	_enter(State.REEL)


func reset() -> void:
	director.cancel()
	guard_held = false
	guard = 100.0
	_buffer = &""
	_combo = 0
	Engine.time_scale = 1.0
	player._knight.stop()
	_enter(State.FREE)


# ---- mouvement, appelé par le joueur à chaque pas de physique

## Vitesse voulue au sol. Le joueur l'applique avec ses propres collisions.
func drive(wish: Vector3, speed: float, delta: float) -> Vector3:
	_t += delta
	_safe -= delta
	_combo_left -= delta
	_guard_age += delta
	_buffer_left -= delta
	if _buffer_left <= 0.0:
		_buffer = &""
	if state != State.GUARD:
		guard = minf(100.0, guard + delta * 22.0)
	match state:
		State.FREE:
			if guard_held:
				_enter(State.GUARD)
			elif _buffer != &"":
				_start_strike(_buffer)
		State.GUARD:
			if not guard_held:
				_enter(State.FREE)
			speed = minf(speed, 1.7)
		State.STRIKE:
			return _strike_step(wish)
		State.DODGE:
			if _t > DODGE_TIME:
				_enter(State.FREE)
			return _dir * 10.0 * (1.0 - 0.45 * _t / DODGE_TIME)
		State.REEL:
			if _t > 0.5:
				_enter(State.FREE)
			return Vector3.ZERO
		State.FINISHER, State.VAULT:
			return Vector3.ZERO
	# cercle de garde : pas mesurés autour de la cible, sauf en course
	if engaged() and not player.running() and _to_target().length() < 6.0:
		speed = minf(speed, 3.6)
	return wish * speed


func _strike_step(wish: Vector3) -> Vector3:
	var to := _to_target()
	if to.length() > 0.1:
		_dir = to.normalized()
	if not _landed and _t >= _hit_at:
		_landed = true
		_land()
	# enchaîner, parer ou esquiver dès que la lame est passée
	if _landed and _t > _hit_at + 0.12:
		if _buffer != &"":
			_combo_left = 1.0
			_start_strike(_buffer)
			return Vector3.ZERO
		if guard_held:
			player._knight.stop()
			_enter(State.GUARD)
			return Vector3.ZERO
		if wish.length() > 0.3 and _t > _hit_at + 0.3:
			player._knight.stop()
			_combo_left = 0.8
			_enter(State.FREE)
			return wish * 3.0
	if _t >= _end_at:
		_combo_left = 0.8
		_enter(State.FREE)
	if _t < _hit_at:
		var gap := to.length() - 1.35 if to.length() > 0.1 else 0.5
		return _dir * clampf(gap, 0.0, ADVANCE) / maxf(_hit_at - _t, 0.08) * 0.8 if gap > 0.05 and gap < ADVANCE else Vector3.ZERO
	return Vector3.ZERO


func _land() -> void:
	var damage := player.power() * (1.6 if _heavy else (1.25 if _clip == style()["lights"][2] else 1.0)) * float(style()["damage"])
	var any := false
	for g: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
		var to := g.global_position - player.global_position
		if not g.alive() or to.length() > float(style()["reach"]) or absf(to.y) > 1.8 or to.slide(Vector3.UP).normalized().dot(_dir) < (float(style()["arc"]) if _clip in [&"fauche", &"fauche2"] else 0.1):
			continue
		any = true
		var out := g.take_hit(damage, player.global_position, (42.0 if _heavy else 14.0) * float(style()["posture"]), _heavy)
		director.burst(g.head_position() - Vector3(0, 0.5, 0), Color(1, 0.9, 0.7) if out == &"guard" else g.aura(), 10 if out == &"guard" else 20)
		if out == &"break":
			director.slow(0.25, 0.22)
	if any:
		FortManager.noise(player.global_position, FortManager.hear["combat"])
		player.shake(0.24 if _heavy else 0.1)
		if Engine.time_scale == 1.0:
			director.slow(0.06, 0.09 if _heavy else 0.05) # arrêt sur l'impact


# ---- franchissements

## Roulé-boulé par-dessus un spectre proche : on retombe derrière lui, sa posture vacille.
func _vault_target() -> bool:
	var to := _to_target()
	if not player.is_on_floor() or to.length() > 2.6 or to.length() < 0.3 or to.normalized().dot(player.wish_direction()) < 0.3:
		return false
	var end := target.global_position + to.normalized() * 1.5
	var space := player.get_world_3d().direct_space_state
	var up := Vector3(0, 1.9, 0)
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(player.global_position + up, end + up, 1)).is_empty():
		return false
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(end + up, end - Vector3(0, 0.8, 0), 1))
	if ground.is_empty() or absf(ground["position"].y - player.global_position.y) > 0.8 or not _fits(ground["position"]):
		return false
	_path = [player.global_position, (player.global_position + end) * 0.5 + Vector3(0, 2.1, 0), ground["position"]]
	target.posture = minf(target.max_posture - 1.0, target.posture + 22.0)
	_begin_path()
	return true


## Rebord entre 0,6 et 1,9 m : il se hisse. Les murs des régions et les sceaux sont bien plus hauts.
func _climb() -> bool:
	var dir := player.wish_direction()
	if dir.length() < 0.3:
		return false
	dir = dir.normalized()
	var at := player.global_position
	var space := player.get_world_3d().direct_space_state
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.55, 0), at + Vector3(0, 0.55, 0) + dir * 0.95, 1))
	if wall.is_empty() or wall["collider"] is Seal:
		return false
	var over: Vector3 = wall["position"] + dir * 0.5
	var top := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(over.x, at.y + 2.3, over.z), Vector3(over.x, at.y + 0.5, over.z), 1))
	if top.is_empty() or top["normal"].y < 0.8 or top["position"].y - at.y > 1.9 or not _fits(top["position"]):
		return false
	_path = [at, Vector3(at.x, top["position"].y + 0.15, at.z), top["position"] + Vector3(0, 0.03, 0)]
	_dir = dir
	_begin_path()
	return true


func _fits(at: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.3
	body.height = 1.6
	q.shape = body
	q.transform.origin = at + Vector3(0, 0.95, 0)
	q.collision_mask = 1
	return player.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _begin_path() -> void:
	_enter(State.VAULT)
	player.velocity = Vector3.ZERO
	player._knight.strike(&"bond", 1.7)
	Sfx.play(player, &"esquive")


## Suit la courbe du saut. Vrai tant qu'elle dure.
func follow_path() -> bool:
	if state != State.VAULT:
		return false
	var k := clampf(_t / 0.5, 0.0, 1.0)
	var a := _path[0].lerp(_path[1], k)
	var b := _path[1].lerp(_path[2], k)
	player.global_position = a.lerp(b, k)
	if k >= 1.0:
		player._knight.stop()
		_safe = 0.15
		_enter(State.FREE)
	return true


## Direction que doit regarder le corps, nulle si le joueur décide.
func facing() -> Vector3:
	match state:
		State.STRIKE: return _dir
		State.FINISHER, State.VAULT: return Vector3.ZERO
		State.DODGE: return _to_target()
	if state == State.GUARD:
		return _to_target() if _to_target() != Vector3.ZERO else player.aim_direction()
	return _to_target() if engaged() and not player.running() and _to_target().length() < 6.0 else Vector3.ZERO
