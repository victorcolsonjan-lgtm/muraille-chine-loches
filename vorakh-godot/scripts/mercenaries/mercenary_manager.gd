extends Node
## Autoload MercenaryManager : prime, déploiement des traqueurs, vaincus, sauvegarde.
## Aucun mercenaire ne garde de clé ni d'objet de quête : on peut toujours fuir, tomber ou attendre que la prime retombe.

signal bounty_level_changed(level: int, bounty: float)
signal mercenary_spawned(mercenary: MercenaryAI)
signal mercenary_engaged(mercenary: MercenaryAI)
signal mercenary_defeated(mercenary: MercenaryAI, xp_gained: int, trophy: String)

## Ce que coûte chaque méfait.
const CRIMES := { &"kill": 9.0, &"silent_kill": 3.0, &"relic": 26.0, &"spotted": 5.0, &"alarm": 12.0, &"liberation": -40.0 }
const STEP := 20.0
const FORGET_AFTER := 40.0
const REST_BETWEEN := 14.0

var save_path := "user://mercenaires.json"
var bounty := 0.0
## id -> { "count": fois vaincu, "tier": plus haut rang vaincu }
var defeated_list: Dictionary = {}
var roster: Array[MercenaryData] = []
## Coupé par les tests qui n'en veulent pas.
var enabled := true

var _quiet := 0.0
var _wait := 6.0
var _spot_wait := 0.0
var _inform := 0.0


func _ready() -> void:
	roster = MercenaryData.roster()
	load_game()
	ACQuestDirector.relic_stolen.connect(func() -> void: crime(&"relic"))


# ---- prime

func bounty_level() -> int:
	return clampi(int(bounty / STEP), 0, 5)


func crime(what: StringName) -> void:
	if what == &"spotted":
		if _spot_wait > 0.0:
			return
		_spot_wait = 10.0
	_quiet = 0.0
	_set_bounty(bounty + float(CRIMES[what]))


func _set_bounty(value: float) -> void:
	var before := bounty_level()
	bounty = clampf(value, 0.0, 100.0)
	if bounty_level() != before:
		bounty_level_changed.emit(bounty_level(), bounty)
		save_game()


func trackers() -> Array[MercenaryAI]:
	var out: Array[MercenaryAI] = []
	for m: MercenaryAI in get_tree().get_nodes_in_group(&"mercenaries"):
		if m.alive() and not m.is_queued_for_deletion():
			out.append(m)
	return out


func _process(delta: float) -> void:
	_quiet += delta
	_spot_wait -= delta
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	if not player.fell.is_connected(_on_fell):
		player.fell.connect(_on_fell)
	var on_trail := trackers()
	if _quiet > FORGET_AFTER and not on_trail.any(func(m: MercenaryAI) -> bool: return m.hunting()):
		_set_bounty(bounty - delta * 0.7)
	_inform -= delta
	if _inform <= 0.0:
		_inform = 7.0
		for m in on_trail: # la rumeur les renvoie vers lui, à quelques mètres près
			if m.mood == Ghost.Mood.HELD:
				continue
			if m.global_position.distance_to(player.global_position) > 70.0 or bounty_level() == 0 and not m.hunting():
				m.queue_free()
			elif not m.hunting():
				var guess := player.global_position + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
				m.inform(NavigationServer3D.map_get_closest_point(player.get_world_3d().navigation_map, guess))
	if not enabled or bounty_level() == 0 or player.locked or player.hud.is_choosing() or player.horse or player.hp <= 0.0:
		return
	_wait -= delta
	if _wait <= 0.0 and on_trail.size() < wanted():
		_wait = REST_BETWEEN if deploy(player) else 3.0


## Un traqueur dès la première tranche de prime, deux à partir de la troisième.
func wanted() -> int:
	return 0 if bounty_level() == 0 else (1 if bounty_level() < 3 else 2)


func rank() -> int:
	return clampi(Campaign.act() + (1 if bounty_level() >= 4 else 0), 1, 5)


