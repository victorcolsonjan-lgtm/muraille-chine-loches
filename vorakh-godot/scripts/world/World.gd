class_name World
extends Node3D
## Carte continue : six monuments autour d'une place, deux cités, un hameau, des mines, et deux îles suspendues
## reliées à la terre par un escalier et le Grand Pont. Aucun écran de chargement ; ciel et ambiance glissent.

const ROOM := preload("res://scenes/interiors/InteriorBase.tscn")
## Position du seuil de chaque monument et rotation (degrés, toujours des quarts de tour).
const PLACES := {
	"porte_statues": [Vector3(0, 0, -42), 0.0],
	"cathedrale": [Vector3(28, 0, 3), -90.0],
	"crypte": [Vector3(38, -15, -12), -90.0],
	"ruines": [Vector3(0, 0, 38), 180.0],
	"forteresse": [Vector3(-44, 0, 4), 90.0],
	"tour_balise": [Vector3(-27, 0, 46), 90.0],
	"cite_neige": [Vector3(8.5, 0, -90), 0.0],
	"mines": [Vector3(30.5, 0, -151), 0.0],
	"cite_lave": [Vector3(-42, 0, -60), 90.0],
	"hameau": [Vector3(34, 0, -54), -90.0],
	"port": [Vector3(66, 6, 37.5), 180.0],
	"grand_pont": [Vector3(66, 6, 87.4), 180.0],
	"citadelle_celeste": [Vector3(66, 6, 149.4), 180.0],
}
## Sceaux de la campagne : position au sol, largeur et hauteur, orientation, niveau et quêtes exigés.
const SEALS := {
	"acte_2": { "pos": Vector3(0, 0, -17.6), "size": Vector3(7.8, 8, 1), "level": 3, "quests": [&"q01_cathedral_choir", &"q02_beacon_oil"], "to": "la Porte des Sentinelles" },
	"crypte": { "pos": Vector3(18.1, 0, -12), "size": Vector3(3.4, 5, 1), "yaw": PI / 2, "level": 5, "quests": [&"q03_sentinel_oath", &"q04_mine_echoes"], "to": "la Crypte aux Cristaux" },
	"ruines": { "pos": Vector3(0, 0, 18.4), "size": Vector3(6.4, 6, 1), "level": 5, "quests": [&"q03_sentinel_oath", &"q04_mine_echoes"], "to": "les Ruines du Précipice" },
	"hameau": { "pos": Vector3(29.6, 0, -45.6), "size": Vector3(12, 7, 1), "level": 5, "quests": [&"q03_sentinel_oath", &"q04_mine_echoes"], "to": "le Hameau des Exécuteurs" },
	"forge": { "pos": Vector3(-23, 0, 4), "size": Vector3(14, 10, 1), "yaw": PI / 2, "level": 7, "quests": [&"q05_crypt_roots", &"q06_ruins_surveyor"], "to": "la Forge du Volcan" },
	"laves": { "pos": Vector3(-29, 0, -47), "size": Vector3(11, 9, 1), "level": 7, "quests": [&"q05_crypt_roots", &"q06_ruins_surveyor"], "to": "la Cité des Laves" },
	"port": { "pos": Vector3(66, 0, 21.6), "size": Vector3(7.4, 9, 1), "level": 8, "quests": [&"q07_cooled_heart"], "to": "l'Île du Port" },
	"pont": { "pos": Vector3(66, 6, 89.6), "size": Vector3(5.6, 7, 1), "level": 9, "quests": [&"q08_sky_anchors"], "to": "le Grand Pont" },
	"citadelle": { "pos": Vector3(66, 6, 147.2), "size": Vector3(5.6, 7, 1), "level": 10, "quests": [&"q09_bridge_toll"], "to": "la Citadelle Céleste" },
}
const NAMES := {
	"porte_statues": "La Porte des Sentinelles", "cathedrale": "La Cathédrale de Givre", "crypte": "La Crypte aux Cristaux",
	"ruines": "Les Ruines du Précipice", "forteresse": "La Forge du Volcan", "tour_balise": "La Tour-balise",
	"cite_neige": "La Cité des Neiges", "mines": "Les Mines de Vorakh", "cite_lave": "La Cité des Laves", "hameau": "Le Hameau des Exécuteurs",
	"port": "L'Île du Port", "grand_pont": "Le Grand Pont de Liaison", "citadelle_celeste": "La Citadelle Céleste",
}
## Sol commun : l'emprise générale, moins celle des monuments (x, z, largeur, profondeur).
const GROUND := Rect2(-38, -18, 126, 76)
const HOLES: Array[Rect2] = [
	Rect2(-38, -18, 14, 46), Rect2(-26, -2, 8, 12), Rect2(-24, -18, 48, 1), Rect2(-14, 18, 46, 40),
	Rect2(-26.4, 29, 8.4, 25), Rect2(-36.2, 40.8, 9.8, 10.4), Rect2(18, -6, 10, 18), Rect2(28, -9, 52.5, 24),
	Rect2(8, -16.8, 11.8, 9.6), Rect2(19.8, -14.6, 7.2, 5.2), Rect2(32, 21, 56, 38),
]
## Au-delà de cette distance, un lieu n'est plus dessiné. Les îles se voient de loin.
const SIGHT := 75.0
const SIGHT_ISLES := 190.0
const ISLES: Array[StringName] = [&"port", &"grand_pont", &"citadelle_celeste"]

