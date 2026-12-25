class_name AxeMoveset
extends Node
## Les coups de la hache, lus dans data/hache.json : temps en images (60 par seconde), coûts, armure, matières touchées.
## Le contrôleur de combat garde la main sur les états ; ici, on choisit le coup, on le déroule et on règle l'impact.

## SwapAttach, HitboxOn, HitboxOff, CapeDampenOn, CapeDampenOff, CameraLockOn, CameraLockOff, FootLock, Rebound.
signal notified(event: StringName, move: String)

static var _data := {}

var c: ACCombatController
var player: Player
## Coup en cours : sa ligne du JSON, vide sinon.
var row := {}
var id := ""
var stamina := 100.0
var winded := false
## Côté qui frappe : tranchant ou bec.
var side := "tranchant"
var swap_left := 0.0 # fenêtre du dégainage offensif
var vaulted := 0.0
var riposte := 0.0
var camera_locked := false
## Dernier impact, pour les essais : [matière, point, étincelles].
var last_impact: Array = []

var _step := 0
var _rest := 0.0
var _start := 0.0 # secondes : lancement du geste, début, fin des touches, fin du coup
var _on := 0.0
var _off := 0.0
var _end := 0.0
var _launched := false
var _hit := {}
var _events: Array = []
var _bounced := false
var _pays := 1.0


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/hache.json"))
	return _data


static func sec(frames: float) -> float:
	return frames / float(data()["images_par_seconde"])


func _ready() -> void:
	player._knight.sheath.attached.connect(func(_blade: Node3D, _in_hand: bool) -> void: notified.emit(&"SwapAttach", id))


func on() -> bool:
	return c.two_hands and player._knight.sheath.axe


func busy() -> bool:
	return not row.is_empty()


## Avance les horloges, une fois par pas de physique.
func tick(delta: float) -> void:
	swap_left -= delta
	vaulted -= delta
	riposte -= delta
	_rest -= delta
	if _rest <= 0.0:
		stamina = minf(float(data()["endurance"]["max"]), stamina + delta * float(data()["endurance"]["retour_par_s"]))
	if busy() and c.state != ACCombatController.State.STRIKE:
		_over()


# ---- choix du coup

func choose(heavy: bool, combo: int) -> String:
	if swap_left > 0.0 and player._knight.sheath.state in [SwordSheath.State.SWAP, SwordSheath.State.DRAW, SwordSheath.State.HOLSTERED] or player._knight.sheath.state == SwordSheath.State.HOLSTERED:
		return "arrache"
	if riposte > 0.0 or c.dodger.counter_left > 0.0 and ACCombatController._there(c.target):
		return "crochet"
	if vaulted > 0.0:
		return "volte"
	if heavy:
		return "moulin" if (combo >= 3 or c._surrounded()) and not narrow() else "perce"
	if c.dodger.after > 0.0 or c.state == ACCombatController.State.DODGE:
		return "suite"
	if player.velocity.slide(Vector3.UP).length() > 5.2 and c.to_target().length() > 2.4 and player.running():
		return "elan"
	var chain: Array = data()["enchainement"]
	var pick: String = chain[combo % chain.size()]
	return String(data()["etroit"]["coup"]) if pick != "couperet" and narrow() else pick


## Un mur trop proche d'un côté : la hache ne balaie pas, elle tombe droit.
func narrow() -> bool:
	var space := player.get_world_3d().direct_space_state
	var at := player.global_position + Vector3(0, 1.25, 0)
	var ahead := c.to_target().normalized() if c.to_target().length() > 0.1 else player.body_heading()
	for s: float in [-1.0, 1.0]:
		var dir := (Vector3.UP.cross(ahead) * s + ahead * 0.35).normalized()
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + dir * float(data()["etroit"]["largeur"]), 1)).is_empty():
			return true
	return false


## Aide légère : sans cible, l'ennemi le plus proche dans un cône devant lui.
func assist() -> void:
	if ACCombatController._there(c.target):
		return
	var q: Dictionary = data()["aide_visee"]
	var ahead := player.wish_direction().normalized() if player.wish_direction().length() > 0.3 else player.aim_direction()
	var found := c._nearest(float(data()["garde"]["portee"]) + float(q["distance"]), func(g: Ghost) -> bool:
		return (g.global_position - player.global_position).slide(Vector3.UP).angle_to(ahead) < deg_to_rad(float(q["angle"])))
	if found:
		c.focus(found)


## Geste et côté d'une exécution, selon l'angle et la hauteur.
func finisher(g: Ghost) -> StringName:
	var to := (g.global_position - player.global_position)
	var where := "face"
	if g.stature > 1.5:
		where = "colosse"
	elif player.global_position.y - g.global_position.y > 0.6:
		where = "dessus"
	elif g.global_basis.z.dot(to.slide(Vector3.UP).normalized()) > 0.45:
		where = "dos"
	var q: Array = data()["executions"][where]
	turn(q[0], q[1])
	return StringName(q[0])