func deploy(player: Player, id := &"", at := Vector3.INF) -> MercenaryAI:
	var world := get_tree().get_first_node_in_group(&"world") as Node3D
	if world == null:
		return null
	if at == Vector3.INF:
		at = _find_spot(player)
		if at == Vector3.INF:
			return null
	var sheet := _pick(id)
	var tier := clampi(maxi(rank(), int(defeated_list.get(String(sheet.id), {}).get("tier", 0)) + (1 if bounty_level() >= 3 else 0)), 1, 5)
	var level := maxi(1, Campaign.level() + [-1, 0, 0, 1, 2, 3][bounty_level()])
	var merc := MercenaryAI.new(sheet.at(tier, level))
	merc.route = [world.to_local(at) + Vector3(0, 0.1, 0)]
	world.add_child(merc)
	merc.inform(player.global_position)
	mercenary_spawned.emit(merc)
	return merc


func _pick(id: StringName) -> MercenaryData:
	var here := trackers().map(func(m: MercenaryAI) -> StringName: return m.data.id)
	var pool := roster.filter(func(d: MercenaryData) -> bool: return d.id == id if id != &"" else not d.id in here)
	if id == &"": # d'abord ceux qu'il n'a jamais vaincus
		var fresh := pool.filter(func(d: MercenaryData) -> bool: return not has_trophy(d.id))
		if not fresh.is_empty():
			pool = fresh
	return pool[randi() % pool.size()]


## Un point du sol praticable, hors de vue, d'où l'on peut rejoindre le joueur à pied.
func _find_spot(player: Player) -> Vector3:
	var map := player.get_world_3d().navigation_map
	var space := player.get_world_3d().direct_space_state
	var here := player.global_position
	var spare := Vector3.INF
	for i in 26:
		var a := randf() * TAU
		var spot := NavigationServer3D.map_get_closest_point(map, here + Vector3(cos(a), 0, sin(a)) * randf_range(9, 24) + Vector3(0, randf_range(-5, 5), 0))
		if spot.distance_to(here) < 8.0 or absf(spot.y - here.y) > 9.0:
			continue
		var path := NavigationServer3D.map_get_path(map, spot, here, true)
		if path.is_empty() or path[-1].distance_to(here) > 2.5:
			continue
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(spot + Vector3(0, 1.5, 0), here + Vector3(0, 1.5, 0), 1)).is_empty():
			return spot
		spare = spot
	return spare


# ---- issues

func defeated(merc: MercenaryAI, executed: bool) -> void:
	var id := String(merc.data.id)
	var first := not defeated_list.has(id)
	var entry: Dictionary = defeated_list.get_or_add(id, { "count": 0, "tier": 0 })
	entry["count"] = int(entry["count"]) + 1
	entry["tier"] = maxi(int(entry["tier"]), merc.data.tier)
	# l'XP d'un mercenaire ne se gagne qu'une fois par rang : pas de récolte sans fin
	var xp := Campaign.grant("merc_%s_%d" % [id, merc.data.tier], merc.data.xp + (5 if executed else 0))
	_set_bounty(bounty - 45.0)
	_wait = REST_BETWEEN * 2.0
	save_game()
	mercenary_defeated.emit(merc, xp, merc.data.trophy if first else "")


func has_trophy(id: StringName) -> bool:
	return defeated_list.has(String(id))


## Vaelen tombe : la prime est payée, les traqueurs repartent. La quête en cours ne bouge pas.
func _on_fell() -> void:
	_set_bounty(minf(bounty * 0.4, STEP - 1.0))
	_wait = REST_BETWEEN * 2.0
	call_off()


func call_off() -> void:
	for n in get_tree().get_nodes_in_group(&"mercenaries") + get_tree().get_nodes_in_group(&"mercenary_props"):
		n.queue_free()


# ---- sauvegarde

func save_game() -> void:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({ "version": 1, "bounty": bounty, "defeated": defeated_list }))


func load_game() -> void:
	bounty = 0.0
	defeated_list = {}
	if not FileAccess.file_exists(save_path):
		return
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not v is Dictionary:
		return
	bounty = clampf(float(v.get("bounty", 0.0)), 0.0, 100.0)
	var list: Variant = v.get("defeated")
	if list is Dictionary:
		for id: String in list:
			if list[id] is Dictionary and roster.any(func(d: MercenaryData) -> bool: return String(d.id) == id):
				defeated_list[id] = { "count": int(list[id].get("count", 1)), "tier": clampi(int(list[id].get("tier", 1)), 0, 5) }


func clear_all() -> void:
	bounty = 0.0
	defeated_list = {}
	_wait = 6.0
	_quiet = 0.0
	if is_inside_tree():
		call_off()
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	bounty_level_changed.emit(0, 0.0)
