class_name ACCombatController
extends Node
## Combat de Vaelen, enfant du joueur : verrouillage souple, cercle de garde, coups enchaînés, parade, esquive,
## saut par-dessus, escalade d'un rebord, exécution et enchaînement. Le joueur reste seul maître de sa physique.

signal parry_succeeded(ghost: Ghost)

## CHARGE : coup lourd armé et tenu. PLUNGE : attaque en l'air, jusqu'au sol.
enum State { FREE, STRIKE, GUARD, DODGE, REEL, VAULT, FINISHER, CHARGE, PLUNGE, CLIMB }

## Enchaînements de chaque posture ; le troisième coup conclut. À deux mains : plus lent, plus large, plus lourd.
## Distances de danger : poursuivi, repéré, simple approche.
const DANGER_HUNT := 22.0
const DANGER_ALERT := 13.0
const DANGER_NEAR := 7.5
const ONE := { "lights": [&"taille", &"revers", &"estoc"], "heavy": &"estoc_long", "damage": 1.0, "posture": 1.0, "reach": 2.5, "arc": 0.1, "guard": 1.0, "parry": 0.0 }
const TWO := { "lights": [&"fauche", &"fauche2", &"fendoir"], "heavy": &"fendoir", "damage": 1.4, "posture": 1.7, "reach": 3.0, "arc": -0.25, "guard": 0.7, "parry": -0.03 }
## Hache : ces lignes ne servent qu'à la garde et aux exécutions ; ses coups viennent d'AxeMoveset.
const AXE := { "lights": [&"fauche", &"fauche2", &"fendoir"], "heavy": &"fendoir", "damage": 1.3, "posture": 1.9, "reach": 2.6, "arc": -0.25, "guard": 0.75, "parry": -0.02 }
const SIGHT := 9.0
const ADVANCE := 3.4 # distance maximale rattrapée par un coup
const CHARGE_FULL := 0.9 # secondes tenues pour la pleine puissance
const CHARGE_MAX := 1.25 # au-delà, le coup part seul
## Attaques contextuelles : dégâts, posture, allonge en plus, ouverture (-1 = tout autour), lourde ou non, distance rattrapée.
const MOVES := {
	"brise": [1.9, 46.0, 0.2, 0.0, true, 2.2], "elan": [1.35, 24.0, 0.2, 0.0, false, 5.0], "suite": [1.15, 18.0, 0.1, 0.0, false, 3.0],
	"contre": [1.9, 48.0, 0.3, 0.0, true, 3.6], "cyclone": [1.45, 34.0, 0.4, -1.0, true, 3.0], "aplomb": [1.7, 44.0, 0.1, -0.3, true, 0.8],
}
const BUFFER := 0.35

var player: Player
var director := FinisherDirector.new()
var dodger := DodgeComponent.new()
var lock_on := TargetLockComponent.new()
var climb := ClimbComponent.new()
## Coups de la hache (data/hache.json).
var axe := AxeMoveset.new()
var state: State = State.FREE
var target: Ghost
## Garde tenue (bouton maintenu). Sa pression ouvre la fenêtre de parade.
var guard_held := false
var guard := 100.0
var two_hands := false
## Bouton d'attaque lourde maintenu.
var heavy_held := false
var charge := 0.0 # 0 à 1
var move := "" # attaque contextuelle en cours, vide pour un coup de l'enchaînement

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
var _watch := 0.0
var _danger := false
var _safe := 0.0


func _ready() -> void:
	director.player = player
	add_child(director)
	director.finished.connect(_on_finisher_over)
	dodger.player = player
	add_child(dodger)
	lock_on.player = player
	add_child(lock_on)
	climb.player = player
	add_child(climb)
	axe.player = player
	axe.c = self
	add_child(axe)


# ---- cible

func _process(delta: float) -> void:
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.1
		_pick()


func _pick() -> void:
	if lock_on.on():
		target = lock_on.target
		return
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


## Un spectre le chasse de près, ou il en a verrouillé un : posture de combat.
func engaged() -> bool:
	return _there(target) and (target.hunting() or lock_on.on())


## Un danger approche : un ennemi le chasse ou l'a repéré, ou vient sur lui. Accroupi ou caché, il garde l'arme au
## fourreau tant que personne ne le poursuit ; à cheval, on ne dégaine pas. Vérifié cinq fois par seconde.
func danger(delta: float) -> bool:
	_watch -= delta
	if _watch > 0.0:
		return _danger
	_watch = 0.2
	_danger = player.horse == null and (engaged() or menace() != null)
	return _danger


