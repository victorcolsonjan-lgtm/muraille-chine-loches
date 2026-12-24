extends InteriorPlan
## Caverne de lave : pont à arches, bastion rond, grand escalier, puis la halle de forge derrière la porte.

const HIGH := 5.0
const BED := -8.0


func spawn() -> Dictionary:
	return { "pos": Vector3(0, 0.1, 21), "yaw": 0.0 }


func exit_position() -> Vector3:
	return Vector3(0, 1.5, 27.5)


func bounds() -> AABB:
	return AABB(Vector3(-22, -10, -48), Vector3(44, 34, 74))


func mood() -> Dictionary:
	return { "sky": Color(0.09, 0.03, 0.02), "ambient": Color(0.72, 0.42, 0.32), "ambient_energy": 1.0, "fog": Color(0.3, 0.11, 0.05), "fog_density": 0.006, "volumetric": 0.005, "exposure": 1.4 }


func patrol() -> Array[Vector3]:
	return [Vector3(-9, HIGH + 0.1, -18), Vector3(-9, HIGH + 0.1, -24), Vector3(9, HIGH + 0.1, -24), Vector3(9, HIGH + 0.1, -18)]


func build(b: InteriorBuilder) -> void:
	b.tint = "basalt"
	b.floor_rect(-6, 6, 18, 26, 0.0, "basalt", 1.8)
	b.lava(Vector3(0, BED, -8), Vector2(46, 56), &"lac")
	_bridge(b)
	_bastion(b)
	_hall(b)
	# parois de la caverne en orgues basaltiques
	for e: float in [-1.0, 1.0]:
		for i in 26:
			var z := 21 - i * 2.7
			var h := b.rng.randf_range(34, 38)
			var x := e * b.rng.randf_range(20.5, 22.5)
			b.shape("prism", Vector3(x, BED + h / 2 - 1, z), Vector3(3.4, h, 3.4), "basalt")
			b.shape("prism", Vector3(e * b.rng.randf_range(17.5, 19.5), BED + h * 0.12, z + 1.0), Vector3(2.4, h * 0.3, 2.4), "basalt")
		b.collide(Vector3(e * 21.5, 4, -13), Vector3(3, 30, 74))
		for i in 7:
			b.shape("prism", Vector3(e * b.rng.randf_range(7, 13), BED + 1.0, 14 - i * 1.2), Vector3(2.2, b.rng.randf_range(3, 9), 2.2), "basalt")
		b.light(Vector3(e * 13, BED + 3, 10), Color(1.0, 0.4, 0.1), 11.0, 26.0)
		b.light(Vector3(e * 15, BED + 3, -8), Color(1.0, 0.4, 0.1), 11.0, 26.0)
	for i in 30: # stalactites
		var h := b.rng.randf_range(3, 10)
		b.shape("cone", Vector3(b.rng.randf_range(-20, 20), 24 - h / 2, b.rng.randf_range(-14, 18)), Vector3(2.4, h, 2.4), "basalt", Vector3(PI, 0, 0))
	for e: float in [-1.0, 1.0]:
		b.box(Vector3(e * 23.6, 8, -14), Vector3(1.2, 36, 74), "basalt", false)
	b.floor_rect(-24, 24, -49, 20, 25.0, "basalt", 5.0, 1.2)
	for e: float in [-1.0, 1.0]: # bouche de la caverne
		b.rocks(Vector3(e * 7, -9, 20), Vector3(e * 23, -9, 20), 34, 6.0, "basalt", true)
	for e: float in [-1.0, 1.0]:
		b.box(Vector3(e * 15.4, 8, 20.8), Vector3(17, 36, 1.4), "basalt", false)
	b.box(Vector3(0, 18.5, 20.8), Vector3(16, 15, 1.4), "basalt", false)
	b.rocks(Vector3(-7, 9, 20), Vector3(7, 9, 20), 15, 6.0, "basalt", false)


func _bridge(b: InteriorBuilder) -> void:
	b.floor_rect(-2.4, 2.4, 8, 18, 0.0, "basalt", 1.3)
	for e: float in [-1.0, 1.0]:
		b.wall(Vector3(e * 2.1, BED, 18), Vector3(e * 2.1, BED, 8), 7.6, 0.8, [{ "s": 5.0, "w": 7.0, "h": 7.0, "kind": "round" }], "stone", false)
		b.wall(Vector3(e * 2.3, 0, 18), Vector3(e * 2.3, 0, 8), 1.1, 0.5, [], "stone", false)
		for z: float in [17.6, 13.0, 8.4]:
			b.box(Vector3(e * 2.3, 0.8, z), Vector3(0.9, 1.6, 0.9), "trim")
	# second pont, au loin, rompu
	b.floor_rect(-20, -12, 1, 4, 0.6, "basalt", 1.6)
	b.wall(Vector3(-20, BED, 2.5), Vector3(-12, BED, 2.5), 8.0, 1.2, [{ "s": 4.0, "w": 5.4, "h": 7.0, "kind": "round" }], "stone", false)


