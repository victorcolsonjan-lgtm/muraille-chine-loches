class_name MissionWalker
extends Ghost
## Personnage d'une mission : il marche, s'arrête, se retourne, parle, attend, fuit ou se bat.
## Même corps et mêmes déplacements que les autres adversaires ; allié, il ne peut ni attaquer ni être visé.

enum Way { STAND, ROUTE, FLEE, FIGHT, DOWN }

var mission: Mission
var data: Dictionary
var friend := false
var way := Way.STAND
var step := 0
var pause := 0.0
## Se retourne pendant l'arrêt : -1 rien, sinon temps écoulé.
var turning := -1.0
var held_back := false
var look_at_point := Vector3.INF

var _stand_yaw := 0.0
var _seen_for := 0.0


func _ready() -> void:
	kind = "neige"
	region = &""
	super()
	if friend:
		remove_from_group(&"ghosts")
		collision_layer = 0
	else:
		add_to_group(&"cibles")


func _make_body() -> Being:
	var b := MercenaryBody.new()
	b.livery = Color(String(data.get("teinte", "ffffff")))
	return b


func body_kind() -> String:
	return data["corps"]


func title() -> String:
	return data["nom"]


func aura() -> Color:
	return Color(1.0, 0.8, 0.5)


func _make_hud() -> EnemyOverheadHud:
	var h := super()
	if friend:
		h.process_mode = Node.PROCESS_MODE_DISABLED
		h.visible = false
	return h


func base() -> Array:
	return [90.0, 5.4 if way == Way.FLEE else 3.1, 15.0, float(data.get("vue", 12.0))]


func respawns() -> bool:
	return false


func executable() -> bool:
	return not friend and way != Way.DOWN and super()


func stand(yaw: float) -> void:
	way = Way.STAND
	_stand_yaw = yaw


func walk_from(i: int) -> void:
	way = Way.ROUTE
	step = i
	pause = 0.0
	turning = -1.0
	_goal = Vector3.INF


# ---------------- regard

func _perceive(watched: bool, to: Vector3, flat: Vector3, delta: float) -> bool:
	if friend or way != Way.ROUTE and not mission.listening():
		return false
	var seen := 0.0
	if watched and flat.length() < float(base()[3]):
		seen = FortManager.visibility(flat.length(), base()[3], flat.normalized().dot(global_basis.z), to.y, _player.crouched, _player.velocity.slide(Vector3.UP).length(), FortManager.light)
		if flat.length() < 2.2 and absf(to.y) < 1.8:
			seen = maxf(seen, 0.55)
		elif flat.length() > 6.5 and MissionManager.composed(_player):
			seen *= 0.2 # un passant tranquille, au loin
		if seen > 0.0 and not _sees(_player):
			seen = 0.0
	if seen > 0.0:
		_seen_for += delta
		_memory = 1.6
		_stimulus = _player.global_position
		suspicion = minf(100.0, suspicion + seen * 62.0 * delta)
	else:
		_seen_for = 0.0
		_memory -= delta
		if _memory <= 0.0:
			suspicion = maxf(0.0, suspicion - 13.0 * delta)
	return suspicion >= 100.0


func _spot() -> void:
	suspicion = 100.0
	Sfx.play(self, &"alerte")
	mission.spotted()


func hear(at: Vector3) -> void:
	if not friend and way == Way.ROUTE:
		suspicion = minf(92.0, maxf(suspicion + 9.0, 24.0))
		_memory = 2.2
		_stimulus = at


func _call_neighbours() -> void:
	pass


# ---------------- marche

func _calm_step(_speed: float, delta: float) -> Vector3:
	match way:
		Way.ROUTE: return _route_step(delta)
		Way.FLEE: return _flee_step(delta)
	var yaw := _stand_yaw
	if look_at_point != Vector3.INF:
		var d := look_at_point - global_position
		yaw = atan2(d.x, d.z)
	elif friend and _player and _player.global_position.distance_to(global_position) < 5.0:
		var d := _player.global_position - global_position
		yaw = atan2(d.x, d.z)
	global_rotation.y = lerp_angle(global_rotation.y, yaw, 1.0 - exp(-delta * 5.0))
	return Vector3.ZERO