## L'ennemi qui justifie de dégainer, le plus proche, ou null.
func menace() -> Ghost:
	var best: Ghost = null
	var near := INF
	# en filature ou dans une foule, sortir l'arme le trahirait : seul un poursuivant l'y oblige
	var incognito := MissionManager.active != null and MissionManager.active.contains(player.global_position)
	for g: Ghost in player.get_tree().get_nodes_in_group(&"ghosts"):
		if not _there(g) or not g.visible or not g.is_physics_processing():
			continue
		var to := player.global_position - g.global_position
		var d := to.length()
		if absf(to.y) > 3.5 or d >= near:
			continue
		var close: bool
		if g.hunting():
			close = d < DANGER_HUNT
		elif player.crouched or player.stash or incognito:
			close = false # discrétion : lame au fourreau
		elif g.mind() >= FortManager.Suspicion.CURIEUX:
			close = d < DANGER_ALERT
		else: # il ignore Vaelen, mais il arrive droit sur lui
			close = d < DANGER_NEAR and (d < 3.5 or g.velocity.dot(to) > 0.25 * d)
		if close:
			best = g
			near = d
	return best


## Encore là, debout, et dans le monde.
static func _there(g: Variant) -> bool:
	return is_instance_valid(g) and g is Ghost and g.is_inside_tree() and g.alive()


## Vise tout de suite celui-ci (il vient d'attaquer).
func focus(g: Ghost) -> void:
	if not lock_on.on():
		target = g
		_scan = 0.8


## Fait-il face à sa cible en marchant ?
func squared_up() -> bool:
	return engaged() and not player.running() and to_target().length() < (TargetLockComponent.RANGE if lock_on.on() else 6.0)


func style() -> Dictionary:
	return AXE if axe.on() else TWO if two_hands else ONE


## Passe de l'épée longue à une main à l'espadon à deux mains, et retour.
func switch_stance() -> bool:
	if not state in [State.FREE, State.GUARD]:
		return false
	two_hands = not two_hands
	_combo = 0
	player._knight.stance(two_hands)
	if two_hands:
		axe.swap_left = float(AxeMoveset.data()["changement"]["fenetre_attaque"])
	Sfx.play(player, &"arme")
	return true


## Change l'arme du dos : hache ou espadon. Jamais en plein combat.
func switch_back() -> bool:
	if not state in [State.FREE, State.GUARD] or engaged():
		return false
	player._knight.sheath.carry(not player._knight.sheath.axe)
	Sfx.play(player, &"arme")
	return true


func to_target() -> Vector3:
	return (target.global_position - player.global_position).slide(Vector3.UP) if _there(target) else Vector3.ZERO


# ---- ordres

func light() -> void:
	_order(&"light")


func heavy() -> void:
	_order(&"heavy")


## Coup lourd au bouton : relâché, il frappe aussitôt ; tenu, il se charge.
func press_heavy() -> void:
	heavy_held = true
	heavy()


func release_heavy() -> void:
	heavy_held = false


func _order(what: StringName) -> void:
	if state in [State.FREE, State.GUARD]:
		_start_strike(what)
	else:
		keep(what)


## Retient une commande donnée trop tôt : elle part dès que le geste en cours le permet.
func keep(what: StringName) -> void:
	_buffer = what
	_buffer_left = BUFFER


func press_guard() -> void:
	guard_held = true
	_guard_age = 0.0
	if state == State.FREE or state == State.STRIKE and _landed:
		_enter(State.GUARD)


func release_guard() -> void:
	guard_held = false


## Pression brève du bouton d'esquive.
func dodge() -> void:
	dodger.press()
	dodger.release()


func can_dodge() -> bool:
	if state == State.STRIKE and axe.busy():
		return axe.can_cancel(_t)
	return state in [State.FREE, State.GUARD, State.STRIKE, State.CHARGE]


func enter_dodge() -> void:
	if state != State.DODGE:
		_enter(State.DODGE)


func leave_dodge() -> void:
	if state == State.DODGE:
		player._knight.stop()
		_enter(State.FREE)


## Saut contextuel. Renvoie vrai si le saut ordinaire ne doit pas avoir lieu.
func jump() -> bool:
	if state in [State.FINISHER, State.VAULT, State.REEL]:
		return true
	return engaged() and _vault_target() or climb.grab(climb.near(player.wish_direction())) or _climb()


func _enter(s: State) -> void:
	state = s
	_t = 0.0
	player._knight.guard(s == State.GUARD)


