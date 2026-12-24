class_name Ghost
extends CharacterBody3D
## Spectre hostile : ronde, alerte, cercle autour de Vaelen, attaque annoncée, garde, posture brisée, exécution.
## Il ne garde aucune clé : le fuir est toujours permis. Il revient quand Vaelen tombe ou quitte longtemps la région.

enum Mood { PATROL, ALERT, CIRCLE, WINDUP, RECOVER, STUNNED, BROKEN, HELD, GONE }

## vie, vitesse, dégâts, portée de vue
const KINDS := {
	"neige": [60.0, 3.0, 14.0, 11.0], "mineur": [80.0, 2.6, 18.0, 9.5], "banshee": [50.0, 3.9, 12.0, 12.0],
	"revenant": [110.0, 2.5, 22.0, 10.0], "braises": [70.0, 3.3, 18.0, 11.0], "ciel": [70.0, 3.7, 16.0, 12.0],
}
const LEASH := 19.0
const REST := 60.0
const LIGHT_WINDUP := 0.6
const HEAVY_WINDUP := 0.95
const WEAK := 0.22

var kind := "neige"
var route: Array[Vector3] = []
## Niveau de la région et bonus d'élite ; le niveau réel suit aussi le joueur.
var region_level := 1
var bonus := 0
var region := &""

var level := 1
var stats: Dictionary = {}
var max_hp := 60.0
var hp := 60.0
var posture := 0.0
var max_posture := 60.0
var mood: Mood = Mood.PATROL
## Attaque en préparation : lourde = rouge, seule l'esquive protège.
var heavy := false
var guarding := false
## Distance tenue en cercle, portée et ouverture des coups.
var ring := 3.4
var reach := 2.0
var arc := 0.35

var _being: Being
var _clock := 0.0
var _hurt := 0.0
var _shape := CollisionShape3D.new()
var _push := Vector3.ZERO
var _leg := 0
var _windup := LIGHT_WINDUP
var _chain_left := 0
var _cooldown := 0.0
var _guard_for := 0.0
var _side := 1.0
var _head: Node3D
var _hud_rise := 0.5
var _player: Player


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
	_being = _make_body()
	_being.kind = kind
	add_child(_being)
	_head = _being.head_anchor()
	_hud_rise = (_being.sockets["hud"] as Node3D).global_position.y - _head.global_position.y
	var hud := _make_hud()
	hud.setup(self)
	hud.top_level = true
	add_child(hud)
	Campaign.level_up.connect(func(_n: int) -> void:
		if mood == Mood.PATROL:
			_measure())
	reset()


func _make_body() -> Being:
	return Being.new()


func _make_hud() -> EnemyOverheadHud:
	return EnemyOverheadHud.new()


## Vie, vitesse, dégâts et portée de vue avant l'effet de l'histoire.
func base() -> Array:
	return KINDS[kind]


## Force du spectre selon l'histoire. Jamais recalculée en plein combat.
func _measure() -> void:
	level = DifficultyScaler.enemy_level(region_level, Campaign.level(), bonus)
	stats = DifficultyScaler.stats(Campaign.act(), Campaign.level(), Campaign.convergence() / 10, level)
	max_hp = base()[0] * float(stats["hp_mult"])
	max_posture = stats["posture"] * (1.35 if kind == "revenant" else 1.0)
	hp = max_hp


## Rend le spectre à sa ronde, entier.
func reset() -> void:
	_measure()
	posture = 0.0
	guarding = false
	_push = Vector3.ZERO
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
	if m != Mood.CIRCLE:
		guarding = false
	match m:
		Mood.ALERT: _being.gesture(&"talk_warn")
		Mood.CIRCLE: _being.gesture(&"hover_drift")
		Mood.STUNNED: _being.gesture(&"glitch_twitch", true)
		Mood.BROKEN: _being.gesture(&"broken")
		Mood.HELD: _being.gesture(&"broken")
		Mood.GONE: _being.gesture(&"executed")
		Mood.PATROL: _being.gesture(&"hover_drift")


