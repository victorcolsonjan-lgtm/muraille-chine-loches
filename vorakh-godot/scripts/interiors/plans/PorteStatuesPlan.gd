extends InteriorPlan
## Enceinte basse, cour aux deux statues, porte à herse entre deux tours, et la Salle des Serments taillée dans la montagne.


func spawn() -> Dictionary:
	return { "pos": Vector3(0, 0.1, 20), "yaw": 0.0 }


func exit_position() -> Vector3:
	return Vector3(0, 1.5, 26.5)


func bounds() -> AABB:
	return AABB(Vector3(-13, -1, -41), Vector3(26, 16, 39.5))


func mood() -> Dictionary:
	return { "sky": Color(0.5, 0.6, 0.74), "ambient": Color(0.36, 0.42, 0.56), "ambient_energy": 0.95, "fog": Color(0.3, 0.36, 0.48), "fog_density": 0.008, "volumetric": 0.006, "sun": Color(0.95, 0.96, 1.0), "sun_energy": 1.2, "sun_rot": Vector3(-46, 30, 0), "exposure": 1.35 }


func ghosts() -> Array[Dictionary]:
	return [{ "kind": "revenant", "route": [Vector3(3, 0.1, 9), Vector3(-3, 0.1, 9)] }, { "kind": "neige", "route": [Vector3(-9, 0.1, 13), Vector3(-4, 0.1, 16)] }]


func build(b: InteriorBuilder) -> void:
	b.floor_rect(-24, 24, 0, 25, 0.0, "snow", 3.0)
	for i in 16:
		b.box(Vector3(b.rng.randf_range(-1.6, 1.6), 0.03, 24 - i * 1.55), Vector3(1.6, 0.07, 1.3), "warm", false, Vector3(0, b.rng.randf(), 0))
	# enceinte basse, ouverte dans l'axe
	for e: float in [-1.0, 1.0]:
		b.wall(Vector3(e * 4.5, 0, 24.4), Vector3(e * 23, 0, 24.4), 4.6, 1.2)
		b.crenels(Vector3(e * 7.5, 4.6, 24.4), Vector3(e * 23, 4.6, 24.4), 0.9)
		b.box(Vector3(e * 5.6, 3.2, 24.4), Vector3(3.4, 6.4, 3.4), "stone")
		b.crenels(Vector3(e * 5.6 - 1.7, 6.4, 26), Vector3(e * 5.6 + 1.7, 6.4, 26), 0.6)
		b.crenels(Vector3(e * 5.6 - 1.7, 6.4, 22.8), Vector3(e * 5.6 + 1.7, 6.4, 22.8), 0.6)
		b.sentinel(Vector3(e * 5.6, 0, 4.2), 8.4)
		# courtine
		b.wall(Vector3(e * 11, 0, -1), Vector3(e * 24, 0, -1), 11.0, 2.0)
		b.crenels(Vector3(e * 11, 11, 0), Vector3(e * 24, 11, 0), 0.8)
		for x: float in [14.0, 18.0, 22.0]:
			b.box(Vector3(e * x, 4.5, 0.4), Vector3(1.2, 9.0, 1.4), "stone")
			b.box(Vector3(e * x, 1.0, 0.7), Vector3(1.5, 2.0, 2.0), "trim", false)
		_gate_tower(b, e)
		for q: Array in [[9.0, 9.0, 6.0], [12.0, 15.0, 5.0], [17.0, 8.0, 7.0], [20.0, 17.0, 5.5], [14.0, 20.0, 4.5]]:
			b.fir(Vector3(e * q[0], 0, q[1]), q[2])
	# façade et passage, voûté sous la salle du treuil
	b.wall(Vector3(-4.5, 0, -1), Vector3(4.5, 0, -1), 13.5, 2.0, [{ "s": 4.5, "w": 5.0, "h": 6.6 }])
	b.wall(Vector3(-4.5, 0, -10.5), Vector3(4.5, 0, -10.5), 13.5, 1.0, [{ "s": 4.5, "w": 5.0, "h": 6.2 }])
	b.crenels(Vector3(-4.5, 13.5, -0.4), Vector3(4.5, 13.5, -0.4), 0.8)
	b.floor_rect(-5, 5, -11, 0, 0.0)
	b.floor_rect(-5, 5, -10, -2, 7.6)
	b.floor_rect(-4.6, 4.6, -11, 0, 13.5, "stone", 2.4)
	for z: float in [-3.5, -6.0, -8.5]:
		b.rib(Vector3(-4, 4.2, z), Vector3(4, 4.2, z), 2.6, 0.36)
	b.mover(&"herse", Vector3(0, 7.2, -1.1), Vector3(4.8, 6.4, 0.2), "iron", true).set_meta(&"no_nav", true)
	# treuil
	b.shape("prism", Vector3(0, 8.7, -3.6), Vector3(1.1, 4.4, 1.1), "wood", Vector3(0, 0, PI / 2))
	for x: float in [-2.4, 2.4]:
		b.box(Vector3(x, 8.4, -3.6), Vector3(0.4, 1.7, 1.4), "wood")
		b.beam(Vector3(x * 0.7, 8.7, -3.2), Vector3(x * 0.7, 7.6, -2.1), 0.12, "iron")
	b.collide(Vector3(0, 8.6, -3.6), Vector3(4.6, 1.6, 1.1))
	b.torch(Vector3(-3.95, 9.6, -7), Vector3(1, 0, 0))
	b.torch(Vector3(-3.95, 2.6, -6), Vector3(1, 0, 0))
	_hall(b)