## Tourne le manche dans le poing pour que ce côté mène le geste.
func turn(clip: String, face: String) -> void:
	side = face
	var v: Array = data()["geste_du_poing"].get(clip, [0.0, -1.0])
	var s := 1.0 if face == "tranchant" else -1.0
	player._knight.sheath.roll = atan2(float(v[0]) * s, -float(v[1]) * s)


# ---- déroulé

func begin(move: String) -> void:
	var swapping := move == "arrache"
	_over()
	id = move
	row = data()["coups"][move]
	var q: Dictionary = data()["endurance"]
	winded = stamina < float(row["endurance"])
	stamina = maxf(0.0, stamina - float(row["endurance"]))
	_rest = float(q["delai_s"])
	_pays = float(q["essouffle_ralenti"]) if winded else 1.0
	_start = sec(float(row.get("attente", 0)))
	if swapping and player._knight.sheath.state == SwordSheath.State.SWAP: # le geste de changement est déjà entamé
		_start = maxf(0.0, _start - player._knight.sheath._t)
	_on = _start + sec(float(row["depart"])) * _pays
	_off = _on + sec(float(row["actif"]))
	_end = _off + sec(float(row["retour"]))
	_launched = false
	_bounced = false
	_hit = {}
	riposte = 0.0
	vaulted = 0.0
	swap_left = 0.0
	turn(row["geste"], row["cote"])
	_events = [[0.0, &"CapeDampenOn"], [_on * 0.6, &"FootLock"], [_on, &"HitboxOn"], [_off, &"HitboxOff"], [_end, &"CapeDampenOff"]]
	if row.get("lourd", false):
		_events.append_array([[0.0, &"CameraLockOn"], [_off, &"CameraLockOff"]])
	_events.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	c._hit_at = _on
	c._end_at = _end
	c._heavy = row.get("lourd", false)
	c._landed = false


## Un pas du coup. Renvoie la vitesse au sol.
func advance(t: float, wish: Vector3) -> Vector3:
	if not _launched and t >= _start:
		_launched = true
		var hit: float = Knight.STRIKES[StringName(row["geste"])]["hit"]
		player._knight.strike(StringName(row["geste"]), hit / maxf(0.05, _on - _start))
		Sfx.play(player, &"hache")
	while not _events.is_empty() and t >= float(_events[0][0]):
		_notify(_events.pop_front()[1])
	if _launched and not _bounced and t > _on * 0.55 and t <= _off:
		_probe_wall()
		if _bounced:
			return Vector3.ZERO
	if t >= _on and t <= _off + 0.001 and not _bounced:
		c._landed = true
		_touch()
	var q: Dictionary = data()["annulations"]
	if c._landed or _bounced:
		var since := (t - _off) * 60.0
		if c._buffer == &"swap" and since >= float(q["arme_apres"]):
			c._play_buffer()
			return Vector3.ZERO
		if c._buffer == &"dodge" and since >= float(q["esquive_apres"]) or c._buffer in [&"light", &"heavy"] and since >= float(q["enchaine_apres"]):
			c._combo_left = 1.0
			c._play_buffer()
			return Vector3.ZERO
		if c.guard_held and since >= float(q["garde_apres"]):
			player._knight.stop()
			c._enter(ACCombatController.State.GUARD)
			return Vector3.ZERO
		if wish.length() > 0.3 and since >= float(q["marche_apres"]):
			player._knight.stop()
			c._combo_left = 0.8
			c._enter(ACCombatController.State.FREE)
			return wish * 3.0
	if t >= _end:
		c._combo_left = 0.8
		c._enter(ACCombatController.State.FREE)
	if t < _on: # ancrage : il couvre juste la distance qui manque, rien de plus
		var to := c.to_target()
		var most := float(row["avance"])
		if id == "moulin" and c._surrounded():
			return Vector3.ZERO
		var gap := to.length() - 0.95 - c.target.girth if to.length() > 0.1 else (2.0 if id == "elan" else 0.4)
		return c._dir * clampf(gap, 0.0, most) / maxf(_on - t, 0.08) * 0.8 if gap > 0.05 and gap < most else Vector3.ZERO
	return Vector3.ZERO


func _notify(event: StringName) -> void:
	match event:
		&"CameraLockOn": camera_locked = true
		&"CameraLockOff": camera_locked = false
		&"CapeDampenOn": player._knight.cape_calm = 1.0
		&"CapeDampenOff": player._knight.cape_calm = 0.0
	notified.emit(event, id)


func _over() -> void:
	if row.is_empty():
		return
	while not _events.is_empty(): # rien ne reste ouvert, même si le coup est interrompu
		var e: StringName = _events.pop_front()[1]
		if String(e).ends_with("Off"):
			_notify(e)
	camera_locked = false
	player._knight.cape_calm = 0.0
	player._knight.sheath.roll = 0.0
	row = {}
	id = ""


## L'esquive coupe le début du coup, ou sa fin ; jamais le milieu, où le poids l'emporte.
func can_cancel(t: float) -> bool:
	var q: Dictionary = data()["annulations"]
	return t < (_start if id == "arrache" else _on * float(q["esquive_avant"])) or t > _off + sec(float(q["esquive_apres"])) or _bounced


