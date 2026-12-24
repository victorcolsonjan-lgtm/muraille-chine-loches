class_name FortGuard
extends Ghost
## Garde, lieutenant, capitaine ou renfort d'un fort. Même combat que tous les adversaires ; il suit les chemins,
## court à l'alarme, fouille, et son capitaine ne se laisse surprendre que si l'on connaît sa faiblesse.

const HUMANS := ["ecorcheur", "avantgarde", "arbaletrier", "massacreur", "duelliste", "alchimiste"]
const LIVERY := Color(0.62, 0.60, 0.64)

var fort: Fort
var role: StringName = &"garde"
var index := 0
var body := "avantgarde"
var body_scale := 1.0
var title_text := ""
## Il court donner l'alarme.
var errand := false:
	set(v):
		errand = v
		_hold = 0.0

var _hold := 0.0
var _blind := 0.0


func _ready() -> void:
	kind = body if KINDS.has(body) else "neige"
	region = &"" # la garnison ne compte pas dans l'apaisement des régions
	ring = 2.9
	super()
	add_to_group(&"gardes")
	_being.scale = Vector3.ONE * body_scale
	stature = body_scale


func _make_body() -> Being:
	var b: Being
	if body in HUMANS:
		b = MercenaryBody.new()
		(b as MercenaryBody).livery = LIVERY if role != &"capitaine" else Color.WHITE
	elif Being.GHOSTS.has(body):
		b = Being.new()
	else:
		b = CreatureBody.new()
	return b


func body_kind() -> String:
	return body


func _sheet() -> Array:
	return FortManager.sheet["roles"][String(role)]


func base() -> Array:
	return _sheet().slice(0, 4)


func _measure() -> void:
	super()
	max_posture = float(stats["posture"]) * float(_sheet()[4])


func aura() -> Color:
	return Being.GHOSTS.get(body, Color(1.0, 0.72, 0.42))


func title() -> String:
	return title_text


func executable() -> bool:
	if mood == Mood.PATROL and role == &"capitaine":
		return fort.weakness_known()
	return super()


func respawns() -> bool:
	return false


func reset() -> void:
	if role == &"renfort" and _being and mood != Mood.PATROL and is_inside_tree() and _clock > 0.5:
		pass
	if mood == Mood.GONE and _being and hp <= 0.0 and (role == &"capitaine" and fort.save["capitaine"] or role == &"lieutenant" and index in fort.save["lieutenants"]):
		return # les chefs tombés le restent
	errand = false
	_blind = 0.0
	super()


## Il part à sa recherche, sûr de lui.
func chase(toward: Vector3) -> void:
	suspicion = 99.0
	_stimulus = toward
	_hunt = float(FortManager.doubt["chasse_s"]) * 1.5


## Le fort est tombé : il pose les armes et s'en va.
func surrender() -> void:
	hp = 0.0
	_shape.set_deferred(&"disabled", true)
	errand = false
	_enter(Mood.GONE)


func die(executed: bool) -> void:
	errand = false
	super(executed)
	if role == &"capitaine":
		Campaign.grant("fort_%s_capitaine" % fort.id, int(FortManager.sheet["recompenses"]["capitaine_xp"]))
		QuestManager.message.emit("%s est tombé." % title_text)
		fort.mark("capitaine")
	elif role == &"lieutenant":
		fort.mark("lieutenants", index)


func _spot() -> void:
	super()
	fort.spotted(self)


func _call_neighbours() -> void:
	for g in fort.guards:
		if g != self and g.mood == Mood.PATROL and g.global_position.distance_to(global_position) < 11.0:
			g.chase(_player.global_position)


func _gives_up(watched: bool, to: Vector3, flat: Vector3) -> bool:
	if errand:
		return false
	if not watched:
		return true
	_blind = 0.0 if _sees(_player) else _blind + get_physics_process_delta_time()
	if _blind == 0.0:
		_stimulus = _player.global_position
	return _blind > 4.0 or flat.length() > 24.0 or absf(to.y) > 7.0 or not fort.contains(global_position, 10.0)


func _lose() -> void:
	_blind = 0.0
	super()


func _circle(flat: Vector3, speed: float) -> Vector3:
	if errand:
		var goal := fort.alarm.global_position
		if not fort.alarm_works() or fort.state == Fort.State.CONFINEMENT:
			errand = false
		elif global_position.distance_to(goal) < 2.3:
			_hold += get_physics_process_delta_time()
			if _hold > float(FortManager.rules("alarme")["allumage_s"]):
				errand = false
				fort.raise_alarm()
			return Vector3.ZERO
		return _walk_to(goal, speed * 1.35)
	if _blind > 0.2 or flat.length() > ring + 3.5 or absf(_player.global_position.y - global_position.y) > 1.6:
		return _walk_to(_stimulus if _stimulus != Vector3.INF else _player.global_position, speed * 1.25)
	return super(flat, speed)


func _gaze(flat: Vector3) -> Vector3:
	return velocity.slide(Vector3.UP) if errand and velocity.length() > 0.5 else super(flat)


func _may_attack() -> bool:
	return not errand and super()


func _begin_attack(is_heavy: bool, head_start: float) -> void:
	if _being is MercenaryBody:
		var b := _being as MercenaryBody
		b.strike_clip = &"lourd" if is_heavy else ([&"leger1", &"leger2", &"leger3"] as Array[StringName])[randi() % 3]
		b.strike_time = HEAVY_WINDUP if is_heavy else LIGHT_WINDUP
	super(is_heavy, head_start)


## Créature sculptée sans être un spectre : elle s'efface et rougit comme les autres.
class CreatureBody extends Being:
	var _meshes: Array = []
	var _flash := StandardMaterial3D.new()

	func _ready() -> void:
		super()
		_meshes = find_children("*", "MeshInstance3D", true, false)
		_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash.blend_mode = BaseMaterial3D.BLEND_MODE_ADD

	func set_vanish(v: float) -> void:
		for m: MeshInstance3D in _meshes:
			m.transparency = v

	func set_hurt(v: float) -> void:
		if _twitch_left > 0.0:
			return
		_flash.albedo_color = Color(1, 0.35, 0.2, v * 0.5)
		for m: MeshInstance3D in _meshes:
			m.material_overlay = _flash if v > 0.01 else null