func alive() -> bool:
	return mood != Mood.GONE


func hunting() -> bool:
	return not mood in [Mood.PATROL, Mood.GONE, Mood.HELD]


## Prêt pour l'exécution : garde brisée, presque dissous, ou pris par surprise.
func executable() -> bool:
	match mood:
		Mood.GONE, Mood.HELD: return false
		Mood.BROKEN: return true
		Mood.PATROL: return level - Campaign.level() < 3
	return hp < max_hp * WEAK


func head_position() -> Vector3:
	return _head.global_position


## Au-dessus de la coiffe, en suivant les mouvements de la tête : repère de la barre de vie.
func hud_position() -> Vector3:
	var head := head_position()
	return Vector3(head.x, maxf(head.y + 0.42, head.y + _hud_rise), head.z)


func aura() -> Color:
	return Being.GHOSTS[kind]


## Coup reçu. Renvoie "hit", "guard", "break" ou "kill".
func take_hit(damage: float, from: Vector3, posture_damage := 14.0, is_heavy := false) -> StringName:
	if mood in [Mood.GONE, Mood.HELD]:
		return &"hit"
	var surprised := mood == Mood.PATROL
	_push = (global_position - from).slide(Vector3.UP).normalized() * (8.0 if is_heavy else 4.5)
	damage *= stats["damage_taken"]
	if guarding and not is_heavy:
		hp = maxf(1.0, hp - damage * 0.2)
		posture += posture_damage * 0.6
		Sfx.play(self, &"garde")
		if posture < max_posture:
			if stats["ai_tier"] >= 4: # riposte
				_begin_attack(false, 0.5)
			return &"guard"
	else:
		hp -= damage * (1.5 if mood == Mood.BROKEN or surprised else 1.0)
		posture += posture_damage * (1.6 if guarding else 1.0)
		_hurt = 1.0
		Sfx.play(self, &"touche")
	if hp <= 0.0:
		die(false)
		return &"kill"
	if mood == Mood.BROKEN:
		return &"hit"
	if posture >= max_posture:
		break_posture()
		return &"break"
	# une attaque bien engagée ne s'interrompt que par un coup lourd
	if mood != Mood.WINDUP or is_heavy or (not heavy and _clock < _windup * 0.45):
		_enter(Mood.STUNNED)
	return &"hit"


## Parade réussie par Vaelen.
func parried() -> void:
	posture += 55.0
	_chain_left = 0
	if posture >= max_posture:
		break_posture()
	else:
		_enter(Mood.STUNNED)


func break_posture() -> void:
	posture = max_posture
	Sfx.play(self, &"brise")
	_enter(Mood.BROKEN)


func hold(facing: Vector3) -> void:
	velocity = Vector3.ZERO
	_enter(Mood.HELD)
	_face((facing - global_position).slide(Vector3.UP), 1.0)


func release() -> void:
	_enter(Mood.CIRCLE)


## Abandonne la poursuite et reprend sa ronde, soigné.
func forget() -> void:
	if hunting():
		hp = max_hp
		posture = 0.0
		_enter(Mood.PATROL)


func die(executed: bool) -> void:
	hp = 0.0
	Sfx.play(self, &"dissout")
	_shape.set_deferred(&"disabled", true)
	_enter(Mood.GONE)
	Campaign.register_kill(self, executed)
	ACQuestDirector.register_kill(self, executed)


