extends InteriorPlan
## Salle enfouie : terrasse d'arrivée, pont sur arche, terrasse du fond ; sol bas 5 m plus bas, six piliers géants.

const ICE := Color(0.4, 0.8, 1.0)
const HIGH := 5.0


func spawn() -> Dictionary:
	return { "pos": Vector3(0, 15.1, 23), "yaw": 0.0 }


func exit_position() -> Vector3:
	return Vector3(0, 16.5, 28.5)


func bounds() -> AABB:
	return AABB(Vector3(-21, -2, -48), Vector3(42, 16, 63))


func mood() -> Dictionary:
	return { "sky": Color(0.02, 0.025, 0.035), "ambient": Color(0.24, 0.3, 0.42), "ambient_energy": 1.0, "fog": Color(0.16, 0.2, 0.28), "fog_density": 0.01, "volumetric": 0.02, "exposure": 1.5 }


func patrol() -> Array[Vector3]:
	return [Vector3(-12, 0.1, -12), Vector3(-12, 0.1, -20), Vector3(0, 0.1, -16), Vector3(12, 0.1, -20), Vector3(12, 0.1, -12)]


func build(b: InteriorBuilder) -> void:
	b.tint = "warm"
	_entrance(b)
	b.floor_rect(-20, 20, -32, 0, 0.0, "warm", 2.0)
	# terrasses hautes et leurs murs de soutènement
	b.floor_rect(-20, 20, -8, 0, HIGH, "warm", 1.8)
	b.floor_rect(-20, 20, -32, -24, HIGH, "warm", 1.8)
	b.wall(Vector3(-20, 0, -7.6), Vector3(20, 0, -7.6), HIGH - 0.5, 0.8, [], "stone")
	b.wall(Vector3(-20, 0, -24.4), Vector3(20, 0, -24.4), HIGH - 0.5, 0.8, [], "stone")
	# pont sur deux arches
	b.floor_rect(-2, 2, -24, -8, HIGH, "warm", 1.3)
	for e: float in [-1.0, 1.0]:
		b.wall(Vector3(e * 1.7, 0, -8), Vector3(e * 1.7, 0, -24), HIGH - 0.4, 0.7, [{ "s": 4.3, "w": 5.4, "h": 4.0, "kind": "round" }, { "s": 11.7, "w": 5.4, "h": 4.0, "kind": "round" }], "stone", false)
		b.balustrade(Vector3(e * 1.85, HIGH, -8), Vector3(e * 1.85, HIGH, -24))
	# escaliers : à gauche vers l'avant, à droite vers le fond
	b.stairs(Vector3(-17.5, 0, -16.6), Vector3(-17.5, HIGH, -8), 3.4, "warm")
	b.stairs(Vector3(17.5, 0, -15.4), Vector3(17.5, HIGH, -24), 3.4, "warm")
	b.balustrade(Vector3(-15.6, HIGH, -7.9), Vector3(-2.2, HIGH, -7.9))
	b.balustrade(Vector3(2.2, HIGH, -7.9), Vector3(19.6, HIGH, -7.9))
	b.balustrade(Vector3(-19.6, HIGH, -24.1), Vector3(-2.2, HIGH, -24.1))
	b.balustrade(Vector3(2.2, HIGH, -24.1), Vector3(15.6, HIGH, -24.1))
	for e: float in [-1.0, 1.0]:
		for z: float in [-6.2, -16.0, -25.8]:
			b.pillar(Vector3(e * 9.5, 0, z), 14.0, 1.25, true)
			b.rib(Vector3(e * 9.5, 9.8, z), Vector3(e * 20, 9.8, z), 3.4, 0.8)
			if e > 0.0:
				b.rib(Vector3(-9.5, 9.8, z), Vector3(9.5, 9.8, z), 3.8, 0.8)
		b.rib(Vector3(e * 9.5, 9.8, -6.2), Vector3(e * 9.5, 9.8, -16.0), 3.4, 0.8)
		b.rib(Vector3(e * 9.5, 9.8, -16.0), Vector3(e * 9.5, 9.8, -25.8), 3.4, 0.8)
		# murs latéraux, niches aveugles et roche
		b.wall(Vector3(e * 20.6, 0, 0), Vector3(e * 20.6, 0, -32), 14.0, 1.2)
		b.rocks(Vector3(e * 19.8, 0, -9.5), Vector3(e * 19.8, 0, -13.5) if e < 0.0 else Vector3(e * 19.8, 0, -10.5), 6, 2.4, "basalt", false)
		for z: float in [-4.0, -28.0]:
			b.torch(Vector3(e * 19.9, 7.4, z), Vector3(-e, 0, 0))
		b.brazier(Vector3(e * 3.2, HIGH, -9.0 + 1.6), 0.9)
		b.brazier(Vector3(e * 3.4, HIGH, -26.0), 0.9)
		b.brazier(Vector3(e * 6.4, 0, -12), 1.1)
		b.brazier(Vector3(e * 6.4, 0, -20.4), 1.1)
	b.wall(Vector3(-20, 0, 0.5), Vector3(20, 0, 0.5), 14.0, 1.2, [{ "s": 20.0, "w": 3.2, "h": 4.4, "y": HIGH }])
	b.wall(Vector3(-20, 0, -32.5), Vector3(20, 0, -32.5), 14.0, 1.2, [{ "s": 20.0, "w": 3.2, "h": 4.4, "y": HIGH }])
	b.floor_rect(-21, 21, -33, 1, 14.5, "basalt", 3.0, 0.9)
	b.occluder(Vector3(0, 14.2, -16), Vector3(40, 0.5, 32))
	for q: Array in [[-14.0, 0.0, -21.0, 1.7], [14.5, 0.0, -12.0, 1.9], [-16.5, HIGH, -29.5, 1.3], [17.0, HIGH, -3.0, 1.2], [4.8, 0.0, -21.8, 1.1], [-5.2, 0.0, -9.6, 1.2]]:
		b.crystals(Vector3(q[0], q[1], q[2]), q[3], ICE)
	b.rubble(Vector3(12, 0, -20), 2.6, 34, "warm")
	b.rubble(Vector3(-10, 0, -11), 2.0, 22, "warm")
	for i in 3:
		b.crate(Vector3(13.6 + i * 1.2, HIGH, -30.4), 0.9 - i * 0.15)
	_secret(b)