func _gate_tower(b: InteriorBuilder, e: float) -> void:
	var door := { "s": 4.5, "w": 1.8, "h": 3.0 }
	b.wall(Vector3(e * 4.5, 0, -1.5), Vector3(e * 4.5, 0, -10.5), 7.1, 1.0, [door])
	b.wall(Vector3(e * 4.5, 7.6, -1.5), Vector3(e * 4.5, 7.6, -10.5), 5.9, 1.0, [door])
	b.wall(Vector3(e * 4.5, 0, -0.4), Vector3(e * 11.5, 0, -0.4), 16.0, 1.4, [{ "s": 3.5, "w": 0.8, "h": 2.8, "y": 9.6 }])
	b.wall(Vector3(e * 11.5, 0, -0.4), Vector3(e * 11.5, 0, -10.5), 16.0, 1.0)
	b.wall(Vector3(e * 4.5, 0, -10.5), Vector3(e * 11.5, 0, -10.5), 16.0, 1.0)
	b.floor_rect(minf(e * 4.0, e * 12), maxf(e * 4.0, e * 12), -11, 0.3, 16.0, "stone", 2.4)
	b.crenels(Vector3(e * 4.4, 16, 0), Vector3(e * 11.8, 16, 0), 0.8)
	b.crenels(Vector3(e * 11.7, 16, 0), Vector3(e * 11.7, 16, -10.6), 0.8)
	b.box(Vector3(e * 8, 0.8, 0.6), Vector3(7.4, 1.6, 1.0), "trim", false)
	b.brazier(Vector3(e * 8, 16, -2.6), 1.3)
	var x0 := minf(e * 5.0, e * 11.0)
	b.floor_rect(x0, x0 + 6.0, -10, -1.1, 0.0)
	if e > 0.0: # escalier vers le treuil
		b.square_stairs(x0, x0 + 6.0, -10, -1.2, 1.3, 0.0, 4, 1.9, "floor", 3)
		b.floor_with_holes(Rect2(x0, -10, 6.0, 8.8), [Rect2(x0, -10, 6.0, 1.3), Rect2(x0 + 4.7, -10, 1.3, 7.5)], 7.6)
	else: # corps de garde
		b.floor_rect(x0, x0 + 6.0, -10, -1.1, 7.6)
		b.box(Vector3(-8, 0.8, -4.4), Vector3(2.4, 0.14, 1.2), "wood")
		b.crate(Vector3(-10.2, 0, -2.6))
		b.barrel(Vector3(-10.3, 0, -9.2))
		for i in 4: # râtelier
			b.beam(Vector3(-10.85, 0.2, -5.4 - i * 0.5), Vector3(-10.85, 2.6, -5.4 - i * 0.5), 0.07, "iron")
	b.torch(Vector3(e * 8, 3.0, -9.95), Vector3(0, 0, 1))


