extends InteriorPlan
## Façade à deux tours, rosace et portail au centre ; nef et bas-côtés sous arcs-boutants ; coupole sur le chœur.

const NAVE := 5.5
const AISLE := 11.5
const GLASS_BLUE := Color(0.25, 0.5, 1.0)
const GLASS_AMBER := Color(1.0, 0.62, 0.22)


func spawn() -> Dictionary:
	return { "pos": Vector3(0, 0.1, 7), "yaw": 0.0 }


func exit_position() -> Vector3:
	return Vector3(0, 1.5, 11)


func bounds() -> AABB:
	return AABB(Vector3(-12, -1, -53), Vector3(24, 34, 53))


func mood() -> Dictionary:
	return { "sky": Color(0.55, 0.65, 0.78), "ambient": Color(0.42, 0.52, 0.72), "ambient_energy": 1.0, "fog": Color(0.42, 0.5, 0.64), "fog_density": 0.006, "volumetric": 0.012, "sun": Color(0.95, 0.97, 1.0), "sun_energy": 1.3, "sun_rot": Vector3(-42, 62, 0), "exposure": 1.35 }


func patrol() -> Array[Vector3]:
	return [Vector3(-8.5, 0.1, -12), Vector3(-8.5, 0.1, -37), Vector3(0, 0.1, -41), Vector3(8.5, 0.1, -37), Vector3(8.5, 0.1, -12)]


func build(b: InteriorBuilder) -> void:
	b.floor_rect(-9, 9, 0, 10, 0.0, "snow", 3.0)
	b.floor_rect(-12, 12, -52.5, 0, 0.0, "floor", 1.7)
	# façade : portail, puis rosace au-dessus de la tribune
	b.wall(Vector3(-5, 0, -0.5), Vector3(5, 0, -0.5), 9.0, 1.2, [{ "s": 5.0, "w": 4.0, "h": 6.4 }])
	b.wall(Vector3(-5, 9, -0.5), Vector3(5, 9, -0.5), 10.5, 1.2, [{ "s": 5.0, "w": 6.4, "h": 6.4, "y": 1.6, "kind": "rose", "glass": GLASS_AMBER }])
	for i in 6: # pignon à redents
		b.box(Vector3(0, 19.9 + i * 0.8, -0.5), Vector3(9.5 - i * 1.65, 0.85, 1.1), "stone", false)
	for e: float in [-1.0, 1.0]:
		_tower(b, e)
		# bas-côté
		var windows: Array = []
		for i in 5:
			windows.append({ "s": 3.2 + i * 6.0, "w": 1.9, "h": 4.6, "y": 2.4, "glass": GLASS_BLUE if i % 2 else GLASS_AMBER })
		b.wall(Vector3(e * AISLE, 0, -8), Vector3(e * AISLE, 0, -38), 9.0, 1.0, windows)
		# grandes arcades, puis fenêtres hautes
		var arches: Array = []
		var high: Array = []
		for i in 5:
			arches.append({ "s": 3.2 + i * 6.0, "w": 4.3, "h": 7.6 })
			high.append({ "s": 3.2 + i * 6.0, "w": 1.8, "h": 5.0, "y": 2.2, "glass": GLASS_BLUE })
		b.wall(Vector3(e * NAVE, 0, -8), Vector3(e * NAVE, 0, -38), 9.0, 1.0, arches, "stone", false)
		b.wall(Vector3(e * NAVE, 9, -8), Vector3(e * NAVE, 9, -38), 9.0, 1.0, high)
		for i in 6:
			var z := -8.2 - i * 6.0
			b.pillar(Vector3(e * NAVE, 0, z), 9.0, 0.62)
			b.shape("prism", Vector3(e * (NAVE - 0.6), 13.5, z), Vector3(0.36, 9, 0.36), "trim")
			b.rib(Vector3(e * NAVE, 6.5, z), Vector3(e * AISLE, 6.5, z), 1.8, 0.3)
			# contrefort et arc-boutant
			b.box(Vector3(e * 12.9, 4.6, z), Vector3(1.9, 9.2, 1.0), "stone")
			b.box(Vector3(e * 13.3, 1.2, z), Vector3(2.6, 2.4, 1.3), "trim")
			b.shape("spire", Vector3(e * 12.9, 10.4, z), Vector3(1.1, 2.6, 1.1), "roof")
			b.beam(Vector3(e * 12.6, 8.6, z), Vector3(e * 6.0, 14.6, z), 0.6, "stone")
			b.beam(Vector3(e * 12.6, 9.0, z), Vector3(e * 6.0, 15.0, z), 0.3, "snow")
		b.box(Vector3(e * 8.6, 9.2, -23), Vector3(6.6, 0.4, 30.4), "roof", true)
		b.box(Vector3(e * 8.8, 9.5, -23), Vector3(6.0, 0.24, 29), "snow", false)
		# voûte de la nef : deux pans et leurs nervures
		b.box(Vector3(e * 2.9, 20.4, -19.2), Vector3(7.6, 0.4, 38.2), "stone", false, Vector3(0, 0, -e * 0.72))
		b.box(Vector3(e * 3.1, 20.9, -19.2), Vector3(8.4, 0.3, 38.4), "roof", false, Vector3(0, 0, -e * 0.72))
		b.box(Vector3(e * 3.6, 20.85, -23 + e * 5), Vector3(5.0, 0.16, 17), "snow", false, Vector3(0, 0, -e * 0.72))
		b.box(Vector3(e * AISLE, 9, -45.2), Vector3(1, 18, 0.1), "trim", false)
	for i in 6:
		b.rib(Vector3(-NAVE, 16.6, -8.2 - i * 6.0), Vector3(NAVE, 16.6, -8.2 - i * 6.0), 5.4, 0.42)
		if i < 5:
			b.rib(Vector3(-NAVE, 16.6, -8.2 - i * 6.0), Vector3(NAVE, 16.6, -14.2 - i * 6.0), 5.6, 0.26)
			b.rib(Vector3(NAVE, 16.6, -8.2 - i * 6.0), Vector3(-NAVE, 16.6, -14.2 - i * 6.0), 5.6, 0.26)
	_choir(b)
	_furniture(b)