func _bastion(b: InteriorBuilder) -> void:
	b.floor_rect(-10, 10, -8, 8, 0.0, "basalt", 1.8)
	b.box(Vector3(0, BED / 2 - 0.3, 0), Vector3(19.6, -BED - 0.6, 15.6), "stone")
	for i in 22: # orgues autour du bastion
		var a := PI * i / 21
		b.shape("prism", Vector3(cos(a) * 10.4, -4.4, 0.5 + sin(a) * 8.0), Vector3(2.4, 7.6 + (i % 3) * 0.5, 2.4), "basalt")
	for e: float in [-1.0, 1.0]:
		b.wall(Vector3(e * 2.6, 0, 7.7), Vector3(e * 10, 0, 7.7), 3.0, 0.9)
		b.crenels(Vector3(e * 4, 3, 7.7), Vector3(e * 10, 3, 7.7), 0.6)
		b.box(Vector3(e * 3.4, 2.4, 7.7), Vector3(1.8, 4.8, 1.8), "stone")
		b.brazier(Vector3(e * 3.4, 4.8, 7.7), 0.9, &"", true)
		b.wall(Vector3(e * 9.7, 0, 7.7), Vector3(e * 9.7, 0, -8), 2.0, 0.9)
		b.crenels(Vector3(e * 9.7, 2, 7), Vector3(e * 9.7, 2, -8), 0.6)
		b.brazier(Vector3(e * 6.4, 0, 0), 1.5, &"", true)
		b.box(Vector3(e * 6.8, HIGH / 2, -11.4), Vector3(7.4, HIGH, 6.6), "stone")
	# grand escalier jusqu'au seuil
	b.stairs(Vector3(0, 0, -5.6), Vector3(0, HIGH, -13.6), 5.6, "basalt")
	b.floor_rect(-10.4, 10.4, -15.4, -13.6, HIGH, "basalt", 1.5)
	b.box(Vector3(0, -1.4, -11.6), Vector3(20.6, 2.8, 7.4), "stone", false)
	for e: float in [-1.0, 1.0]:
		b.box(Vector3(e * 3.1, HIGH - 1.4, -10.0), Vector3(0.7, 4.8, 7.0), "stone")
		b.torch(Vector3(e * 3.4, HIGH + 2.6, -14.9), Vector3(0, 0, 1))


## Halle de forge : foyer au fond, canal de lave en travers, trois vannes, cheminées.
func _hall(b: InteriorBuilder) -> void:
	b.floor_rect(-13, 13, -27, -15.4, HIGH, "basalt", 1.8)
	b.floor_rect(-13, 13, -46, -33, HIGH, "basalt", 1.8)
	b.box(Vector3(0, (BED + HIGH) / 2 - 0.4, -21.2), Vector3(26, HIGH - BED - 0.8, 11.4), "stone", false)
	b.wall(Vector3(-13, HIGH, -15.8), Vector3(13, HIGH, -15.8), 17.0, 1.4, [{ "s": 13.0, "w": 4.0, "h": 6.4 }, { "s": 5.0, "w": 1.6, "h": 6.0, "y": 5.0, "glass": Color(1.0, 0.3, 0.06) }, { "s": 21.0, "w": 1.6, "h": 6.0, "y": 5.0, "glass": Color(1.0, 0.3, 0.06) }])
	b.box(Vector3(0, HIGH + 13.4, -15.0), Vector3(1.5, 6.0, 0.2), "cloth", false)
	for e: float in [-1.0, 1.0]:
		b.wall(Vector3(e * 13, HIGH - 5, -15.8), Vector3(e * 13, HIGH - 5, -46), 21.0, 1.4)
		b.box(Vector3(e * 13.4, HIGH + 10, -15.6), Vector3(2.6, 21, 2.6), "stone", false)
		b.shape("spire", Vector3(e * 13.4, HIGH + 22, -15.6), Vector3(2.8, 4, 2.8), "roof")
		for z: float in [-19.0, -26.0, -34.5, -42.0]:
			b.pillar(Vector3(e * 8.2, HIGH, z), 15.6, 0.85, true)
			b.rib(Vector3(e * 8.2, HIGH + 11, z), Vector3(e * 13, HIGH + 11, z), 3.0, 0.6)
			if e > 0.0:
				b.rib(Vector3(-8.2, HIGH + 11, z), Vector3(8.2, HIGH + 11, z), 4.0, 0.7)
	b.wall(Vector3(-13, HIGH, -46), Vector3(13, HIGH, -46), 16.0, 1.4)
	b.floor_rect(-14, 14, -47, -15, HIGH + 16.4, "basalt", 3.0, 0.9)
	# canal de lave, et la chaussée qui en remonte
	b.box(Vector3(0, HIGH - 5.2, -30), Vector3(26, 1.0, 6), "stone")
	for z: float in [-27.2, -32.8]:
		b.box(Vector3(0, HIGH - 2.6, z), Vector3(26, 5.0, 0.6), "stone")
	b.lava(Vector3(0, HIGH - 1.3, -30), Vector2(25, 5.4), &"canal")
	b.light(Vector3(-6, HIGH, -30), Color(1.0, 0.4, 0.08), 4.0, 14.0, &"lueur_canal_g")
	b.light(Vector3(6, HIGH, -30), Color(1.0, 0.4, 0.08), 4.0, 14.0, &"lueur_canal_d")
	b.mover(&"chaussee", Vector3(0, HIGH - 3.4, -30), Vector3(3.6, 0.8, 6.2), "stone")
	for e: float in [-1.0, 1.0]:
		b.brazier(Vector3(e * 5.4, HIGH, -20.5), 1.2)
		b.brazier(Vector3(e * 5.6, HIGH, -34.6), 1.1)
		b.torch(Vector3(e * 12.2, HIGH + 3, -25), Vector3(-e, 0, 0))
	# foyer
	b.shape("prism", Vector3(0, HIGH + 0.6, -42.6), Vector3(6.4, 1.2, 6.4), "stone")
	b.collide(Vector3(0, HIGH + 0.6, -42.6), Vector3(5.6, 1.2, 5.6))
	b.shape("cone", Vector3(0, HIGH + 11.5, -42.6), Vector3(7.0, 6.0, 7.0), "iron")
	b.shape("prism", Vector3(0, HIGH + 14.4, -42.6), Vector3(2.4, 5.0, 2.4), "iron")
	b.fire(Vector3(0, HIGH + 1.2, -42.6), 3.0, Color(1.0, 0.42, 0.1), &"foyer", true)
	b.crystals(Vector3(0, HIGH + 1.2, -42.6), 1.5, Color(0.35, 0.75, 1.0), &"coeur_froid")
	for e: float in [-1.0, 1.0]:
		b.box(Vector3(e * 5.4, HIGH + 0.45, -39.4), Vector3(0.7, 0.9, 0.7), "wood")
		b.box(Vector3(e * 5.4, HIGH + 1.05, -39.4), Vector3(1.5, 0.35, 0.6), "iron")
		for i in 5:
			b.beam(Vector3(e * 11.0, HIGH + 15, -36.5 - i * 1.6), Vector3(e * 11.0, HIGH + 7.5 + (i % 3), -36.5 - i * 1.6), 0.12, "iron")
		b.crate(Vector3(e * 11.6, HIGH, -44.4))
		b.barrel(Vector3(e * 10.4, HIGH, -44.6))


