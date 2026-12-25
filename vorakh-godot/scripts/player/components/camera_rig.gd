class_name CameraRig
extends Node
## La caméra à la troisième personne : états, cadrage, obstacles, inclinaison, aides. Le bras (SpringArm3D) ne sert plus que
## de porte-caméra : les obstacles sont cherchés ici, pour entrer en douceur au lieu de sauter sur le visage.

enum State { EXPLORATION, SPRINT, SAUT, COMBAT, VERROU, INFILTRATION, SENS, COULOIR, ESCALADE, CHEVAL }
const KEYS := ["exploration", "sprint", "saut", "combat", "verrou", "infiltration", "sens", "couloir", "escalade", "cheval"]

var player: Player
var state := State.EXPLORATION
var fov := 60.0
var length := 4.2
## Longueur libre derrière lui, telle que vue par la sphère et ses moustaches.
var room := 9.0
## 0 : libre, 1 : collé au mur.
var tight := 0.0
var sense := 0.0 # secondes de sens de l'aigle
var crowd := 0
var narrow := false
var _v := {} # valeur -> [valeur, vitesse]
var _wait := 0.0
var _scan := 0.0
var _drop := 0.0
var _slope := 0.0
var _assist := 0.0
var _ledge := Vector3.INF
var _ledge_left := 0.0
var _last := -1
var _body := Vector3.INF
var _inside := 0.0


func setup(p: Player) -> void:
	player = p
	p.arm.collision_mask = 0
	ACQuestDirector.eagle_pulse_triggered.connect(func(_o: Vector3, _c: Color, _r: float) -> void: sense = 3.0)


func pick() -> State:
	var c := player.combat
	if player.horse:
		return State.CHEVAL
	if c.state == ACCombatController.State.CLIMB or _ledge_left > 0.0:
		return State.ESCALADE
	if c.lock_on.on():
		return State.VERROU
	if c.engaged() or crowd > 0:
		return State.COMBAT
	if sense > 0.0:
		return State.SENS
	if narrow:
		return State.COULOIR
	if player.crouched or player.stash:
		return State.INFILTRATION
	if c.state == ACCombatController.State.VAULT or player._air > 0.25:
		return State.SAUT
	return State.SPRINT if player.mover.sprinting() else State.EXPLORATION


## Le sommet franchi : pendant ce temps le rebord ne repousse pas la caméra.
func crest(at: Vector3) -> void:
	_ledge = at
	_ledge_left = float(CameraProfile.of("escalade")["fondu_sommet_s"])


## Une esquive ou un coup vient de partir : la caméra glissera vers l'adversaire si le pouce ne la tient pas.
func nudge() -> void:
	_assist = float(CameraProfile.of("aide_visee")["duree_s"])


func pitch_limits() -> Vector2:
	var q := CameraProfile.of("inclinaison")
	if player.first_person and player.horse == null:
		return Vector2(-1.4, 1.4)
	var up := state == State.ESCALADE
	return Vector2(deg_to_rad(q["escalade_bas" if up else "bas"]), deg_to_rad(q["escalade_haut" if up else "haut"]))


func step(delta: float) -> void:
	if delta <= 0.0:
		return
	sense -= delta
	_ledge_left -= delta
	_assist -= delta
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.1
		_look_around()
	state = pick()
	if state != _last:
		_last = state
	var shape: Dictionary = CameraProfile.of("etats")[KEYS[state]]
	var add := CameraProfile.of("ajouts")
	var hit := CameraProfile.of("collision")
	var eye := player.first_person and player.horse == null
	var time: float = shape["fondu"]
	var far: float = shape["distance"] * float(player.touch.values["recul"])
	if state in [State.COMBAT, State.VERROU]:
		far += minf(float(add["ennemis_max_m"]), maxi(0, crowd - 1) * float(add["par_ennemi_m"]))
		if state == State.VERROU:
			far += player.combat.lock_on.pull()
		if narrow:
			far = minf(far, 3.6)
	var move: float = player.touch.values["camera"]
	var base_fov: float = CameraProfile.of("etats")["exploration"]["fov"]
	fov = _ease("fov", lerpf(base_fov, shape["fov"], move if state == State.SPRINT else 1.0), time, delta)
	var want := _ease("distance", 0.0 if eye else far, 0.25 if eye else time, delta)
	var side := _ease("epaule", 0.0 if eye else float(shape["epaule"]), time, delta)
	var tall := 2.35 if player.horse else (1.12 if player.crouched or player.stash else 1.65)
	var rise := 0.0 if eye else float(shape["hauteur"]) + (float(add["vide_hauteur"]) if _drop > float(add["vide_m"]) and state in [State.EXPLORATION, State.INFILTRATION, State.SENS] else 0.0) + tight * float(hit["serre_hauteur"])
	tall = _ease("hauteur", tall + rise, time, delta)
	_follow(tall, delta)
	_turn(delta)
	var tilt := _ease("pente", 0.0 if eye else _slope * deg_to_rad(add["pente_degres"]), 0.8, delta)
	player.arm.rotation.x = tilt
	var limits := pitch_limits()
	player.head.rotation.x = clampf(player.head.rotation.x, limits.x, limits.y) if absf(player.head.rotation.x) < 0.1 or state != State.EXPLORATION else lerpf(player.head.rotation.x, clampf(player.head.rotation.x, limits.x, limits.y), 1.0 - exp(-delta * 8.0))
	_avoid(want, side, eye, delta)