func _physics_process(delta: float) -> void:
	_clock += delta
	_cooldown -= delta
	_hurt = move_toward(_hurt, 0.0, delta * 4.0)
	_being.set_hurt(_hurt)
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Player
	if mood == Mood.GONE:
		_being.set_vanish(clampf(_clock / 1.2, 0.0, 1.0))
		visible = _clock < 1.3
		if _clock > REST and (_player == null or _player.global_position.distance_to(to_global_route(0)) > 30.0):
			reset()
		return
	var to := (_player.global_position - global_position) if _player else Vector3(999, 0, 0)
	var flat := to.slide(Vector3.UP)
	var speed: float = base()[1]
	var wish := Vector3.ZERO
	var watched := _player != null and _player.is_target()
	if mood in [Mood.CIRCLE, Mood.PATROL]:
		posture = maxf(0.0, posture - delta * (7.0 if mood == Mood.CIRCLE else 30.0))
	match mood:
		Mood.PATROL:
			wish = _patrol_step(speed, delta)
			if watched and _notices(to, flat):
				Sfx.play(self, &"plainte")
				_enter(Mood.ALERT)
				_call_neighbours()
				MercenaryManager.crime(&"spotted")
		Mood.ALERT:
			_face(flat, delta * 8.0)
			if _clock > 0.7:
				_cooldown = randf_range(0.2, 0.9)
				_side = 1.0 if randf() < 0.5 else -1.0
				_enter(Mood.CIRCLE)
		Mood.CIRCLE:
			if _gives_up(watched, to, flat):
				_lose()
			else:
				wish = _circle(flat, speed)
				_face(flat, delta * 7.0)
				_think_guard(flat, delta)
				if _cooldown <= 0.0 and flat.length() < ring + 1.2 and absf(to.y) < 1.8 and _may_attack():
					_choose_attack(flat)
		Mood.WINDUP:
			_windup_step(to, flat, delta)
			if mood == Mood.WINDUP and flat.length() > reach * 0.8 and _clock < _windup - 0.12:
				wish = flat.normalized() * speed * 1.5
		Mood.RECOVER:
			if _clock > _recovery():
				_cooldown = lerpf(2.4, 0.7, stats["aggressiveness"]) * randf_range(0.8, 1.25)
				_enter(Mood.CIRCLE)
		Mood.STUNNED:
			if _clock > 0.55:
				_cooldown = maxf(_cooldown, 0.35)
				_enter(Mood.CIRCLE)
		Mood.BROKEN:
			if _clock > 3.2:
				posture = max_posture * 0.35
				_enter(Mood.CIRCLE)
	if mood == Mood.PATROL and wish.length() > 0.1:
		_face(wish, delta * 6.0)
	if mood == Mood.HELD:
		return
	_push = _push.lerp(Vector3.ZERO, 1.0 - exp(-delta * 9.0))
	velocity.x = move_toward(velocity.x, wish.x, delta * 16.0) + _push.x * delta * 20.0
	velocity.z = move_toward(velocity.z, wish.z, delta * 16.0) + _push.z * delta * 20.0
	velocity.y = -0.5 if is_on_floor() else velocity.y - 12.0 * delta
	move_and_slide()
	_being.walk(global_basis.inverse() * velocity)
	if position.y < route[0].y - 12.0:
		reset()


## Un pas de ronde.
func _patrol_step(speed: float, _delta: float) -> Vector3:
	var goal := (to_global_route(_leg) - global_position).slide(Vector3.UP)
	if goal.length() < 0.7 or _clock > 14.0:
		_leg = (_leg + 1) % route.size()
		_clock = 0.0
		return Vector3.ZERO
	return goal.normalized() * speed * 0.42


func _gives_up(watched: bool, to: Vector3, flat: Vector3) -> bool:
	return not watched or global_position.distance_to(to_global_route(0)) > LEASH or absf(to.y) > 3.5 or flat.length() > 18.0


## Perd la trace : le spectre reprend sa ronde, soigné.
func _lose() -> void:
	hp = max_hp
	_enter(Mood.PATROL)


func _choose_attack(_flat: Vector3) -> void:
	var tier: int = stats["ai_tier"]
	_chain_left = 0 if tier < 2 else randi_range(0, 2 if tier >= 5 else 1)
	_begin_attack(tier >= 3 and randf() < 0.32, 0.0)