func _entrance(b: InteriorBuilder) -> void:
	b.floor_rect(-4.8, 4.8, 18.2, 30, 15.0, "snow", 3.0)
	b.floor_rect(-1.6, 1.6, -0.2, 2.0, HIGH, "warm", 1.1)
	b.stairs(Vector3(0, HIGH, 2.0), Vector3(0, 15, 18.2), 3.2, "warm")
	for e: float in [-1.0, 1.0]:
		b.wall(Vector3(e * 2.1, HIGH - 1, 1), Vector3(e * 2.1, HIGH - 1, 19), 14.2, 1.0, [], "stone", false)
		for i in 4:
			if (i % 2 == 0) == (e > 0.0):
				b.torch(Vector3(e * 1.55, HIGH + 2.4 + i * 2.6, 3.0 + i * 4.2), Vector3(-e, 0, 0))
		b.box(Vector3(e * 2.6, 17, 19.2), Vector3(1.6, 4.0, 1.6), "stone")
		b.sentinel(Vector3(e * 3.9, 15, 20.6), 3.4)
	var slope := atan2(10.0, 16.2)
	b.box(Vector3(0, 14.3, 10.1), Vector3(5, 0.5, 19.6), "stone", true, Vector3(-slope, 0, 0))
	b.wall(Vector3(-2.6, 15, 19.2), Vector3(2.6, 15, 19.2), 5.0, 1.2, [{ "s": 2.6, "w": 3.0, "h": 3.9 }])
	for i in 4:
		b.box(Vector3(0, 20.1 + i * 0.45, 18.6), Vector3(6.4 - i * 1.5, 0.5, 2.8), "roof", false)
	b.box(Vector3(0, 21.9, 18.6), Vector3(1.6, 0.16, 2.7), "snow", false)