func _start_strike(what: StringName) -> void:
	player.camera.nudge()
	_heavy = what == &"heavy"
	_buffer = &""
	dodger.cancel()
	if player.airborne():
		_plunge()
		return
	if try_execute():
		return
	if _combo_left <= 0.0:
		_combo = 0
	if axe.on():
		var pick := axe.choose(_heavy, _combo)
		_combo = 0 if _heavy else _combo + 1
		dodger.after = 0.0
		if pick == "crochet":
			dodger.counter_left = 0.0
		_play_axe(pick)
		return
	move = _context()
	if move != "":
		_clip = StringName(move + ("2" if two_hands else "1"))
	else:
		_clip = style()["heavy"] if _heavy else style()["lights"][_combo % 3]
	_combo = 0 if _heavy else _combo + 1
	dodger.after = 0.0
	if move == "contre":
		dodger.counter_left = 0.0
	_play_strike()


## Quelle attaque la situation appelle-t-elle ? Vide : la suite de l'enchaînement.
func _context() -> String:
	if _heavy:
		return "cyclone" if _combo >= 2 or _surrounded() else ""
	if dodger.counter_left > 0.0 and _there(target):
		return "contre"
	if dodger.after > 0.0 or state == State.DODGE:
		return "suite"
	if player.velocity.slide(Vector3.UP).length() > 5.2 and to_target().length() > 2.4 and player.running():
		return "elan"
	return ""


func _surrounded() -> bool:
	var near := 0
	var behind := false
	var face := player.body_heading()
	for g: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
		var to := (g.global_position - player.global_position).slide(Vector3.UP)
		if g.hunting() and to.length() < 3.4:
			near += 1
			behind = behind or to.normalized().dot(face) < 0.1
	return near >= 2 and behind


## Il arme en vol ; la lame tombe avec lui.
func _plunge() -> void:
	move = "aplomb"
	_clip = StringName("aplomb" + ("2" if two_hands else "1"))
	_enter(State.PLUNGE)
	player._knight.strike(StringName("aerien" + ("2" if two_hands else "1")), 1.5)
	var to := to_target()
	_dir = to.normalized() if to.length() > 0.1 and to.length() < 4.0 else player.body_heading()
	Sfx.play(player, &"arme")


## Le joueur vient de toucher le sol.
func touch_down() -> void:
	if state == State.PLUNGE:
		_heavy = true
		if axe.on():
			_play_axe("aplomb")
			return
		_play_strike()


func _enter_charge() -> void:
	charge = 0.0
	_enter(State.CHARGE)
	player._knight.strike(StringName("charge" + ("2" if two_hands else "1")), 1.0)
	Sfx.play(player, &"charge")


func _release_charge() -> void:
	charge = clampf(_t / CHARGE_FULL, 0.0, 1.0)
	if axe.on():
		_play_axe("ecrase")
		return
	move = "brise"
	_clip = StringName("brise" + ("2" if two_hands else "1"))
	_heavy = true
	_play_strike()


## Coup de hache : mêmes états, temps et effets lus dans data/hache.json.
func _play_axe(pick: String) -> void:
	move = "hache"
	axe.assist()
	_enter(State.STRIKE)
	axe.begin(pick)
	var to := to_target()
	if to.length() > 0.1:
		_dir = to.normalized()
	else:
		_dir = player.wish_direction().normalized() if player.wish_direction().length() > 0.3 else player.aim_direction()


func _play_strike() -> void:
	var data: Dictionary = Knight.STRIKES[_clip]
	var speed: float = data["speed"]
	_hit_at = data["hit"] / speed
	_end_at = data["length"] / speed
	_landed = false
	_enter(State.STRIKE)
	player._knight.strike(_clip, speed)
	var to := to_target()
	if to.length() > 0.1:
		_dir = to.normalized()
	elif move == "": # sans cible, le coup part où va le manche, sinon où regarde la caméra
		_dir = player.wish_direction().normalized() if player.wish_direction().length() > 0.3 else player.aim_direction()
	elif not move in ["aplomb", "brise"]:
		_dir = player.wish_direction().normalized() if player.wish_direction().length() > 0.3 else player.body_heading()
	player.sway(_dir, 1.0 if _heavy else 0.5)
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
			return director.execute(next, axe.finisher(next) if axe.on() else style()["lights"][randi() % 3], true)
	var ready_ := _nearest(3.4, func(g: Ghost) -> bool: return g.executable() and (g.hunting() or (g.global_position - player.global_position).slide(Vector3.UP).normalized().dot(player.aim_direction()) > 0.2))
	if ready_ and axe.on():
		clip = axe.finisher(ready_)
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
	player._knight.sheath.roll = 0.0
	_safe = 0.45
	_combo_left = 0.0
	_enter(State.FREE)
	if chain_open and _buffer != &"":
		_start_strike(_buffer)