func _tower(b: InteriorBuilder, e: float) -> void:
	var x0 := e * 11.5
	var x1 := e * 5.5
	var slit := { "s": 3.0, "w": 0.9, "h": 3.0, "y": 11.0, "glass": GLASS_BLUE }
	b.wall(Vector3(x0, 0, -0.5), Vector3(x1, 0, -0.5), 26.0, 1.0, [slit])
	b.wall(Vector3(x0, 0, -0.5), Vector3(x0, 0, -7.5), 26.0, 1.0, [{ "s": 3.5, "w": 0.9, "h": 3.0, "y": 11.0, "glass": GLASS_BLUE }])
	b.wall(Vector3(x0, 0, -7.5), Vector3(x1, 0, -7.5), 26.0, 1.0)
	# côté nef : porte au sol et porte de la tribune
	b.wall(Vector3(x1, 0, -1), Vector3(x1, 0, -7.5), 8.0, 1.0, [{ "s": 3.0, "w": 1.7, "h": 3.0 }])
	b.wall(Vector3(x1, 8, -1), Vector3(x1, 8, -7.5), 18.0, 1.0, [{ "s": 3.0, "w": 1.7, "h": 3.0 }])
	for y: float in [16.5, 25.8]:
		b.box(Vector3(e * 8.5, y, -4), Vector3(7.6, 0.5, 8.6), "trim", false)
	b.shape("spire", Vector3(e * 8.5, 32.5, -4), Vector3(6.4, 13, 6.4), "roof")
	b.shape("spire", Vector3(e * 8.5, 28.2, -4), Vector3(6.7, 4.0, 6.7), "snow")
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			b.box(Vector3(e * 8.5 + x * 3.3, 27, -4 + z * 3.6), Vector3(0.9, 2.4, 0.9), "stone", false)
			b.shape("spire", Vector3(e * 8.5 + x * 3.3, 29.4, -4 + z * 3.6), Vector3(0.9, 2.6, 0.9), "roof")
	var left := minf(x0, x1) + 0.5
	if e < 0.0: # escalier de la tribune, dans la tour gauche
		b.square_stairs(left, left + 5.0, -7.0, -1.0, 1.2, 0.0, 4, 2.0, "floor", 1)
		b.floor_with_holes(Rect2(left, -7.0, 5.0, 6.0), [Rect2(left, -5.8, 1.2, 4.8), Rect2(left, -2.2, 5.0, 1.2)], 8.0)
	else: # sacristie basse, tour droite
		b.floor_rect(left, left + 5.0, -7.0, -1.0, 8.0)
		b.crate(Vector3(10, 0, -6))
		b.barrel(Vector3(10.2, 0, -2))
	b.torch(Vector3(e * 8.5, 3.0, -6.9), Vector3(0, 0, 1))
	# tribune, sous la rosace
	if e < 0.0:
		b.floor_rect(-5, 5, -7.4, -1.1, 8.0, "wood", 1.0)
		b.balustrade(Vector3(-4.9, 8, -7.3), Vector3(4.9, 8, -7.3), "wood")
		b.rib(Vector3(-5, 5.0, -7.2), Vector3(5, 5.0, -7.2), 2.4, 0.4)