static var skip_title := false
const OUTSIDE := { "sky": Color(0.5, 0.6, 0.73), "ambient": Color(0.5, 0.58, 0.72), "ambient_energy": 0.6, "fog": Color(0.58, 0.66, 0.76), "fog_density": 0.0045, "volumetric": 0.0, "sun": Color(1.0, 0.95, 0.87), "sun_energy": 1.25, "sun_rot": Vector3(-40, -38, 0), "exposure": 1.05 }

var rooms: Dictionary[StringName, InteriorBase] = {}
var player: Player
var horse: Horse
var guide := GuidePath.new()
var current: InteriorBase
var sky := WorldSky.new()
var _shade := Node3D.new()
var _roof_timer := 0.0
var _sheltered := false

var _env := Environment.new()
var _mood := OUTSIDE.duplicate()

@onready var _sun: DirectionalLight3D = $Sun


## Devant la Porte : là où tout commence.
const START := Vector3(0, 0.1, 13)
## Navigation de la place et des chemins calculée.
var place_ready := false


func _ready() -> void:
	add_to_group(&"world")
	for id: String in PLACES:
		var room: InteriorBase = ROOM.instantiate()
		room.name = id
		room.monument_id = id
		room.exit_scene = ""
		room.own_environment = false
		room.spawn_player = false
		room.position = PLACES[id][0]
		room.rotation_degrees.y = PLACES[id][1]
		add_child(room)
		rooms[StringName(id)] = room
	for room: InteriorBase in rooms.values():
		Mission.attach(room)
	for id: String in SEALS:
		add_child(Seal.make(id, SEALS[id]))
	_build_square()
	_setup_environment()
	player = preload("res://scenes/Player.tscn").instantiate()
	add_child(player)
	player.global_position = Campaign.load_checkpoint(START)
	player.checkpoint = player.global_position
	QuestManager.quest_advanced.connect(func(_i: StringName, _s: int) -> void: _checkpoint())
	QuestManager.quest_started.connect(func(_i: StringName) -> void: _checkpoint())
	QuestManager.quest_resolved.connect(func(_i: StringName, _c: StringName) -> void: _checkpoint())
	player.set_yaw(0.0)
	guide.player = player
	add_child(guide)
	horse = Horse.new()
	horse.position = Vector3(5.4, 0.05, 11.6)
	horse.rotation.y = 0.9
	add_child(horse)
	_build_shade()
	if DisplayServer.get_name() != "headless" and not skip_title:
		player.locked = true
		player.hud.campaign.title(func() -> void:
			player.locked = false
			if guide.length < INF: # on commence face à la lumière qui conduit
				var to := guide.ahead(7.5) - player.global_position
				player.set_yaw(atan2(-to.x, -to.z))
			player.hud.campaign.teach())


