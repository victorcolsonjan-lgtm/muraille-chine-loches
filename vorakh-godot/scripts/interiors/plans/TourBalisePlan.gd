extends InteriorPlan
## Tour carrée : porte au pied, trois niveaux reliés par un escalier qui longe les murs, brasier au sommet.

const LEVELS := [5.0, 10.0, 15.0]


func spawn() -> Dictionary:
	return { "pos": Vector3(0, 0.1, 6), "yaw": 0.0 }


func exit_position() -> Vector3:
	return Vector3(0, 1.5, 10)


func bounds() -> AABB:
	return AABB(Vector3(-4.6, -1, -9.2), Vector3(9.2, 15.5, 9.2))


func mood() -> Dictionary:
	return { "sky": Color(0.56, 0.66, 0.78), "ambient": Color(0.45, 0.52, 0.66), "ambient_energy": 0.8, "fog": Color(0.5, 0.56, 0.66), "fog_density": 0.005, "sun": Color(1.0, 0.96, 0.9), "sun_energy": 1.3, "sun_rot": Vector3(-38, 40, 0), "exposure": 1.15 }


func ghosts() -> Array[Dictionary]:
	return [{ "kind": "neige", "route": [Vector3(4, 0.1, 6.4), Vector3(9, 0.1, 7.2)] }]


func build(b: InteriorBuilder) -> void:
	b.floor_rect(-8, 17, 0.6, 9, 0.0, "snow", 3.0)
	b.floor_rect(-4, 4, -8, 0.6, 0.0)
	# murs : une fenêtre par niveau, la porte dans l'axe
	b.wall(Vector3(-5.2, 0, 0.6), Vector3(5.2, 0, 0.6), 5.0, 1.2, [{ "s": 5.2, "w": 2.2, "h": 3.4 }])
	b.wall(Vector3(-5.2, 5, 0.6), Vector3(5.2, 5, 0.6), 10.0, 1.2, [{ "s": 5.2, "w": 1.1, "h": 2.6, "y": 1.2 }])
	b.wall(Vector3(-5.2, 0, -8.6), Vector3(5.2, 0, -8.6), 15.0, 1.2, [{ "s": 5.2, "w": 1.0, "h": 2.4, "y": 7.6 }])
	for e: float in [-1.0, 1.0]:
		b.wall(Vector3(e * 4.6, 0, 0), Vector3(e * 4.6, 0, -8), 15.0, 1.2, [{ "s": 4.0, "w": 1.0, "h": 2.4, "y": 11.4 if e < 0.0 else 6.6 }])
	b.square_stairs(-4, 4, -8, 0, 1.5, 0.0, 6, 2.5, "floor", 0, [1, 3])
	for i in 3:
		b.floor_with_hole(-4, 4, -8, 0, LEVELS[i], b.stair_hole(-4, 4, -8, 0, 1.5, [1, 3, 1][i], 1.2 if i < 2 else 0.0), "wood" if i < 2 else "floor", 1.1)
		for x: float in [-1.6, 1.6]:
			b.beam(Vector3(x, LEVELS[i] - 0.65, -6.4 if i != 1 else -8.0), Vector3(x, LEVELS[i] - 0.65, 0 if i != 1 else -1.6), 0.3)
	# couronnement en encorbellement
	for e: float in [-1.0, 1.0]:
		for i in 7:
			var t := -4.8 + i * 1.6
			b.box(Vector3(t, 14.3, -4 + e * 5.4), Vector3(0.5, 1.2, 0.9), "trim", false)
			b.box(Vector3(e * 5.4, 14.3, -4 + t), Vector3(0.9, 1.2, 0.5), "trim", false)
		b.crenels(Vector3(-5.6, 15, -4 + e * 5.2), Vector3(5.6, 15, -4 + e * 5.2), 0.8, 0.2)
		b.crenels(Vector3(e * 5.2, 15, -9), Vector3(e * 5.2, 15, 1), 0.8, 0.2)
		b.box(Vector3(e * 4.6, 14.9, -4), Vector3(1.6, 0.2, 10.4), "snow", false)
	b.box(Vector3(0, 14.95, 0.6), Vector3(10.4, 0.2, 1.4), "snow", false)
	# brasier du sommet
	b.shape("prism", Vector3(0.4, 15.5, -3.6), Vector3(2.4, 1.0, 2.4), "trim")
	b.shape("cone", Vector3(0.4, 16.6, -3.6), Vector3(3.4, 1.6, 3.4), "iron", Vector3(PI, 0, 0))
	b.shape("prism", Vector3(0.4, 17.4, -3.6), Vector3(3.3, 0.24, 3.3), "iron")
	b.collide(Vector3(0.4, 16.2, -3.6), Vector3(2.4, 2.4, 2.4))
	b.fire(Vector3(0.4, 17.4, -3.6), 2.4, Color(1.0, 0.48, 0.14), &"brasier", true)
	# conduite d'huile, du troisième niveau au brasier
	b.beam(Vector3(3.6, 11.2, -6.3), Vector3(3.6, 11.2, -2.2), 0.16, "gold")
	b.beam(Vector3(3.6, 11.2, -4.2), Vector3(3.6, 14.4, -4.2), 0.16, "gold")
	# le corps de garde, la chambre, la salle d'huile
	b.torch(Vector3(1.8, 2.4, -0.05), Vector3(0, 0, -1))
	b.torch(Vector3(3.95, 7.6, -1.0), Vector3(-1, 0, 0))
	b.torch(Vector3(3.95, 12.4, -0.6), Vector3(-1, 0, 0))
	b.crate(Vector3(0.2, 0, -5.5))
	b.crate(Vector3(1.2, 0, -5.3), 0.7)
	b.barrel(Vector3(-0.9, 0, -5.6))
	b.box(Vector3(-2.9, 5.35, -4.6), Vector3(1.1, 0.4, 2.2), "wood")
	b.box(Vector3(-2.9, 5.62, -4.6), Vector3(1.0, 0.16, 2.0), "cloth", false)
	b.box(Vector3(0.0, 5.75, -1.2), Vector3(1.6, 0.12, 0.9), "wood")
	b.barrel(Vector3(0.2, 10, -7.3))
	b.barrel(Vector3(1.1, 10, -7.3))
	_scaffold(b)
	b.mover(&"treuil", Vector3(6.6, 0.12, -1.6), Vector3(1.8, 0.24, 1.8), "wood").set_meta(&"no_nav", true)


