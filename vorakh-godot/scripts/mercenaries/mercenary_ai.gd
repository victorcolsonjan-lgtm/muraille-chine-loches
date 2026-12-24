class_name MercenaryAI
extends Ghost
## Mercenaire traqueur. Partage le combat des spectres (cible, parade, posture, exécution) et y ajoute la traque
## par NavigationAgent3D et la manière propre à chaque archétype.

enum State { PATROL, INVESTIGATE, HUNT, COMBAT, STAGGERED, EXECUTED }

var data: MercenaryData
## Dernière position connue du joueur, Vector3.INF si aucune.
var last_known := Vector3.INF
var cloaked := false

var _agent := NavigationAgent3D.new()
var _track := State.PATROL
var _look := 0.0
var _blind := 0.0
var _repath := 0.0
var _wander := Vector3.INF
var _shot := &"" # "", "bolt" ou "bomb"
var _mark := Vector3.ZERO
var _spam := 0
var _spam_left := 0.0
var _feint := false
var _slip := 0.0
var _trap_wait := 3.0
var _aim_line: MeshInstance3D


func _init(sheet: MercenaryData = null) -> void:
	data = sheet


func _ready() -> void:
	kind = data.id
	ring = data.ring
	reach = data.reach
	arc = data.arc
	super()
	add_to_group(&"mercenaries")
	_agent.path_desired_distance = 0.6
	_agent.target_desired_distance = 1.0
	_agent.path_max_distance = 3.0
	add_child(_agent)
	if data.archetype == MercenaryData.Archetype.CROSSBOW:
		_aim_line = MeshInstance3D.new()
		var beam := BoxMesh.new()
		beam.size = Vector3(0.02, 0.02, 1)
		_aim_line.mesh = beam
		_aim_line.material_override = InteriorBuilder.glow_material(Color(1, 0.15, 0.1), 2.0)
		_aim_line.top_level = true
		_aim_line.visible = false
		add_child(_aim_line)


func _make_body() -> Being:
	return MercenaryBody.new()


func _make_hud() -> EnemyOverheadHud:
	return MercenaryOverheadHud.new()


func base() -> Array:
	return [data.health, data.speed, data.damage, data.sight]


func aura() -> Color:
	return Color(1.0, 0.55, 0.3)


## Le niveau vient de la fiche ; le reste suit la même table que tous les adversaires.
func _measure() -> void:
	level = data.level
	stats = DifficultyScaler.stats(maxi(Campaign.act(), data.tier), Campaign.level(), Campaign.convergence() / 10, level)
	max_hp = data.health * float(stats["hp_mult"])
	max_posture = float(stats["posture"]) * data.posture_scale
	hp = max_hp


func state() -> State:
	match mood:
		Mood.GONE: return State.EXECUTED
		Mood.STUNNED, Mood.BROKEN, Mood.HELD: return State.STAGGERED
		Mood.PATROL: return _track
	return State.COMBAT


# ---- traque

## Renseignement donné par la prime : il sait à peu près où chercher.
func inform(at: Vector3) -> void:
	last_known = at
	if mood == Mood.PATROL:
		_track = State.HUNT


func _patrol_step(speed: float, delta: float) -> Vector3:
	_repath -= delta
	var goal := Vector3.INF
	var pace := 0.45
	match _track:
		State.HUNT:
			goal = last_known
			pace = 0.85
			_cloak(data.archetype == MercenaryData.Archetype.SHADOW)
			if global_position.distance_to(goal) < 1.8 or _agent.is_navigation_finished() and _repath < 0.2:
				_track = State.INVESTIGATE
				_look = 4.5
		State.INVESTIGATE:
			_look -= delta
			global_rotation.y += delta * 0.9 * sin(_look * 1.6)
			if _look <= 0.0:
				last_known = Vector3.INF
				_track = State.PATROL
			return Vector3.ZERO
		_:
			if _wander == Vector3.INF or global_position.distance_to(_wander) < 1.6 or _repath < -12.0:
				_wander = NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, global_position + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)))
				_repath = 0.0
			goal = _wander
	return _toward(goal, speed * pace)


func _toward(goal: Vector3, speed: float) -> Vector3:
	if goal == Vector3.INF:
		return Vector3.ZERO
	if _repath <= 0.0 and _agent.target_position.distance_to(goal) > 0.5:
		_agent.target_position = goal
		_repath = 0.5
	var next := _agent.get_next_path_position()
	return (next - global_position).slide(Vector3.UP).normalized() * speed