func _checkpoint() -> void:
	if player.horse == null and player.is_on_floor():
		player.checkpoint = player.global_position
		Campaign.save_checkpoint(player.global_position)


## L'ombre qui prend du retard : elle apparaît à l'acte III et s'attarde un peu plus à chaque acte.
func _build_shade() -> void:
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color(0.03, 0.0, 0.07, 0.62)
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for q: Array in [["box", Vector3(-0.13, 0, 0.45), Vector3(0.17, 0.01, 0.9)], ["box", Vector3(0.13, 0, 0.45), Vector3(0.17, 0.01, 0.9)], ["box", Vector3(0, 0, 1.25), Vector3(0.5, 0.01, 0.75)], ["prism", Vector3(0, 0, 1.78), Vector3(0.3, 0.01, 0.36)]]:
		var m := MeshInstance3D.new()
		m.mesh = InteriorBuilder.unit_mesh(q[0])
		m.position = q[1]
		m.scale = q[2]
		m.material_override = ink
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shade.add_child(m)
	add_child(_shade)


func _look_for(inside: InteriorBase) -> StringName:
	if inside:
		return inside.plan.sky()
	var p := player.global_position
	if p.z < -27.0 and absf(p.x) > 24.0:
		return &"cendre" if p.x < 0.0 else &"fantome"
	return &"place" if p.z < 30.0 or p.x < 34.0 else &"celeste"


func _setup_environment() -> void:
	InteriorBase.configure_environment(_env, _mood)
	add_child(sky)
	sky.setup(_env)
	_env.volumetric_fog_enabled = true
	($WorldEnvironment as WorldEnvironment).environment = _env


func _process(delta: float) -> void:
	if player == null:
		return
	var inside: InteriorBase = null
	for room: InteriorBase in rooms.values():
		if room.plan.bounds().has_point(room.to_local(player.global_position)):
			inside = room
	for room: InteriorBase in rooms.values():
		var box := room.global_transform * room.plan.bounds()
		var p := player.global_position
		var gap := p.distance_to(p.clamp(box.position, box.end))
		var far := SIGHT_ISLES if room.name in ISLES and p.z > -20.0 else SIGHT
		room.visible = gap < far
		for g in room.ghosts:
			if not is_instance_valid(g):
				continue
			if gap >= 25.0 and g.is_physics_processing():
				g.forget() # loin du joueur : il ne doit plus compter comme poursuivant
			g.set_physics_process(gap < 25.0)
	if inside != current:
		current = inside
		_checkpoint()
		if inside:
			player.hud.announce(NAMES[inside.monument_id])
	var goal: Dictionary = OUTSIDE.duplicate()
	if inside:
		goal.merge({ "sun_energy": 0.0 }, true)
		goal.merge(inside.plan.mood(), true)
		if FortManager.freed(StringName(inside.monument_id)): # un lieu libéré respire
			goal["ambient_energy"] = float(goal["ambient_energy"]) * 1.18
			goal["fog_density"] = float(goal["fog_density"]) * 0.7
	var t := 1.0 - exp(-delta * 2.2)
	for key: String in ["sky", "ambient", "ambient_energy", "fog", "fog_density", "volumetric", "exposure"]:
		_mood[key] = lerp(_mood[key], goal.get(key, 0.0), t)
	InteriorBase.tune_environment(_env, _mood)
	_roof_timer -= delta
	if _roof_timer <= 0.0:
		_roof_timer = 0.4
		var from := player.global_position + Vector3(0, 2.0, 0)
		_sheltered = not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3(0, 22, 0), 1)).is_empty()
	sky.blend(_look_for(inside), player.global_position, _sheltered, delta)
	_sun.light_energy = sky.sun_power
	_sun.light_color = sky.sun_color
	_sun.visible = sky.sun_power > 0.03
	# l'ombre en retard
	_shade.visible = Campaign.act() >= 3 and Campaign.ending() == &"" and player.horse == null
	var behind := Vector3(player.global_position.x, player.global_position.y + 0.04, player.global_position.z)
	_shade.global_position = _shade.global_position.lerp(behind, 1.0 - exp(-delta * (6.0 - Campaign.act()))) if _shade.global_position.distance_to(behind) < 12.0 else behind
	_shade.rotation.y = lerp_angle(_shade.rotation.y, player._knight.rotation.y, 1.0 - exp(-delta * 1.2))