func _choir(b: InteriorBuilder) -> void:
	for e: float in [-1.0, 1.0]:
		b.wall(Vector3(e * AISLE, 0, -38), Vector3(e * AISLE, 0, -52.5), 18.0, 1.0, [{ "s": 7.2, "w": 2.6, "h": 9.0, "y": 5.0, "glass": GLASS_AMBER }] if e < 0.0 else [{ "s": 3.0, "w": 2.0, "h": 3.4 }, { "s": 9.0, "w": 2.6, "h": 9.0, "y": 5.0, "glass": GLASS_AMBER }])
		b.wall(Vector3(e * NAVE, 9.2, -38.3), Vector3(e * 12, 9.2, -38.3), 8.8, 0.8)
		b.pillar(Vector3(e * 5.5, 0, -39.5), 18.0, 0.95)
		b.pillar(Vector3(e * 5.5, 0, -51), 18.0, 0.95)
		b.rib(Vector3(e * 5.5, 13, -39.5), Vector3(e * 5.5, 13, -51), 4.6, 0.6)
	var tall: Array = []
	for i in 3:
		tall.append({ "s": 6.0 + i * 5.5, "w": 2.6, "h": 10.5, "y": 4.2, "glass": GLASS_BLUE if i != 1 else GLASS_AMBER })
	b.wall(Vector3(-11.5, 0, -52), Vector3(11.5, 0, -52), 18.0, 1.0, tall)
	b.rib(Vector3(-5.5, 13, -39.5), Vector3(5.5, 13, -39.5), 4.6, 0.6)
	b.rib(Vector3(-5.5, 13, -51), Vector3(5.5, 13, -51), 4.6, 0.6)
	b.floor_with_hole(-12, 12, -52.5, -38, 18.5, Rect2(-4.6, -49.9, 9.2, 9.2), "stone", 2.4)
	# tambour octogonal et coupole
	var c := Vector3(0, 0, -45.3)
	for i in 8:
		var a := TAU * (i + 0.5) / 8
		var p0 := c + Vector3(cos(a - PI / 8), 0, sin(a - PI / 8)) * 5.7 + Vector3(0, 18.4, 0)
		var p1 := c + Vector3(cos(a + PI / 8), 0, sin(a + PI / 8)) * 5.7 + Vector3(0, 18.4, 0)
		b.wall(p0, p1, 6.4, 0.7, [{ "s": p0.distance_to(p1) / 2, "w": 1.5, "h": 4.2, "y": 1.1, "glass": GLASS_BLUE }], "stone", false)
		b.rib(p0 + Vector3(0, 5.8, 0), c + Vector3(0, 31, 0), 1.2, 0.3)
	b.shape("cone", c + Vector3(0, 28.4, 0), Vector3(12.6, 7.4, 12.6), "roof", Vector3(0, PI / 8, 0))
	b.shape("prism", c + Vector3(0, 32.6, 0), Vector3(1.6, 1.8, 1.6), "stone")
	b.shape("cone", c + Vector3(0, 35.6, 0), Vector3(1.7, 4.4, 1.7), "roof")