# ---- coups reçus

## Renvoie "parry", "block", "dodge" ou "hit".
func receive(ghost: Ghost) -> StringName:
	if _safe > 0.0 or dodger.safe_left > 0.0 or state in [State.FINISHER, State.VAULT]:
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
		axe.riposte = 1.2
		director.slow(0.08, 0.09, 0.25, 0.3) # arrêt bref, puis ralenti
		player.shake(0.35)
		director.burst(player.global_position + to_target().normalized() * 0.8 + Vector3(0, 1.3, 0), Color(1.0, 0.75, 0.35), 40)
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
func reel(protection := 0.75, brutal := true) -> void:
	if not brutal and state == State.STRIKE and axe.armoured(_t):
		return # le poids de la hache l'emporte
	_safe = protection
	_buffer = &""
	dodger.cancel()
	charge = 0.0
	player._knight.strike(&"vacille", 1.7)
	_enter(State.REEL)


func reset() -> void:
	director.cancel()
	guard_held = false
	heavy_held = false
	charge = 0.0
	dodger.reset()
	lock_on.release()
	guard = 100.0
	_buffer = &""
	_combo = 0
	Engine.time_scale = 1.0
	player._knight.stop()
	_enter(State.FREE)
	axe._over()
	axe.stamina = 100.0


# ---- mouvement, appelé par le joueur à chaque pas de physique

## Vitesse voulue au sol. Le joueur l'applique avec ses propres collisions.
func drive(wish: Vector3, speed: float, delta: float) -> Vector3:
	_t += delta
	axe.tick(delta)
	_safe -= delta
	_combo_left -= delta
	_guard_age += delta
	if state != State.DODGE: # une commande donnée pendant l'esquive attend sa fin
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
				_play_buffer()
		State.GUARD:
			if not guard_held:
				_enter(State.FREE)
			speed = minf(speed, 1.7)
		State.STRIKE:
			return _strike_step(wish)
		State.DODGE:
			var v := dodger.step(delta)
			if _buffer in [&"light", &"heavy"] and dodger.active() and dodger.ready_to_chain():
				_combo_left = maxf(_combo_left, 0.3)
				_start_strike(_buffer)
			return v
		State.CHARGE:
			charge = clampf(_t / CHARGE_FULL, 0.0, 1.0)
			var to := to_target()
			if to.length() > 0.1:
				_dir = _dir.slerp(to.normalized(), minf(1.0, delta * 5.0)).normalized() if _dir.dot(to) > -0.9 * to.length() else to.normalized()
			elif wish.length() > 0.3:
				_dir = wish.normalized()
			if _buffer == &"dodge":
				_play_buffer()
			elif not heavy_held or _t > CHARGE_MAX:
				_release_charge()
			return wish * 0.7
		State.PLUNGE:
			return _dir * minf(3.0, player.velocity.slide(Vector3.UP).length() + 0.5)
		State.REEL:
			if _t > 0.5:
				player._knight.stop()
				_enter(State.FREE)
			return Vector3.ZERO
		State.FINISHER, State.VAULT, State.CLIMB:
			return Vector3.ZERO
	# cercle de garde : pas mesurés autour de la cible, sauf en course
	if squared_up() and to_target().length() < 6.0:
		speed = minf(speed, 3.6)
	return wish * speed


func _play_buffer() -> void:
	var what := _buffer
	_buffer = &""
	if what == &"dodge":
		dodger.begin()
	elif what == &"swap": # changement d'arme offensif : la nouvelle arme frappe en sortant
		player._knight.stop()
		_enter(State.FREE)
		if switch_stance() and two_hands and axe.on():
			_start_strike(&"light")
	else:
		_start_strike(what)


func _strike_step(wish: Vector3) -> Vector3:
	var to := to_target()
	if to.length() > 0.1:
		_dir = to.normalized()
	if axe.busy():
		if heavy_held and axe.id == "perce" and _t > 0.2 and _t < _hit_at - 0.05:
			_enter_charge()
			return Vector3.ZERO
		return axe.advance(_t, wish)
	if heavy_held and _heavy and move == "" and not _landed and _t > 0.2 and _t < _hit_at - 0.05:
		_enter_charge()
		return Vector3.ZERO
	if not _landed and _t >= _hit_at:
		_landed = true
		_land()
	if _landed and _buffer == &"swap" and _t > _hit_at + 0.06:
		_play_buffer()
		return Vector3.ZERO
	# enchaîner, parer ou esquiver dès que la lame est passée
	if _landed and _t > _hit_at + 0.12:
		if _buffer != &"":
			_combo_left = 1.0
			_play_buffer()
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
		var most: float = MOVES[move][5] if move != "" else ADVANCE
		if move == "cyclone" and _surrounded(): # il tourne sur place, au milieu d'eux
			return Vector3.ZERO
		var gap := to.length() - 0.99 - target.girth if to.length() > 0.1 else (2.2 if move == "elan" else 0.5)
		return _dir * clampf(gap, 0.0, most) / maxf(_hit_at - _t, 0.08) * 0.8 if gap > 0.05 and gap < most else Vector3.ZERO
	return Vector3.ZERO


