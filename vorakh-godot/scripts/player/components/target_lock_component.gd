class_name TargetLockComponent
extends Node
## Verrouillage ferme : la caméra tient la cible, Vaelen lui fait face et tourne autour. Un coup de regard change de cible.

signal changed(ghost: Ghost)

const RANGE := 16.0
const LOSE := 22.0
const BLIND := 2.5 # secondes derrière un mur avant de lâcher
const FLICK := 0.30 # radians de regard pour passer à la cible voisine

var player: Player
var target: Ghost
var _blind := 0.0
var _flick := 0.0
var _rest := 0.0
var _had := false


func on() -> bool:
	return ACCombatController._there(target)


func toggle() -> void:
	if on():
		_take(null)
	else:
		_take(_best(func(g: Ghost) -> float:
			var to := (g.global_position - player.global_position).slide(Vector3.UP)
			return to.length() - 7.0 * to.normalized().dot(player.aim_direction()) - (3.0 if g.hunting() else 0.0)))
		if target == null:
			QuestManager.message.emit("Aucune cible en vue")


func release() -> void:
	_take(null)


## way : -1 à gauche, +1 à droite sur l'écran. Prend le plus proche voisin de ce côté.
func switch(way: float) -> void:
	if not on() or _rest > 0.0:
		return
	var here := player.aim_direction()
	var from := here.signed_angle_to((target.global_position - player.global_position).slide(Vector3.UP), Vector3.UP)
	var next := _best(func(g: Ghost) -> float:
		if g == target:
			return INF
		var a := here.signed_angle_to((g.global_position - player.global_position).slide(Vector3.UP), Vector3.UP) - from
		return absf(a) * 4.0 + g.global_position.distance_to(player.global_position) * 0.15 if a * way < -0.02 else INF)
	if next:
		_take(next)
		_rest = 0.35


## Le regard ne fait plus tourner la caméra : il désigne la cible suivante.
func look(delta: Vector2) -> void:
	_flick += delta.x
	if absf(_flick) > FLICK:
		switch(signf(_flick))
		_flick = 0.0


func _best(score: Callable) -> Ghost:
	var best := INF
	var out: Ghost = null
	for g: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
		if not g.alive() or not g.visible or not g.is_physics_processing() or g.global_position.distance_to(player.global_position) > RANGE or not g._sees(player):
			continue
		var s: float = score.call(g)
		if s < best:
			best = s
			out = g
	return out


func _take(g: Ghost) -> void:
	if g == target:
		return
	target = g
	_had = g != null
	_blind = 0.0
	_flick = 0.0
	Sfx.play(player, &"verrou")
	changed.emit(g)


func _physics_process(delta: float) -> void:
	_rest -= delta
	_flick = move_toward(_flick, 0.0, delta * 0.5)
	if target == null and not _had:
		return
	if not on(): # tombée : la suivante qui nous chasse, sinon on relâche
		_take(_best(func(g: Ghost) -> float: return g.global_position.distance_to(player.global_position) if g.hunting() else INF))
		return
	_blind = 0.0 if target._sees(player) else _blind + delta
	if _blind > BLIND or target.global_position.distance_to(player.global_position) > LOSE or player.horse or player.stash or player.hp <= 0.0:
		_take(null)


## Point regardé : la poitrine, plus haut pour un géant.
func point() -> Vector3:
	return target.global_position + Vector3(0, 1.25 * target.stature, 0)


## Recul supplémentaire du bras de caméra devant un grand adversaire.
func pull() -> float:
	return clampf((target.stature - 1.0) * 1.6, 0.0, 3.2) if on() else 0.0


## Tourne la caméra vers la cible, sans à-coup.
func aim(delta: float) -> void:
	if not on() or player.locked:
		return
	var to := point() - player.head.global_position
	var flat := to.slide(Vector3.UP).length()
	if flat < 0.4:
		return
	var k := 1.0 - exp(-delta * float(CameraProfile.of("verrou")["amortissement"]))
	player.rotation.y = lerp_angle(player.rotation.y, atan2(-to.x, -to.z), k)
	player.head.rotation.x = lerpf(player.head.rotation.x, clampf(atan2(to.y, flat) - 0.10, -0.6, 0.62), k)