func _recovery() -> float:
	return 0.95 if heavy else 0.7


## Vu de face, entendu en courant, ou touché du coude.
func _notices(to: Vector3, flat: Vector3) -> bool:
	if absf(to.y) > 2.4 or flat.length() > float(base()[3]):
		return false
	var seen := flat.normalized().dot(global_basis.z) > 0.05
	var heard := flat.length() < 1.5 or flat.length() < 7.0 and _player.is_loud()
	return (seen or heard) and _sees(_player)


func _call_neighbours() -> void:
	for g: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
		if g.mood == Mood.PATROL and g.region == region and g.global_position.distance_to(global_position) < 9.0 and g.is_physics_processing():
			g._enter(Mood.ALERT)


## Tient l'anneau autour de Vaelen, en tournant, sans se coller aux autres.
func _circle(flat: Vector3, speed: float) -> Vector3:
	var d := flat.length()
	var dir := flat / maxf(d, 0.01)
	var wish := dir * clampf((d - ring) * 1.4, -1.0, 1.0) * speed
	if d < ring + 2.0:
		wish += dir.cross(Vector3.UP) * _side * speed * 0.35
	for g: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
		var gap := global_position - g.global_position
		if g != self and g.alive() and gap.length() < 1.8:
			wish += gap.slide(Vector3.UP).normalized() * speed * 0.6
	if get_slide_collision_count() > 1 and _clock > 0.5:
		_side = -_side
		_clock = 0.0
	return wish.limit_length(speed)


func _may_attack() -> bool:
	var busy := 0
	for g: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
		if g.mood == Mood.WINDUP:
			busy += 1
	return busy < int(stats["attackers"])


func _think_guard(flat: Vector3, delta: float) -> void:
	_guard_for -= delta
	if guarding:
		if _guard_for <= 0.0:
			guarding = false
			_guard_for = randf_range(1.6, 3.4)
			_being.gesture(&"hover_drift")
	elif stats["ai_tier"] >= 3 and _guard_for <= 0.0 and flat.length() < ring + 0.6:
		guarding = true
		_guard_for = randf_range(1.0, 1.9)
		_being.gesture(&"guard")


func _begin_attack(is_heavy: bool, head_start: float) -> void:
	heavy = is_heavy
	_windup = HEAVY_WINDUP if heavy else LIGHT_WINDUP
	_enter(Mood.WINDUP)
	_clock = head_start * 0.2
	_being.gesture(&"attack_heavy" if heavy else &"attack", true)
	Sfx.play(self, &"alerte" if heavy else &"arme")


## Temps restant avant l'impact, INF si aucune attaque ne se prépare.
func time_to_hit() -> float:
	return _windup - _clock if mood == Mood.WINDUP else INF


func _windup_step(to: Vector3, flat: Vector3, delta: float) -> void:
	_face(flat, delta * (7.0 if _clock < _windup - 0.15 else 1.0))
	if _clock < _windup:
		return
	if flat.length() < reach + 0.55 and absf(to.y) < 1.8 and flat.normalized().dot(global_basis.z) > arc:
		var out := _player.take_hit(float(base()[2]) * float(stats["dmg_mult"]) * (1.6 if heavy else 1.0), global_position, self)
		if out == &"parry":
			parried()
			return
	if _chain_left > 0 and flat.length() < reach + 1.4:
		_chain_left -= 1
		_begin_attack(false, 0.0)
	else:
		_enter(Mood.RECOVER)


func to_global_route(i: int) -> Vector3:
	return (get_parent() as Node3D).to_global(route[i])


func _face(dir: Vector3, amount: float) -> void:
	if dir.length() > 0.05:
		global_rotation.y = lerp_angle(global_rotation.y, atan2(dir.x, dir.z), minf(amount, 1.0))


func _sees(player: Node3D) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.4, 0), player.global_position + Vector3(0, 1.4, 0), 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