func _route_step(delta: float) -> Vector3:
	var pace: float = data["allure"]
	if not friend and suspicion >= float(FortManager.doubt["curieux"]) and _stimulus != Vector3.INF:
		_face((_stimulus - global_position).slide(Vector3.UP), delta * 3.5) # il s'arrête et fixe
		return Vector3.ZERO
	if held_back:
		if _player:
			_face((_player.global_position - global_position).slide(Vector3.UP), delta * 4.0)
		return Vector3.ZERO
	if pause > 0.0:
		pause -= delta
		if turning >= 0.0: # coup d'œil par-dessus l'épaule, annoncé par un temps d'arrêt
			turning += delta
			if turning > 0.7:
				global_rotation.y = lerp_angle(global_rotation.y, _stand_yaw + PI * smoothstep(0.7, 1.4, turning) - PI * smoothstep(3.0, 3.8, turning) + 0.5 * sin(turning * 1.9) * float(turning > 1.4), minf(1.0, delta * 7.0))
		if pause <= 0.0:
			turning = -1.0
			mission.left(step)
			step += 1
		return Vector3.ZERO
	if step >= mission.steps():
		return Vector3.ZERO
	var goal := mission.point(step)
	if (goal - global_position).slide(Vector3.UP).length() < 0.8 and absf(goal.y - global_position.y) < 1.2:
		var e := mission.step_data(step)
		pause = maxf(float(e.get("arret", 0.0)), 0.05)
		_stand_yaw = global_rotation.y
		turning = 0.0 if e.get("retourne", false) else -1.0
		mission.reached(step)
		return Vector3.ZERO
	return _walk_to(goal, pace)


func flee(route_: Array) -> void:
	way = Way.FLEE
	route.assign(route_)
	_leg = 0
	_goal = Vector3.INF
	suspicion = 0.0
	_enter(Mood.PATROL)
	_being.gesture(&"hover_drift")


func _flee_step(_delta: float) -> Vector3:
	var goal := to_global_route(_leg)
	if (goal - global_position).slide(Vector3.UP).length() < 1.2 and absf(goal.y - global_position.y) < 1.6:
		if _leg == route.size() - 1:
			mission.escaped()
			return Vector3.ZERO
		_leg += 1
	return _walk_to(goal, base()[1])


## Il fait face. Vaincu, il se rend au lieu de mourir.
func fight() -> void:
	way = Way.FIGHT
	suspicion = 100.0
	_enter(Mood.ALERT)


func take_hit(damage: float, from: Vector3, posture_damage := 14.0, is_heavy := false) -> StringName:
	if friend or way == Way.DOWN:
		return &"hit"
	if way == Way.FLEE:
		mission.caught()
		return &"hit"
	var calm := way != Way.FIGHT
	if way == Way.FIGHT and hp - damage * float(stats["damage_taken"]) < max_hp * 0.25 and not guarding:
		mission.caught()
		return &"hit"
	var out := super(damage, from, posture_damage, is_heavy)
	if calm and out != &"kill":
		mission.spotted()
	return out


func yield_down() -> void:
	way = Way.DOWN
	velocity = Vector3.ZERO
	hp = maxf(hp, 1.0)
	_enter(Mood.PATROL)
	_being.gesture(&"broken")


func die(executed: bool) -> void:
	way = Way.DOWN
	super(executed)
	mission.killed()


func _gives_up(_watched: bool, _to: Vector3, flat: Vector3) -> bool:
	return way != Way.FIGHT or flat.length() > 40.0


func _lose() -> void:
	mission.lost()


func _patrol_step(_speed: float, _delta: float) -> Vector3:
	return Vector3.ZERO