## Salle des Serments : deux files de piliers, quatre sentinelles, la grande niche du fond.
func _hall(b: InteriorBuilder) -> void:
	b.tint = "rock"
	b.floor_rect(-12, 12, -40, -11, 0.0, "floor", 2.0)
	for e: float in [-1.0, 1.0]:
		b.wall(Vector3(e * 12, 0, -11), Vector3(e * 12, 0, -40), 14.0, 1.6)
		for i in 4:
			var z := -14.5 - i * 7.0
			b.pillar(Vector3(e * 6.2, 0, z), 14.0, 0.85, true)
			b.rib(Vector3(e * 6.2, 9.5, z), Vector3(e * 12, 9.5, z), 2.6, 0.5)
			if i < 3:
				b.rib(Vector3(e * 6.2, 9.8, z), Vector3(e * 6.2, 9.8, z - 7.0), 3.4, 0.5)
				b.banner(Vector3(e * 11.1, 9.0, z - 3.5), 4.8, 1.6, -e * PI / 2, [Color(0.42, 0.07, 0.06), Color(0.1, 0.2, 0.36), Color(0.38, 0.28, 0.08)][i])
		b.wall(Vector3(e * 4.2, 11, -11.6), Vector3(e * 12.5, 11, -11.6), 3.0, 1.0)
		b.brazier(Vector3(e * 3.4, 0, -35.5), 1.2, &"feu_g" if e < 0.0 else &"feu_d")
		b.brazier(Vector3(e * 3.6, 0, -13.2), 0.9)
		b.brazier(Vector3(e * 3.8, 0, -21.5), 1.1)
		b.brazier(Vector3(e * 3.8, 0, -28.5), 1.1)
		b.torch(Vector3(e * 11.1, 4.0, -14.6), Vector3(-e, 0, 0))
		b.torch(Vector3(e * 11.1, 4.0, -35.0), Vector3(-e, 0, 0))
		for z: float in [-18.0, -28.5]:
			b.sentinel(Vector3(e * 9.6, 0, z), 6.4, -e * PI / 2)
	b.wall(Vector3(-4.5, 7.2, -11.2), Vector3(4.5, 7.2, -11.2), 6.8, 0.6)
	for i in 4:
		b.rib(Vector3(-6.2, 9.5, -14.5 - i * 7.0), Vector3(6.2, 9.5, -14.5 - i * 7.0), 4.2, 0.6)
	b.floor_rect(-13, 13, -41, -11, 14.8, "stone", 3.0, 0.9)
	# grande niche, visible du dehors comme l'arc géant dans la falaise
	b.wall(Vector3(-12, 0, -40), Vector3(12, 0, -40), 14.0, 1.6, [{ "s": 12.0, "w": 7.0, "h": 11.5 }, { "s": 20.5, "w": 3.2, "h": 4.6 }])
	_north_gate(b)
	b.box(Vector3(0, 6, -43.4), Vector3(9, 13, 0.8), "dark")
	b.floor_rect(-3.6, 3.6, -43, -39, 0.8, "trim", 1.4, 0.9)
	b.stairs(Vector3(0, 0, -36.8), Vector3(0, 0.8, -38.8), 6.0, "trim")
	b.sentinel(Vector3(0, 0.8, -41.4), 8.6)
	b.light(Vector3(0, 6, -38), Color(0.55, 0.7, 1.0), 2.0, 12.0, &"lueur_niche")
	b.tint = "stone"
	# la montagne au-dessus de la salle, vue de la cour
	for e: float in [-1.0, 1.0]:
		b.rocks(Vector3(e * 24, 0, -3), Vector3(e * 14.5, 0, -40), 22, 8.0, "rock", false, true)
	b.rocks(Vector3(-15, 14, -16), Vector3(15, 14, -16), 12, 8.0, "rock", false, true)
	b.rocks(Vector3(-14, 16, -27), Vector3(14, 16, -27), 16, 10.0, "rock", false, true)