## Sol, chemins, place et rochers de bordure.
func _build_square() -> void:
	var region := NavigationRegion3D.new()
	region.name = "Place"
	add_child(region)
	var b := InteriorBuilder.new(77)
	region.add_child(b)
	for r in InteriorBuilder.cut(GROUND, HOLES):
		b.floor_rect(r.position.x, r.end.x, r.position.y, r.end.y, 0.0, "snow", 3.2)
	# la place : anneau pavé, gardien du feu, quatre pierres gravées
	for ring in 4:
		var n := 14 + ring * 8
		for i in n:
			var a := TAU * i / n
			b.box(Vector3(cos(a), 0, sin(a)) * (3.4 + ring * 1.35) + Vector3(0, 0.03, 0), Vector3(1.2, 0.08, 1.15), "warm" if (i + ring) % 3 else "trim", false, Vector3(0, -a, 0))
	b.shape("prism", Vector3(0, 0.3, 0), Vector3(4.4, 0.6, 4.4), "trim")
	b.collide(Vector3(0, 0.3, 0), Vector3(3.6, 0.6, 3.6))
	b.brazier(Vector3(0, 0.6, 0), 1.7)
	for i in 4:
		var a := PI / 4 + i * PI / 2
		var p := Vector3(cos(a), 0, sin(a)) * 6.8
		b.box(p + Vector3(0, 1.7, 0), Vector3(0.9, 3.4, 0.6), "stone", true, Vector3(0, -a + PI / 2, 0.05))
		b.box(p + Vector3(0, 3.45, 0), Vector3(1.0, 0.16, 0.7), "snow", false, Vector3(0, -a + PI / 2, 0.05))
	# un chemin par porte
	_path(b, [Vector3(0, 0, -8), Vector3(0, 0, -17)])
	_path(b, [Vector3(8, 0, 1), Vector3(18, 0, 3), Vector3(28, 0, 3)])
	_path(b, [Vector3(6, 0, -6), Vector3(11, 0, -11.5), Vector3(18, 0, -12)])
	_path(b, [Vector3(0, 0, 8), Vector3(0, 0, 18)])
	_path(b, [Vector3(-8, 0, 1), Vector3(-19, 0, 4)])
	_path(b, [Vector3(-7, 0, 6), Vector3(-17, 0, 20), Vector3(-19, 0, 32), Vector3(-19.5, 0, 46), Vector3(-25, 0, 46)])
	for q: Vector3 in [Vector3(-9, 0, -13), Vector3(4.5, 0, -14.4), Vector3(9.4, 0, 8.6), Vector3(-13.5, 0, 9.5), Vector3(-15.6, 0, 27)]:
		b.brazier(q, 0.9)
	# bosquets serrés dans les angles morts
	for q: Array in [[-13, -13.5, 6], [-16.5, -11, 7.5], [-20, -14, 6], [-20.5, -8, 5], [13, 14.4, 6], [16.2, 15.6, 7], [21, 15.5, 5], [-11, 15, 5], [-22, 13, 6], [-21, 19, 7], [-30, 31, 6], [-34, 35, 7], [-16, 56, 6], [-22, 56.6, 7], [-30, 55, 6], [27, 17, 6], [40, -13.5, 6], [52, -14.5, 7], [66, -13.5, 6]]:
		b.fir(Vector3(q[0], 0, q[1]), q[2])
		b.collide(Vector3(q[0], 1.5, q[1]), Vector3(0.7, 3, 0.7))
	# la carte se ferme sur la roche, pas sur du vide
	b.rocks(Vector3(-38, 0, 29), Vector3(-38, 0, 58), 12, 5.0, "rock", true, true)
	b.rocks(Vector3(-38, 0, 58), Vector3(-14, 0, 58), 11, 5.0, "rock", true, true)
	b.rocks(Vector3(28, 0, -19), Vector3(88, 0, -19), 10, 5.0, "rock", true, true)
	b.rocks(Vector3(86, 0, -18), Vector3(86, 0, 22), 15, 5.0, "rock", true, true)
	b.rocks(Vector3(34, 0, 23.4), Vector3(61.4, 0, 23.4), 8, 4.0, "rock", true, true)
	b.rocks(Vector3(70.6, 0, 23.4), Vector3(86, 0, 23.4), 8, 4.0, "rock", true, true)
	_roads(b)
	b.biome = &"lave"
	b.rocks(Vector3(-24, 0, -19.6), Vector3(-34, 0, -19.6), 18, 6.0, "basalt", true, true)
	b.rocks(Vector3(17, -24, 71), Vector3(-16, 0, 72), 12, 6.0, "rock", false, true)
	b.rocks(Vector3(-15.6, 0, 58), Vector3(-15.6, 0, 70), 9, 4.0, "rock", true, true)
	b.biome = &"lave"
	# le volcan au-dessus de la forge
	for i in 34:
		var a := TAU * i / 34
		b.put("rock", Transform3D(Basis(Vector3.UP, a * 3).scaled_local(Vector3(15, 18, 15)), Vector3(-66 + cos(a) * 21, 27 + (i % 3) * 4, 4 + sin(a) * 17)), "basalt")
		b.put("rock", Transform3D(Basis(Vector3.UP, a * 5).scaled_local(Vector3(11, 15, 11)), Vector3(-66 + cos(a) * 12, 39 + (i % 3) * 3, 4 + sin(a) * 10)), "basalt")
	b.fire(Vector3(-66, 48, 4), 6.0, Color(1.0, 0.32, 0.08), &"cratere", true)
	# coulées de lave et braseros : on reconnaît la forge de loin
	for i in 9:
		var z := -14.0 + i * 4.4
		var p := Vector3(-21.4 - absf(z - 4) * 0.03, 25.5 - (i % 3) * 2.0, z)
		for j in 6:
			var q := p + Vector3(b.rng.randf_range(0.0, 0.5), -b.rng.randf_range(1.6, 3.2), b.rng.randf_range(-0.7, 0.7))
			b.lava_vein(p, q, 0.9 - j * 0.12)
			p = q
	for z: float in [-9.0, 17.0]:
		b.light(Vector3(-17, 14, z), Color(1.0, 0.36, 0.08), 9.0, 20.0)
		b.brazier(Vector3(-19.5, 0, 4 + signf(z - 4) * 7.5), 1.5)
	b.light(Vector3(-24, 5, 4), Color(1.0, 0.4, 0.1), 9.0, 18.0)
	b.biome = &"neige"
	# tertre de la crypte
	b.rocks(Vector3(20.5, 0, -16.6), Vector3(29, 0, -16.6), 3.6, 2.6, "rock", false, true)
	b.rocks(Vector3(21, 0, -8.4), Vector3(27, 0, -8.4), 3.0, 1.8, "rock", false, true)
	b.finish()
	region.navigation_mesh = InteriorBase.make_navigation_mesh()
	region.bake_finished.connect(func() -> void: place_ready = true)
	region.bake_navigation_mesh(true)