## Armure du geste : un coup léger ne l'arrête pas. À bout de souffle, il n'en a plus.
func armoured(t: float) -> bool:
	if not busy() or winded or not row.has("armure"):
		return false
	var f := (t - _start) * 60.0
	return f >= float(row["armure"][0]) and f <= float(row["armure"][1])


# ---- impacts

## Point réel du fer qui mène le coup.
func contact() -> Vector3:
	return player._knight._axe.global_transform * (WarAxe.EDGE if side == "tranchant" else WarAxe.BEAK)


## Le fer rencontre la pierre : étincelles à cet endroit, et la hache rebondit au lieu d'entrer dans le mur.
func _probe_wall() -> void:
	if player._knight._axe.get_parent() != player._knight.sockets["hand_r"]:
		return
	var from := player.global_position + Vector3(0, 1.25, 0)
	var at := contact()
	var wall := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, at + (at - from).normalized() * 0.05, 1))
	if wall.is_empty() or absf(wall["normal"].y) > 0.7:
		return
	_bounced = true
	_impact("pierre", wall["position"], wall["normal"])
	player._knight.recoil()
	c._end_at = c._t + 0.34
	_end = c._end_at
	_off = c._t
	notified.emit(&"Rebound", id)


func _touch() -> void:
	var far := float(data()["garde"]["portee"]) + float(row["allonge"])
	var full := 1.0 + c.charge if row.get("charge", false) else 1.0
	var first := _hit.is_empty()
	for g: Ghost in player.get_tree().get_nodes_in_group(&"ghosts"):
		var to := g.global_position - player.global_position
		if _hit.has(g) or not g.alive() or to.length() > far + g.girth - 0.36 or absf(to.y) > 1.8:
			continue
		if float(row["ouverture"]) > -1.0 and to.slide(Vector3.UP).normalized().dot(c._dir) < float(row["ouverture"]):
			continue
		var eye := player.global_position + Vector3(0, 1.25, 0)
		if not player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, g.global_position + Vector3(0, 1.1 * g.stature, 0), 1)).is_empty():
			continue # un mur les sépare
		_hit[g] = true
		var matter := surface(g)
		var m: Dictionary = data()["matieres"][matter]
		var parried: bool = g.guarding and not row.get("lourd", false)
		var out := g.take_hit(player.power() * float(row["degats"]) * full * float(m[side]), player.global_position, float(row["posture"]) * full * (1.25 if side == "bec" and matter == "plaque" else 1.0), row.get("lourd", false))
		if row.get("brise_garde", false):
			g.guarding = false
		if row.has("tire") and g.alive() and to.length() > 1.3: # la barbe accroche et ramène
			g._push = -to.slide(Vector3.UP).normalized() * float(row["tire"]) / g.stature
		var there := contact()
		if there.distance_to(g.global_position + Vector3(0, 1.1 * g.stature, 0)) > 0.9 * g.stature:
			there = g.global_position + Vector3(0, 1.15 * g.stature, 0) - to.slide(Vector3.UP).normalized() * g.girth * 0.8
		_impact("plaque" if parried else matter, there, -to.normalized(), g)
		if out == &"break":
			c.director.slow(0.25, 0.22)
	if row.get("sol", false) and first and c._t - _on < 0.03:
		ImpactFx.ground(player.get_parent(), player.global_position + c._dir * 1.0, 0.5, player._biome())
	if first and not _hit.is_empty():
		FortManager.noise(player.global_position, FortManager.hear["combat"])


static func surface(g: Ghost) -> String:
	var body: Variant = g.get("body")
	return data()["corps"].get(body if body is String and body != "" else g.kind, "chair")


## Un seul endroit pour l'impact : son de la matière, étincelles au contact seulement, arrêt, caméra, vibration.
func _impact(matter: String, at: Vector3, normal: Vector3, g: Ghost = null) -> void:
	var m: Dictionary = data()["matieres"][matter]
	var n := int(m["etincelles"])
	Sfx.play(player, StringName(m["son"]))
	if n > 0:
		ImpactFx.sparks(player.get_parent(), at, n, normal, 55.0, 3.6, 0.4)
	if matter == "pierre":
		ImpactFx.debris(player.get_parent(), at, 9, normal)
	elif matter == "spectre" and g:
		c.director.burst(at, g.aura(), 14)
	elif n == 0:
		var e: Array = m["eclats"]
		c.director.burst(at, Color(float(e[0]), float(e[1]), float(e[2])) * 0.4, 12)
	last_impact = [matter, at, n]
	player.shake(float(row["camera"]))
	player.sway(c._dir, float(row["camera"]) * 2.0)
	player.touch.buzz(50 if c._heavy else 26, 1.0 if c._heavy else 0.65)
	if Engine.time_scale == 1.0:
		c.director.slow(0.05, sec(float(row["arret"]) * float(m["arret"])))