func _furniture(b: InteriorBuilder) -> void:
	for i in 8:
		for e: float in [-1.0, 1.0]:
			if i == 5 and e > 0.0: # un banc renversé
				b.box(Vector3(2.8, 0.4, -29.5), Vector3(2.6, 0.5, 0.9), "wood", false, Vector3(0.6, 0.5, 0))
				b.collide(Vector3(2.8, 0.55, -29.5), Vector3(2.6, 1.1, 1.3))
				continue
			var z := -11.5 - i * 3.0
			b.box(Vector3(e * 2.75, 0.48, z), Vector3(2.9, 0.12, 0.62), "wood", false)
			b.collide(Vector3(e * 2.75, 0.55, z + 0.05), Vector3(2.9, 1.1, 0.8))
			b.box(Vector3(e * 2.75, 0.85, z + 0.34), Vector3(2.9, 0.75, 0.1), "wood", false)
			for x: float in [-1.35, 1.35]:
				b.box(Vector3(e * 2.75 + x, 0.45, z + 0.1), Vector3(0.12, 0.95, 0.7), "wood", false)
	b.box(Vector3(0, 0.02, -24), Vector3(1.7, 0.06, 28), "cloth", false)
	b.floor_rect(-5, 5, -51.4, -47.6, 0.36, "trim", 1.3)
	b.box(Vector3(0, 0.95, -49.6), Vector3(3.4, 1.15, 1.3), "trim")
	b.box(Vector3(0, 1.58, -49.6), Vector3(3.8, 0.16, 1.6), "stone", false)
	for x: float in [-1.4, -0.9, 0.9, 1.4]:
		b.fire(Vector3(x, 1.72, -49.6), 0.22)
	for e: float in [-1.0, 1.0]:
		b.brazier(Vector3(e * 4.2, 0, -41.5), 1.0, &"brasero_g" if e < 0.0 else &"brasero_d")
		b.brazier(Vector3(e * 3.8, 0, -8.8), 0.9)
		for i in 5:
			b.banner(Vector3(e * 4.2, 8.3, -14.2 - i * 6.0), 4.2, 1.1, -e * PI / 2, Color(0.12, 0.2, 0.42) if i % 2 else InteriorBuilder.COLORS["cloth"])
	# neige soufflée par le portail
	for i in 9:
		b.shape("rock", Vector3(b.rng.randf_range(-4, 4), 0.02, b.rng.randf_range(-6.5, -1.6)), Vector3(2.4, 0.4, 2.0), "snow", Vector3(0, i, 0))
	b.rubble(Vector3(-8.5, 0, -34), 2.0, 26)
	# la rosace qui se réveille, et la porte de la sacristie
	b.light(Vector3(0, 12, -4), Color(1.0, 0.72, 0.4), 0.8, 26.0, &"lumiere_rosace")
	b.light(Vector3(0, 21, -45.3), Color(0.55, 0.72, 1.0), 2.6, 17.0, &"lumiere_coupole")
	b.mover(&"porte_sacristie", Vector3(11.5, 1.7, -41), Vector3(2.0, 3.4, 0.7).rotated(Vector3.UP, PI / 2).abs(), "wood")


func anchors() -> Array[Dictionary]:
	var warm := Color(1.0, 0.72, 0.32)
	var cold := Color(0.5, 0.78, 1.0)
	return [
		{ "id": "journal_chantre", "pos": Vector3(2.6, 0, -37), "yaw": 0.3, "label": "Lire le journal du chantre", "look": "book", "accent": warm },
		{ "id": "partition_nord", "pos": Vector3(-9.6, 0, -23), "yaw": PI / 2, "label": "Prendre le fragment de partition", "look": "scroll", "accent": warm },
		{ "id": "partition_sud", "pos": Vector3(9.6, 0, -29), "yaw": -PI / 2, "label": "Prendre le fragment de partition", "look": "scroll", "accent": warm },
		{ "id": "partition_tribune", "pos": Vector3(2.6, 8, -3), "label": "Prendre le fragment de partition", "look": "scroll", "accent": warm },
		{ "id": "cloche_aube", "pos": Vector3(-8.2, 0, -43), "yaw": 0.9, "label": "Sonner la cloche dorée", "look": "bell", "accent": Color(1.0, 0.75, 0.25), "note": 523.0 },
		{ "id": "cloche_neige", "pos": Vector3(-8.2, 0, -48), "yaw": 0.6, "label": "Sonner la cloche blanche", "look": "bell", "accent": Color(0.85, 0.92, 1.0), "note": 392.0 },
		{ "id": "cloche_nuit", "pos": Vector3(8.2, 0, -48), "yaw": -0.6, "label": "Sonner la cloche bleue", "look": "bell", "accent": Color(0.25, 0.45, 1.0), "note": 261.6 },
		{ "id": "cloche_sang", "pos": Vector3(8.2, 0, -44.6), "yaw": -0.9, "label": "Sonner la cloche rouge", "look": "bell", "accent": Color(1.0, 0.22, 0.16), "note": 329.6 },
		{ "id": "lutrin_choeur", "pos": Vector3(0, 0, -44.5), "label": "Chanter la dernière mesure", "look": "lectern", "accent": cold },
	]


func apply(room: InteriorBase, state: QuestData.State, step: int, choice: StringName, animated: bool) -> void:
	var rose := room.piece(&"lumiere_rosace") as OmniLight3D
	var dome := room.piece(&"lumiere_coupole") as OmniLight3D
	var energy := 0.8 + step * 1.6
	if state == QuestData.State.ABANDONED:
		energy = 0.3
	rose.light_energy = energy
	rose.light_color = Color(0.5, 0.7, 1.0) if choice == &"silence" else Color(1.0, 0.72, 0.4)
	dome.light_energy = 2.6 if state != QuestData.State.RESOLVED else (1.4 if choice == &"silence" else 5.0)
	if state == QuestData.State.RESOLVED:
		room.move_to(&"porte_sacristie", Vector3(11.5, -1.9, -41), animated)