func anchors() -> Array[Dictionary]:
	var ember := Color(1.0, 0.45, 0.14)
	var cold := Color(0.45, 0.8, 1.0)
	return [
		{ "id": "apprentie", "pos": Vector3(4.6, HIGH, -18.4), "yaw": 0.5, "label": "Parler à l'apprentie", "look": "npc", "accent": ember },
		{ "id": "vanne_ouest", "pos": Vector3(-11.6, HIGH, -22), "yaw": PI / 2, "label": "Tourner la vanne ouest", "look": "valve", "accent": ember },
		{ "id": "vanne_canal", "pos": Vector3(-4.6, HIGH, -25.8), "yaw": 0.0, "label": "Tourner la vanne du canal", "look": "valve", "accent": ember },
		{ "id": "vanne_est", "pos": Vector3(11.6, HIGH, -22), "yaw": -PI / 2, "label": "Tourner la vanne est", "look": "valve", "accent": ember },
		{ "id": "piece_soufflet", "pos": Vector3(-10.8, HIGH, -37), "label": "Récupérer la valve du soufflet", "look": "part", "accent": cold },
		{ "id": "piece_noyau", "pos": Vector3(10.8, HIGH, -37), "label": "Récupérer le noyau fêlé", "look": "part", "accent": cold },
		{ "id": "piece_moule", "pos": Vector3(-6.4, HIGH, -44.2), "label": "Récupérer le moule", "look": "part", "accent": cold },
		{ "id": "coeur_forge", "pos": Vector3(0, HIGH, -38.4), "label": "Décider du sort du cœur", "look": "lectern", "accent": cold },
	]


func apply(room: InteriorBase, state: QuestData.State, step: int, choice: StringName, animated: bool) -> void:
	var cooled := step >= 1 or state == QuestData.State.RESOLVED
	if cooled:
		var channel := room.piece(&"canal")
		var low := HIGH - 4.2
		if animated:
			room.create_tween().tween_property(channel, ^"position:y", low, 3.0)
		else:
			channel.position.y = low
		room.move_to(&"chaussee", Vector3(0, HIGH - 0.42, -30), animated, 3.2)
		for id: StringName in [&"lueur_canal_g", &"lueur_canal_d"]:
			(room.piece(id) as OmniLight3D).light_energy = 1.4
	var relit := choice == &"rallumer"
	room.show_piece(&"foyer", relit)
	room.show_piece(&"coeur_froid", not relit and choice != &"prototype")