func _land() -> void:
	var damage := player.power() * (1.6 if _heavy else (1.25 if _clip == style()["lights"][2] else 1.0)) * float(style()["damage"])
	var posture := (42.0 if _heavy else 14.0) * float(style()["posture"])
	var far: float = style()["reach"]
	var open: float = float(style()["arc"]) if _clip in [&"fauche", &"fauche2"] else 0.1
	if move != "":
		var m: Array = MOVES[move]
		var full := 1.0 + charge if move == "brise" else 1.0
		damage = player.power() * float(m[0]) * float(style()["damage"]) * full
		posture = float(m[1]) * float(style()["posture"]) * full
		far += m[2]
		open = m[3]
		if move == "aplomb":
			ImpactFx.ground(player.get_parent(), player.global_position + _dir * 1.1, 0.5, player._biome())
	charge = 0.0
	var any := false
	for g: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
		var to := g.global_position - player.global_position
		if not g.alive() or to.length() > far + g.girth - 0.36 or absf(to.y) > 1.8 or to.slide(Vector3.UP).normalized().dot(_dir) < open and open > -1.0:
			continue
		any = true
		var out := g.take_hit(damage, player.global_position, posture, _heavy)
		director.burst(g.head_position() - Vector3(0, 0.5, 0), Color(1, 0.9, 0.7) if out == &"guard" else g.aura(), 10 if out == &"guard" else 20)
		if out == &"break":
			director.slow(0.25, 0.22)
	if any:
		FortManager.noise(player.global_position, FortManager.hear["combat"])
		player.shake(0.24 if _heavy else 0.1)
		player.touch.buzz(45 if _heavy else 22, 1.0 if _heavy else 0.6)
		if Engine.time_scale == 1.0:
			director.slow(0.06, 0.09 if _heavy else 0.05) # arrêt sur l'impact


# ---- franchissements

## Roulé-boulé par-dessus un spectre proche : on retombe derrière lui, sa posture vacille.
func _vault_target() -> bool:
	var to := to_target()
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


## Petit obstacle, de 0,35 à 0,8 m : enjambé dans l'élan.
func hop(dir: Vector3) -> bool:
	if state != State.FREE:
		return false
	var at := player.global_position
	var space := player.get_world_3d().direct_space_state
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.3, 0), at + Vector3(0, 0.3, 0) + dir * 0.8, 1))
	if wall.is_empty() or wall["collider"] is Seal or wall["normal"].dot(dir) > -0.6:
		return false
	var over: Vector3 = wall["position"] + dir * 0.45
	var top := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(over.x, at.y + 1.3, over.z), Vector3(over.x, at.y + 0.3, over.z), 1))
	if top.is_empty() or top["normal"].y < 0.8 or top["position"].y - at.y > 0.8 or not _fits(top["position"]):
		return false
	_path = [at, Vector3(at.x, top["position"].y + 0.25, at.z), top["position"] + Vector3(0, 0.03, 0)]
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
	if state == State.CLIMB:
		climb.step(get_physics_process_delta_time())
		return true
	if state != State.VAULT:
		return false
	var k := clampf(_t / 0.5, 0.0, 1.0)
	var a := _path[0].lerp(_path[1], k)
	var b := _path[1].lerp(_path[2], k)
	player.global_position = a.lerp(b, k)
	if k >= 1.0:
		player._knight.stop()
		_safe = 0.15
		axe.vaulted = 0.5
		_enter(State.FREE)
	return true


## Direction que doit regarder le corps, nulle si le joueur décide.
func facing() -> Vector3:
	match state:
		State.STRIKE, State.CHARGE, State.PLUNGE: return _dir
		State.CLIMB: return climb.dir
		State.FINISHER, State.VAULT: return Vector3.ZERO
		State.DODGE: return dodger.dir if dodger.kind == DodgeComponent.Kind.ROLL else (to_target() if engaged() else Vector3.ZERO)
	if state == State.GUARD:
		return to_target() if to_target() != Vector3.ZERO else player.aim_direction()
	return to_target() if squared_up() else Vector3.ZERO
