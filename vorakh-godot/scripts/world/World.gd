class_name World
extends Node3D
## Carte compacte : six monuments autour d'une place, sans terrain vide et sans écran de chargement.
## Les portes principales donnent sur la place ; l'ambiance glisse quand on franchit un seuil.

const ROOM := preload("res://scenes/interiors/InteriorBase.tscn")
## Position du seuil de chaque monument et rotation (degrés, toujours des quarts de tour).
const PLACES := {
	"porte_statues": [Vector3(0, 0, -42), 0.0],
	"cathedrale": [Vector3(28, 0, 3), -90.0],
	"crypte": [Vector3(38, -15, -12), -90.0],
	"ruines": [Vector3(0, 0, 38), 180.0],
	"forteresse": [Vector3(-44, 0, 4), 90.0],
	"tour_balise": [Vector3(-27, 0, 46), 90.0],
}
const NAMES := {
	"porte_statues": "La Porte des Sentinelles", "cathedrale": "La Cathédrale de Givre", "crypte": "La Crypte aux Cristaux",
	"ruines": "Les Ruines du Précipice", "forteresse": "La Forge du Volcan", "tour_balise": "La Tour-balise",
}
## Sol commun : l'emprise générale, moins celle des monuments (x, z, largeur, profondeur).
const GROUND := Rect2(-38, -18, 126, 76)
const HOLES: Array[Rect2] = [
	Rect2(-38, -18, 14, 46), Rect2(-26, -2, 8, 12), Rect2(-24, -18, 48, 1), Rect2(-14, 18, 46, 40),
	Rect2(-26.4, 29, 8.4, 25), Rect2(-36.2, 40.8, 9.8, 10.4), Rect2(18, -6, 10, 18), Rect2(28, -9, 52.5, 24),
	Rect2(8, -16.8, 11.8, 9.6), Rect2(19.8, -14.6, 7.2, 5.2), Rect2(32, 20.5, 56, 38),
]
const OUTSIDE := { "sky": Color(0.5, 0.6, 0.73), "ambient": Color(0.5, 0.58, 0.72), "ambient_energy": 0.6, "fog": Color(0.58, 0.66, 0.76), "fog_density": 0.0045, "volumetric": 0.0, "sun": Color(1.0, 0.95, 0.87), "sun_energy": 1.25, "sun_rot": Vector3(-40, -38, 0), "exposure": 1.05 }

var rooms: Dictionary[StringName, InteriorBase] = {}
var player: Player
var horse: Horse
var current: InteriorBase

var _env := Environment.new()
var _mood := OUTSIDE.duplicate()

@onready var _sun: DirectionalLight3D = $Sun


func _ready() -> void:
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
	_build_square()
	_setup_environment()
	player = preload("res://scenes/Player.tscn").instantiate()
	add_child(player)
	player.global_position = Vector3(0, 0.1, 13)
	player.set_yaw(0.0)
	horse = Horse.new()
	horse.position = Vector3(5.4, 0.05, 11.6)
	horse.rotation.y = 0.9
	add_child(horse)


func _setup_environment() -> void:
	InteriorBase.configure_environment(_env, _mood)
	_env.volumetric_fog_enabled = true
	($WorldEnvironment as WorldEnvironment).environment = _env


func _process(delta: float) -> void:
	if player == null:
		return
	var inside: InteriorBase = null
	for room: InteriorBase in rooms.values():
		if room.plan.bounds().has_point(room.to_local(player.global_position)):
			inside = room
	if inside != current:
		current = inside
		if inside:
			player.hud.announce(NAMES[inside.monument_id])
	var goal: Dictionary = OUTSIDE.duplicate()
	if inside:
		goal.merge({ "sun_energy": 0.0 }, true)
		goal.merge(inside.plan.mood(), true)
	var t := 1.0 - exp(-delta * 2.2)
	for key: String in ["sky", "ambient", "ambient_energy", "fog", "fog_density", "volumetric", "exposure"]:
		_mood[key] = lerp(_mood[key], goal.get(key, 0.0), t)
	InteriorBase.tune_environment(_env, _mood)
	# le soleil du dehors reste fixe : les murs font l'ombre. Il s'éteint seulement sous terre.
	_sun.light_energy = lerpf(_sun.light_energy, OUTSIDE["sun_energy"] if goal["sun_energy"] > 0.0 else 0.0, t)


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
	b.rocks(Vector3(34, 0, 22), Vector3(86, 0, 22), 8, 4.0, "rock", true, true)
	b.rocks(Vector3(-24, 0, -19.6), Vector3(-34, 0, -19.6), 18, 6.0, "basalt", true, true)
	b.rocks(Vector3(17, -24, 71), Vector3(-16, 0, 72), 12, 6.0, "rock", false, true)
	b.rocks(Vector3(-15.6, 0, 58), Vector3(-15.6, 0, 70), 9, 4.0, "rock", true, true)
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
	# tertre de la crypte
	b.rocks(Vector3(20.5, 0, -16.6), Vector3(29, 0, -16.6), 3.6, 2.6, "rock", false, true)
	b.rocks(Vector3(21, 0, -8.4), Vector3(27, 0, -8.4), 3.0, 1.8, "rock", false, true)
	b.finish()
	region.navigation_mesh = InteriorBase.make_navigation_mesh()
	region.bake_navigation_mesh(true)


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