## Porte nord : elle s'ouvre quand le serment est réglé, et donne sur la Cité des Neiges.
func _north_gate(b: InteriorBuilder) -> void:
	b.floor_rect(6.3, 10.7, -48, -39.5, 0.0, "floor", 1.6)
	for x: float in [6.4, 10.6]:
		b.wall(Vector3(x, 0, -40.8), Vector3(x, 0, -48), 6.0, 0.8, [], "stone", false)
	for z: float in [-42.0, -45.0, -47.6]:
		b.rib(Vector3(6.8, 3.2, z), Vector3(10.2, 3.2, z), 1.9, 0.4)
	b.box(Vector3(8.5, 6.0, -44.4), Vector3(5.4, 0.6, 7.4), "stone")
	b.torch(Vector3(6.85, 2.4, -44), Vector3(1, 0, 0))
	b.mover(&"porte_nord", Vector3(8.5, 2.3, -40.2), Vector3(3.2, 4.6, 0.6), "wood")


func anchors() -> Array[Dictionary]:
	var gold := Color(1.0, 0.78, 0.35)
	return [
		{ "id": "alaric", "pos": Vector3(2.9, 0, 6.4), "yaw": 0.3, "label": "Parler au capitaine Alaric", "look": "being", "kind": "horloge", "accent": gold },
		{ "id": "statue_ouest", "pos": Vector3(-5.6, 0, 7.4), "label": "Examiner la statue de l'ouest", "look": "plaque", "accent": gold },
		{ "id": "statue_est", "pos": Vector3(6.4, 0, 7.6), "label": "Examiner la statue de l'est", "look": "plaque", "accent": gold },
		{ "id": "blason_loup", "pos": Vector3(-6.6, 0, -8.8), "yaw": 0.3, "label": "Prendre le blason du Loup", "look": "part", "accent": Color(0.6, 0.78, 1.0) },
		{ "id": "blason_ours", "pos": Vector3(-9.4, 0, -7.0), "yaw": 0.9, "label": "Prendre le blason de l'Ours", "look": "part", "accent": Color(1.0, 0.5, 0.3) },
		{ "id": "blason_corbeau", "pos": Vector3(-6.4, 0, -2.6), "yaw": -0.4, "label": "Prendre le blason du Corbeau", "look": "part", "accent": Color(0.7, 0.7, 0.75) },
		{ "id": "registre_serment", "pos": Vector3(0, 0, -35), "label": "Ouvrir le registre du serment", "look": "lectern", "accent": gold },
	]


func apply(room: InteriorBase, state: QuestData.State, step: int, choice: StringName, animated: bool) -> void:
	var glow := room.piece(&"lueur_niche") as OmniLight3D
	glow.light_energy = 1.4 + step * 1.6
	glow.light_color = Color(1.0, 0.76, 0.4) if choice == &"briser" else Color(0.55, 0.7, 1.0)
	var lit := step >= 2 or state == QuestData.State.RESOLVED
	room.show_piece(&"feu_g", lit)
	room.show_piece(&"feu_d", lit)
	if state == QuestData.State.RESOLVED:
		room.move_to(&"porte_nord", Vector3(8.5, -2.6, -40.2), animated, 3.0)