func _ease(id: String, goal: float, time: float, delta: float) -> float:
	if not _v.has(id):
		_v[id] = [goal, 0.0]
	_v[id] = CameraProfile.spring(_v[id][0], _v[id][1], goal, time, delta)
	return _v[id][0]


## Le point visé suit le corps à chaque image affichée, pas à chaque pas de physique : fluide à 60 comme à 120 Hz.
## La hauteur suit plus doucement : les marches ne secouent pas.
func _follow(tall: float, delta: float) -> void:
	var at := player.global_position
	if _body.distance_to(at) > 2.0:
		_body = at
	var flat := _body.lerp(at, 1.0 - exp(-delta * 30.0))
	_body = Vector3(flat.x, lerpf(_body.y, at.y, 1.0 - exp(-delta * (30.0 if player._air > 0.1 or player.horse else 12.0))), flat.z)
	player.head.global_position = _body + Vector3(0, tall, 0)


## Aides, seulement au doigt et seulement quand le pouce ne tourne pas la caméra.
func _turn(delta: float) -> void:
	var pad := player.hud.touch
	if pad == null or player.locked or player.horse or player.hud.is_choosing():
		return
	var free := pad.look.still
	var climb := CameraProfile.of("escalade")
	if player.combat.state == ACCombatController.State.CLIMB:
		if free > float(climb["sans_drag_s"]):
			var dir := player.combat.climb.dir
			player.rotation.y = lerp_angle(player.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-delta * float(climb["alignement"])))
			player.head.rotation.x = lerpf(player.head.rotation.x, 0.22, 1.0 - exp(-delta * float(climb["alignement"])))
		return
	if player.combat.lock_on.on():
		return
	var aim := CameraProfile.of("aide_visee")
	var strength: float = player.touch.values["aide"]
	var to := player.combat.to_target()
	if _assist > 0.0 and strength > 0.0 and free > float(aim["sans_drag_s"]) and to != Vector3.ZERO and player.combat.engaged():
		var gap := angle_difference(player.rotation.y, atan2(-to.x, -to.z))
		var dead := deg_to_rad(aim["angle_mort_deg"])
		if absf(gap) > dead:
			player.rotation.y += signf(gap) * minf(absf(gap) - dead, deg_to_rad(aim["vitesse_deg_s"]) * strength * 2.0 * delta)
		return
	var walk := CameraProfile.of("suivi_marche")
	strength = player.touch.values["suivi"]
	if strength > 0.0 and free > float(walk["sans_drag_s"]) and not player.combat.engaged() and absf(player.touch_move.x) > 0.3 and player.is_on_floor():
		player.rotation.y -= player.touch_move.x * deg_to_rad(walk["vitesse_deg_s"]) * strength * 2.0 * clampf((free - float(walk["sans_drag_s"])) * 2.0, 0.0, 1.0) * delta