func _notices(to: Vector3, flat: Vector3) -> bool:
	if cloaked: # l'Écorcheur attend d'être tout près, de préférence dans le dos
		if flat.length() > 3.0 or absf(to.y) > 1.5 or not _sees(_player):
			return false
		_cloak(false)
		_cooldown = 0.0
		return true
	if absf(to.y) > 2.4 or flat.length() > float(base()[3]) * (float(FortManager.see["accroupi"]) + 0.2 if _player.crouched else 1.0):
		return false
	var seen := flat.normalized().dot(global_basis.z) > 0.05
	var heard := flat.length() < 1.5 or flat.length() < 7.0 and _player.is_loud()
	return (seen or heard) and _sees(_player)


## Un traqueur n'hésite pas : il voit ou il ne voit pas.
func _perceive(watched: bool, to: Vector3, flat: Vector3, _delta: float) -> bool:
	return watched and _notices(to, flat)


func _calm_step(speed: float, delta: float) -> Vector3:
	return _patrol_step(speed, delta)


func hear(at: Vector3) -> void:
	inform(at)


func _enter(m: Mood) -> void:
	var before := mood
	super(m)
	if m == Mood.ALERT:
		last_known = _player.global_position
		_blind = 0.0
		MercenaryManager.mercenary_engaged.emit(self)
	if m != Mood.WINDUP:
		_shot = &""
	if m != Mood.PATROL and m != Mood.ALERT and before == Mood.PATROL:
		_cloak(false)


func _cloak(on: bool) -> void:
	if cloaked != on:
		cloaked = on
		_being.set_vanish(0.82 if on else 0.0)


func _gives_up(watched: bool, to: Vector3, flat: Vector3) -> bool:
	if not watched:
		return true
	if _sees(_player):
		_blind = 0.0
		last_known = _player.global_position
	else:
		_blind += get_physics_process_delta_time()
	return _blind > 5.0 or flat.length() > 26.0 or absf(to.y) > 6.0 and _blind > 1.0


## Il perd la vue mais pas la mémoire : il va fouiller la dernière position connue.
func _lose() -> void:
	_track = State.HUNT if last_known != Vector3.INF else State.PATROL
	_enter(Mood.PATROL)


func reset() -> void:
	super()
	_track = State.PATROL
	cloaked = false


# ---- combat

func _circle(flat: Vector3, speed: float) -> Vector3:
	var delta := get_physics_process_delta_time()
	_spam_left -= delta
	_slip -= delta
	_trap_wait -= delta
	_repath -= delta
	if _slip > 0.0: # pas d'esquive
		return global_basis.x * _side * 7.5
	if _blind > 0.3 or flat.length() > ring + 6.0:
		return _toward(last_known, speed)
	if data.archetype == MercenaryData.Archetype.CROSSBOW and flat.length() < 5.5:
		if _trap_wait <= 0.0:
			_trap_wait = 7.0
			MercenaryTrap.lay(self, global_position)
		return -flat.normalized() * speed
	return super(flat, speed)


func _think_guard(_flat: Vector3, delta: float) -> void:
	_guard_for -= delta
	if _guard_for > 0.0:
		return
	var want := randf() < data.guard_rate
	_guard_for = randf_range(1.4, 2.6) if want else randf_range(0.5, 1.4)
	if want != guarding:
		guarding = want
		_being.gesture(&"guard" if want else &"hover_drift")


func _choose_attack(flat: Vector3) -> void:
	var ranged := data.archetype in [MercenaryData.Archetype.CROSSBOW, MercenaryData.Archetype.ALCHEMIST]
	if ranged and flat.length() > 2.6:
		if not _sees(_player):
			return
		_throw(&"bolt" if data.archetype == MercenaryData.Archetype.CROSSBOW else &"bomb")
		return
	_chain_left = data.combo if data.archetype == MercenaryData.Archetype.BERSERKER else randi_range(0, data.combo)
	_feint = randf() < data.feint_rate
	_begin_attack(randf() < data.heavy_rate, 0.0)


func _may_attack() -> bool:
	return super() or ring > 5.0


func _begin_attack(is_heavy: bool, head_start: float) -> void:
	var b := _being as MercenaryBody
	b.strike_clip = &"lourd" if is_heavy else data.clips[randi() % data.clips.size()]
	b.strike_time = HEAVY_WINDUP if is_heavy else data.windup
	super(is_heavy, head_start)
	_windup = b.strike_time
	_shot = &""