## Échafaudage à l'est : un plancher à 4 m, accessible par une rampe d'escalier.
func _scaffold(b: InteriorBuilder) -> void:
	for x: float in [10.0, 13.0, 16.0]:
		for z: float in [2.4, 5.6]:
			b.beam(Vector3(x, -0.3, z), Vector3(x, 5.6, z), 0.28, "wood", true)
	for z: float in [2.4, 5.6]:
		b.beam(Vector3(9.6, 3.7, z), Vector3(16.4, 3.7, z), 0.24)
		b.beam(Vector3(9.6, 5.2, z), Vector3(16.4, 5.2, z), 0.14)
		b.beam(Vector3(10, 0.4, z), Vector3(13, 3.6, z), 0.16)
		b.beam(Vector3(16, 0.4, z), Vector3(13, 3.6, z), 0.16)
	b.floor_rect(9.6, 16.4, 2.2, 5.8, 4.0, "wood", 0.8, 0.24)
	b.stairs(Vector3(3.0, 0, 4), Vector3(9.6, 4, 4), 1.7, "wood", true)
	b.crate(Vector3(15.6, 4, 3.0), 0.8)


func anchors() -> Array[Dictionary]:
	var oil := Color(1.0, 0.62, 0.2)
	return [
		{ "id": "eldrin", "pos": Vector3(2.4, 0, -2.6), "yaw": -0.6, "label": "Parler à Eldrin l'Éclaireur", "look": "being", "kind": "porteur", "accent": oil },
		{ "id": "poteau_pied", "pos": Vector3(13.0, 0, 7.4), "label": "Inspecter le pied de l'échafaudage", "look": "marker", "accent": oil },
		{ "id": "poteau_corde", "pos": Vector3(11.0, 4, 3.0), "label": "Inspecter la corde", "look": "marker", "accent": oil },
		{ "id": "poteau_bout", "pos": Vector3(15.0, 4, 4.9), "label": "Inspecter le garde-corps", "look": "marker", "accent": oil },
		{ "id": "fiole_fendue", "pos": Vector3(-2.4, 5, -2.2), "label": "Prendre la fiole", "look": "vial", "accent": Color(0.7, 0.35, 0.12) },
		{ "id": "fiole_trouble", "pos": Vector3(-0.8, 10, -5.8), "label": "Prendre la fiole", "look": "vial", "accent": Color(0.75, 0.68, 0.55) },
		{ "id": "fiole_claire", "pos": Vector3(3.2, 10, -4.2), "label": "Prendre la fiole", "look": "vial", "accent": Color(1.0, 0.6, 0.12) },
		{ "id": "vasque", "pos": Vector3(3.0, 15, -2.6), "yaw": -0.6, "label": "Décider de la dernière huile", "look": "lectern", "accent": oil },
	]


func apply(room: InteriorBase, state: QuestData.State, _step: int, choice: StringName, animated: bool) -> void:
	room.show_piece(&"brasier", choice == &"allumer")
	if state == QuestData.State.RESOLVED:
		# le monte-charge reste en bas, prêt à servir : raccourci vers la terrasse
		room.builder.named[&"treuil"].set_meta(&"actif", true)
		if room.get_node_or_null(^"MonteCharge") == null:
			var lift := Lift.new()
			lift.name = "MonteCharge"
			lift.platform = room.builder.named[&"treuil"]
			lift.top = 15.9
			room.add_child(lift)
	if animated and choice == &"allumer":
		QuestManager.message.emit("Le feu prend. On le verra depuis toute la vallée.")