## Deux à dix fois par seconde suffisent : foule, largeur du passage, vide devant, pente.
func _look_around() -> void:
	var add := CameraProfile.of("ajouts")
	crowd = 0
	for g: Ghost in player.get_tree().get_nodes_in_group(&"ghosts"):
		if g.alive() and g.hunting() and g.is_physics_processing() and g.global_position.distance_to(player.global_position) < float(add["rayon_ennemis"]):
			crowd += 1
	var hall := CameraProfile.of("couloir")
	var from := player.global_position + Vector3(0, 1.4, 0)
	var right := player.global_basis.x
	var reach: float = hall["portee"]
	var width := _clear(from, right, reach) + _clear(from, -right, reach)
	narrow = width < float(hall["largeur_sortie" if narrow else "largeur_entree"]) and player.horse == null
	var way := player.velocity.slide(Vector3.UP)
	way = way.normalized() if way.length() > 0.5 else player.aim_direction()
	var ground := _ray(from + way * 1.6, from + way * 1.6 + Vector3.DOWN * 8.0)
	var here := player.global_position.y
	var below: float = here - ground["position"].y if ground else 8.0
	_drop = below if player.is_on_floor() and _clear(from, way, 1.6) > 1.5 else 0.0
	_slope = clampf(-below / 0.9, -1.0, 1.0) if player.is_on_floor() and absf(below) < 1.2 and absf(below) > 0.15 else 0.0


func _ray(a: Vector3, b: Vector3) -> Dictionary:
	return player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1, _skip()))


func _clear(from: Vector3, dir: Vector3, reach: float) -> float:
	var h := _ray(from, from + dir * reach)
	return from.distance_to(h["position"]) if h else reach


func _skip() -> Array[RID]:
	var out: Array[RID] = [player.get_rid()]
	if player.horse:
		out.append(player.horse.get_rid())
	return out


## Distance libre pour une sphère lancée de from vers dir.
func _sweep(from: Vector3, dir: Vector3, reach: float, radius: float) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = radius
	q.shape = ball
	q.collision_mask = 1
	q.exclude = _skip()
	q.transform.origin = from
	q.motion = dir * reach
	var space := player.get_world_3d().direct_space_state
	var free := space.cast_motion(q)[0] * reach
	if free < reach and _ledge_left > 0.0: # le rebord qu'il vient de franchir ne compte pas
		q.transform.origin = from + dir * (free + 0.05)
		q.motion = Vector3.ZERO
		var touch := space.get_rest_info(q)
		if touch and (touch["point"] as Vector3).distance_to(_ledge) < float(CameraProfile.of("escalade")["rebord_ignore_m"]):
			return reach
	return free


func _avoid(want: float, side: float, eye: bool, delta: float) -> void:
	var hit := CameraProfile.of("collision")
	var radius: float = hit["rayon"]
	var head := player.head.global_position
	# l'épaule d'abord : le pivot ne doit pas naître dans un mur
	var across := player.head.global_basis.x
	var give := _sweep(head, across, side, radius) if side > 0.02 else side
	player.arm.position.x = minf(side, _ease("ecart", give, 0.12, delta))
	var from := player.arm.global_position
	var back := player.arm.global_basis.z
	if eye:
		length = want
		tight = 0.0
	else:
		room = _sweep(from, back, want, radius) - float(hit["marge"]) * float(want > 0.5)
		# moustaches : un mur qui arrive de côté rapproche la caméra avant de la toucher
		var ask := room
		for i in 2:
			for s: float in [-1.0, 1.0]:
				var a := deg_to_rad(float(hit["moustaches_deg"][i])) * s
				var free := _sweep(from, back.rotated(Vector3.UP, a), want, radius)
				ask = minf(ask, lerpf(free, want, [0.35, 0.7][i]))
		ask = clampf(ask, minf(float(hit["distance_min"]), maxf(room, 0.35)), want)
		var was := length
		if ask < length:
			_wait = float(hit["attente_s"])
			length = lerpf(length, ask, 1.0 - exp(-delta / float(hit["approche_s"])))
		else:
			_wait -= delta
			if _wait <= 0.0 or want < length:
				length = lerpf(length, ask, 1.0 - exp(-delta * 4.0 / float(hit["retour_s"])))
		length = move_toward(was, length, float(hit["vitesse_max"]) * delta)
		tight = clampf(1.0 - length / maxf(want, 0.1) * 1.6, 0.0, 1.0)
	_inside = _inside + delta if length > room + 0.3 and not eye else 0.0
	player.arm.spring_length = length
	player._knight.cape_near = 1.0 if length < float(hit["cape_m"]) and not eye else 0.0