func _throw(what: StringName) -> void:
	heavy = false
	_chain_left = 0
	_enter(Mood.WINDUP)
	_shot = what
	if what == &"bolt":
		_windup = data.windup
		_being.gesture(&"aim", true)
	else:
		_windup = data.windup
		(_being as MercenaryBody).strike_clip = &"lance"
		(_being as MercenaryBody).strike_time = data.windup
		_being.gesture(&"attack", true)
		_mark = _player.global_position + _player.velocity.slide(Vector3.UP) * 0.5
	Sfx.play(self, &"arme")


func _windup_step(to: Vector3, flat: Vector3, delta: float) -> void:
	if _shot == &"":
		if _feint and _clock > _windup * 0.62: # la lame s'arrête, puis repart plus vite
			_feint = false
			_begin_attack(false, 0.0)
			_clock = _windup * 0.25
			return
		super(to, flat, delta)
		return
	_face(flat, delta * 9.0)
	velocity = velocity.move_toward(Vector3.ZERO, delta * 30.0)
	if _aim_line and _shot == &"bolt":
		var from := (_being as MercenaryBody).hand()
		var at := _player.global_position + Vector3(0, 1.1, 0)
		_aim_line.visible = _clock < _windup
		_aim_line.look_at_from_position((from + at) * 0.5, at)
		_aim_line.scale = Vector3(1, 1, from.distance_to(at))
	if _clock < _windup:
		return
	if _aim_line:
		_aim_line.visible = false
	var hand := (_being as MercenaryBody).hand("hand_r" if _shot == &"bolt" else "hand_l")
	var hurt := data.damage * float(stats["dmg_mult"])
	if _shot == &"bolt":
		MercenaryProjectile.bolt(self, hand, _player.global_position + Vector3(0, 1.1, 0), hurt)
	else:
		MercenaryProjectile.bomb(self, hand, _mark, hurt)
	Sfx.play(self, &"lame")
	_enter(Mood.RECOVER)


## Un tir ne se pare pas à distance : la fenêtre ne vaut que pour les lames.
func time_to_hit() -> float:
	return INF if _shot != &"" else super()


func _recovery() -> float:
	return data.recovery + (0.3 if heavy else 0.0)


func take_hit(damage: float, from: Vector3, posture_damage := 14.0, is_heavy := false) -> StringName:
	var behind := (from - global_position).slide(Vector3.UP).normalized().dot(global_basis.z) < -0.2
	if _aim_line:
		_aim_line.visible = false
	if behind:
		guarding = false
	if mood == Mood.CIRCLE and not is_heavy and not behind:
		if randf() < data.dodge_rate:
			_slip = 0.22
			Sfx.play(self, &"esquive")
			return &"guard"
		if data.archetype == MercenaryData.Archetype.DUELIST:
			_spam = _spam + 1 if _spam_left > 0.0 else 1
			_spam_left = 2.2
			if _spam >= 3: # contre punitif
				_spam = 0
				Sfx.play(self, &"parade")
				_begin_attack(false, 0.0)
				_clock = _windup * 0.35
				return &"guard"
	if mood == Mood.RECOVER and data.archetype == MercenaryData.Archetype.BERSERKER:
		damage *= 1.35
		posture_damage *= 1.5
	return super(damage, from, posture_damage * (data.weak_to_heavy if is_heavy else 1.0), is_heavy)


func parried() -> void:
	posture += 55.0 * (data.weak_to_parry - 1.0)
	super()


func die(executed: bool) -> void:
	hp = 0.0
	_cloak(false)
	if _aim_line:
		_aim_line.visible = false
	Sfx.play(self, &"brise")
	_shape.set_deferred(&"disabled", true)
	_enter(Mood.GONE)
	MercenaryManager.defeated(self, executed)


func _physics_process(delta: float) -> void:
	if mood != Mood.GONE:
		super(delta)
		if mood in [Mood.WINDUP, Mood.RECOVER] and _shot != &"":
			velocity = Vector3.ZERO
		return
	_clock += delta
	_being.set_hurt(clampf(1.0 - _clock * 3.0, 0.0, 1.0))
	if _clock > 9.0:
		_being.set_vanish(clampf((_clock - 9.0) / 1.5, 0.0, 1.0))
	if _clock > 10.6:
		queue_free()