## Routes des laves et du hameau, de part et d'autre de la porte ; muret des ruines ; ceinture de la cité des neiges.
func _roads(b: InteriorBuilder) -> void:
	b.biome = &"lave"
	b.floor_rect(-34, -24, -69, -17, 0.0, "basalt", 2.0)
	b.biome = &"fantome"
	b.floor_rect(24, 33.2, -60, -17, 0.0, "mud", 2.4)
	b.biome = &"lave"
	b.rocks(Vector3(-34.6, 0, -18), Vector3(-34.6, 0, -50.4), 9, 5.0, "basalt", true)
	b.rocks(Vector3(-24, 0, -69.6), Vector3(-34, 0, -69.6), 9, 5.0, "basalt", true)
	b.rocks(Vector3(-23.4, 0, -44.5), Vector3(-23.4, 0, -69), 9, 5.0, "basalt", true)
	b.biome = &"fantome"
	b.rocks(Vector3(23.4, 0, -44.5), Vector3(23.4, 0, -60), 8, 4.6, "ruin", true)
	b.rocks(Vector3(23.4, 0, -60.4), Vector3(36, 0, -60.4), 8, 4.6, "ruin", true)
	b.rocks(Vector3(36, 0, -27), Vector3(36, 0, -18), 8, 4.6, "ruin", true)
	b.biome = &"lave"
	for z: float in [-30.0, -40.0, -56.0]:
		b.brazier(Vector3(-32, 0, z), 1.0)
		Kit.lamp(b, Vector3(25.4, 0, z), PI / 2)
	for i in 10:
		var p := Vector3(b.rng.randf_range(-31, -26), 0.02, -24 - i * 4.2)
		b.lava_vein(p, p + Vector3(b.rng.randf_range(-1.5, 1.5), 0, -2.6), 0.12)
	Kit.dead_tree(b, Vector3(31.4, 0, -33), 6.0)
	Kit.dead_tree(b, Vector3(26.0, 0, -50), 5.0)
	b.biome = &"ruines"
	# ruines : muret percé d'une seule porte
	for e: float in [-1.0, 1.0]:
		b.wall(Vector3(e * 3.2, 0, 18.4), Vector3(e * 14.4, 0, 18.4), 3.4, 1.0)
		b.crenels(Vector3(e * 4.0, 3.4, 18.4), Vector3(e * 14.4, 3.4, 18.4), 0.7, 0.4)
		b.box(Vector3(e * 3.9, 2.6, 18.4), Vector3(1.6, 5.2, 1.6), "stone")
	b.biome = &"neige"
	# devant la cité des neiges
	b.rocks(Vector3(-22, 0, -89.4), Vector3(5.6, 0, -89.4), 8, 5.0, "rock", true, true)
	b.rocks(Vector3(11.4, 0, -89.4), Vector3(39, 0, -89.4), 8, 5.0, "rock", true, true)


func _path(b: InteriorBuilder, points: Array) -> void:
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var c: Vector3 = points[i + 1]
		var side := (c - a).normalized().cross(Vector3.UP)
		var n := int(a.distance_to(c) / 0.95)
		for j in n:
			for e in 3:
				if b.rng.randf() < 0.12:
					continue
				var p := a.lerp(c, (j + 0.5) / n) + side * (e - 1) * 1.05 + side * b.rng.randf_range(-0.15, 0.15)
				b.box(p + Vector3(0, 0.02, 0), Vector3(b.rng.randf_range(0.7, 1.0), 0.07, b.rng.randf_range(0.7, 1.0)), "warm" if b.rng.randf() < 0.6 else "stone", false, Vector3(0, b.rng.randf() * TAU, 0))