## Chambre des racines, derrière le mur du fond.
func _secret(b: InteriorBuilder) -> void:
	b.mover(&"porte_secrete", Vector3(0, HIGH + 2.2, -32.5), Vector3(3.2, 4.4, 1.0), "warm")
	b.floor_rect(-6, 6, -46, -32, HIGH, "basalt", 1.5)
	b.wall(Vector3(-6, HIGH, -33), Vector3(-6, HIGH, -46), 9.0, 1.0, [], "rock")
	b.wall(Vector3(6, HIGH, -33), Vector3(6, HIGH, -46), 9.0, 1.0, [], "rock")
	b.wall(Vector3(-6, HIGH, -46), Vector3(6, HIGH, -46), 9.0, 1.0, [], "rock")
	b.floor_rect(-7, 7, -47, -33, HIGH + 9.0, "basalt", 3.0, 0.8)
	for i in 14: # racines qui percent la voûte
		var x := b.rng.randf_range(-5.4, 5.4)
		var z := b.rng.randf_range(-45, -36)
		var prev := Vector3(x, HIGH + 9, z)
		for j in 4:
			var next := prev + Vector3(b.rng.randf_range(-0.9, 0.9), -b.rng.randf_range(0.6, 1.5), b.rng.randf_range(-0.7, 0.7))
			b.beam(prev, next, 0.34 - j * 0.07, "wood")
			prev = next
	# fresque : quatre piliers vivants autour d'une faille
	for i in 4:
		var x := -3.3 + i * 2.2
		b.box(Vector3(x, HIGH + 3.2, -45.42), Vector3(0.7, 4.4, 0.14), "gold", false)
		b.box(Vector3(x, HIGH + 5.6, -45.42), Vector3(1.0, 0.3, 0.18), "gold", false)
	for i in 6:
		b.box(Vector3((i % 2) * 0.5 - 0.25, HIGH + 1.4 + i * 0.75, -45.4), Vector3(0.16, 0.9, 0.12), "cloth", false, Vector3(0, 0, 0.6 if i % 2 else -0.6))
	b.crystals(Vector3(-4.4, HIGH, -43.6), 1.6, Color(0.66, 0.36, 1.0), &"cristal_secret_g")
	b.crystals(Vector3(4.4, HIGH, -43.6), 1.6, Color(0.66, 0.36, 1.0), &"cristal_secret_d")
	b.light(Vector3(0, HIGH + 4, -40), Color(0.62, 0.46, 1.0), 2.4, 12.0, &"lueur_fresque")


func anchors() -> Array[Dictionary]:
	var warm := Color(1.0, 0.72, 0.36)
	return [
		{ "id": "archeologue", "pos": Vector3(-5.0, HIGH, -4.0), "yaw": 0.6, "label": "Parler à l'archéologue", "look": "npc", "accent": warm },
		{ "id": "eclat_1", "pos": Vector3(-13, 0, -13.4), "label": "Prendre l'éclat résonnant", "look": "part", "accent": ICE },
		{ "id": "eclat_2", "pos": Vector3(12.6, 0, -18.6), "label": "Prendre l'éclat résonnant", "look": "part", "accent": ICE },
		{ "id": "eclat_3", "pos": Vector3(0, 0, -16), "label": "Prendre l'éclat résonnant", "look": "part", "accent": ICE },
		{ "id": "eclat_4", "pos": Vector3(14.6, HIGH, -28), "label": "Prendre l'éclat résonnant", "look": "part", "accent": ICE },
		{ "id": "eclat_5", "pos": Vector3(-14, HIGH, -28), "label": "Prendre l'éclat résonnant", "look": "part", "accent": ICE },
		{ "id": "cristal_racine", "pos": Vector3(-6.4, HIGH, -30), "label": "Faire chanter le cristal des racines", "look": "crystal", "accent": Color(0.35, 1.0, 0.5), "note": 220.0 },
		{ "id": "cristal_pierre", "pos": Vector3(-3.9, HIGH, -30), "label": "Faire chanter le cristal de pierre", "look": "crystal", "accent": Color(1.0, 0.72, 0.3), "note": 293.7 },
		{ "id": "cristal_eau", "pos": Vector3(3.9, HIGH, -30), "label": "Faire chanter le cristal d'eau", "look": "crystal", "accent": Color(0.25, 0.6, 1.0), "note": 370.0 },
		{ "id": "cristal_vide", "pos": Vector3(6.4, HIGH, -30), "label": "Faire chanter le cristal du Vide", "look": "crystal", "accent": Color(0.72, 0.32, 1.0), "note": 440.0 },
		{ "id": "fresque", "pos": Vector3(0, HIGH, -43.4), "label": "Lire la fresque", "look": "lectern", "accent": Color(0.72, 0.5, 1.0) },
	]


func apply(room: InteriorBase, state: QuestData.State, step: int, choice: StringName, animated: bool) -> void:
	if step >= 2 or state == QuestData.State.RESOLVED:
		room.move_to(&"porte_secrete", Vector3(0, HIGH - 2.5, -32.5), animated, 3.5)
	var glow := room.piece(&"lueur_fresque") as OmniLight3D
	glow.light_color = Color(1.0, 0.78, 0.45) if choice == &"reveler" else Color(0.62, 0.46, 1.0)
	glow.light_energy = 1.0 if choice == &"taire" else 2.6
