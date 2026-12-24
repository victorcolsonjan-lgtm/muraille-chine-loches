extends InteriorPlan
## Mines : galerie d'entrée, balcon, rails du bas autour du puits central, chevalement, wagonnets, galerie effondrée.

const LOW := -6.0


func spawn() -> Dictionary:
	return { "pos": Vector3(0, 0.1, -1.5), "yaw": 0.0 }


func exit_position() -> Vector3:
	return Vector3(0, 1.5, 0.5)


func bounds() -> AABB:
	return AABB(Vector3(-20, -14, -58), Vector3(40, 26, 57))


func sky() -> StringName:
	return &"grotte"


func mood() -> Dictionary:
	return { "sky": Color(0.02, 0.022, 0.028), "ambient": Color(0.34, 0.38, 0.46), "ambient_energy": 0.8, "fog": Color(0.12, 0.13, 0.15), "fog_density": 0.012, "volumetric": 0.012, "exposure": 1.4 }


func ghosts() -> Array[Dictionary]:
	return [
		{ "kind": "mineur", "route": [Vector3(-10, LOW + 0.1, -32), Vector3(-6, LOW + 0.1, -44)] },
		{ "kind": "mineur", "route": [Vector3(11, LOW + 0.1, -26), Vector3(12, LOW + 0.1, -38)] },
		{ "kind": "mineur", "route": [Vector3(2, LOW + 0.1, -46), Vector3(10, LOW + 0.1, -46)] },
	]


func build(b: InteriorBuilder) -> void:
	b.tint = "rock"
	# galerie d'entrée étayée
	b.floor_rect(-5, 5, -12, 0, 0.0, "rock", 1.6)
	for e: float in [-1.0, 1.0]:
		b.wall(Vector3(e * 5, 0, 0), Vector3(e * 5, 0, -12), 6.0, 1.0, [], "rock")
		b.rocks(Vector3(e * 4.7, 0, -1), Vector3(e * 4.7, 0, -11.5), 5.0, 2.0, "rock", false)
	b.box(Vector3(0, 6.2, -6), Vector3(11, 0.8, 12.4), "rock")
	for z: float in [-1.2, -4.6, -8.0, -11.4]:
		_prop(b, Vector3(0, 0, z), 7.6, 5.2)
	Kit.rails(b, [Vector3(-1.6, 0, 0), Vector3(-1.6, 0, -13.4)])
	Kit.wagon(b, Vector3(-1.6, 0, -10.2), 0.0, "gold")
	Kit.lamp(b, Vector3(4.0, 0, -8.6), -PI / 2, 2.8)
	# balcon supérieur, puis descente à gauche
	b.floor_rect(-18, 18, -20, -12, 0.0, "rock", 1.8)
	b.box(Vector3(0, LOW / 2 - 0.3, -16), Vector3(36, -LOW - 0.6, 7.9), "rock")
	b.balustrade(Vector3(-13.6, 0, -19.8), Vector3(-2.0, 0, -19.8), "wood")
	b.balustrade(Vector3(2.0, 0, -19.8), Vector3(18, 0, -19.8), "wood")
	b.floor_rect(-18, 18, -54, -20, LOW, "rock", 1.9)
	b.stairs(Vector3(-15.8, LOW, -29.4), Vector3(-15.8, 0, -20), 3.6, "wood", true)
	# cavité
	for e: float in [-1.0, 1.0]:
		b.wall(Vector3(e * 18.4, LOW, -12), Vector3(e * 18.4, LOW, -54), 18, 1.4, [], "rock", false)
		b.rocks(Vector3(e * 17.8, LOW, -21 if e > 0.0 else -31), Vector3(e * 17.8, LOW, -53), 16, 4.2, "rock", false)
		b.wall(Vector3(e * 5, 0, -12), Vector3(e * 18.4, 0, -12), 12, 1.2, [], "rock", false)
		b.rocks(Vector3(e * 6.4, 0, -12.6), Vector3(e * 17, 0, -12.6), 10, 3.4, "rock", false)
	b.wall(Vector3(-5, 6, -12), Vector3(5, 6, -12), 6, 1.2, [], "rock", false)
	b.wall(Vector3(-18, LOW, -54), Vector3(18, LOW, -54), 18, 1.4, [], "rock", false)
	b.rocks(Vector3(-17, LOW, -53.4), Vector3(-7.4, LOW, -53.4), 16, 4.2, "rock", false)
	b.rocks(Vector3(-0.6, LOW, -53.4), Vector3(17, LOW, -53.4), 16, 4.2, "rock", false)
	b.floor_rect(-19, 19, -55, -12, 12.8, "rock", 4.0, 0.9)
	for i in 26:
		var h := b.rng.randf_range(1.5, 5)
		b.shape("cone", Vector3(b.rng.randf_range(-16, 16), 12 - h / 2, b.rng.randf_range(-52, -15)), Vector3(1.6, h, 1.6), "rock", Vector3(PI, 0, 0))
	_shaft(b)
	# passerelle de bois au-dessus du rail
	b.floor_rect(-1.4, 1.4, -34, -20, 0.0, "wood", 0.7, 0.2)
	b.floor_rect(-1.4, 17, -36.4, -34, 0.0, "wood", 0.8, 0.2)
	for e: float in [-1.0, 1.0]:
		for z: float in [-22.0, -27.0, -32.0]:
			b.beam(Vector3(e * 1.3, LOW, z), Vector3(e * 1.3, 1.1, z), 0.24, "wood", true)
			b.beam(Vector3(-e * 1.3, LOW + 0.6, z), Vector3(e * 1.3, -0.4, z), 0.15)
		b.beam(Vector3(e * 1.35, 1.05, -20), Vector3(e * 1.35, 1.05, -34), 0.12)
		b.collide(Vector3(e * 1.4, 0.6, -27.0 if e < 0.0 else -27.0), Vector3(0.12, 1.2, 13.6))
	b.balustrade(Vector3(1.4, 0, -34), Vector3(17, 0, -34), "wood")
	b.balustrade(Vector3(-1.4, 0, -36.4), Vector3(17, 0, -36.4), "wood")
	b.collide(Vector3(-1.4, 0.6, -35.2), Vector3(0.14, 1.2, 2.6))
	for x: float in [5.0, 10.0, 15.0]:
		b.beam(Vector3(x, LOW, -34.1), Vector3(x, 0, -34.1), 0.24, "wood", true)
		b.beam(Vector3(x, LOW, -36.3), Vector3(x, 0, -36.3), 0.24, "wood", true)
	# rail inférieur : il contourne le puits
	Kit.rails(b, [Vector3(-13, LOW, -30.5), Vector3(-9, LOW, -36), Vector3(-6, LOW, -43), Vector3(2, LOW, -48.4), Vector3(9, LOW, -45), Vector3(12.6, LOW, -38), Vector3(11.4, LOW, -29), Vector3(7, LOW, -23.6)])
	Kit.wagon(b, Vector3(-9, LOW, -36), 0.6, "gold")
	Kit.wagon(b, Vector3(12.6, LOW, -38), 0.2, "gold")
	Kit.wagon(b, Vector3(2, LOW, -48.4), PI / 2, "rock")
	for q: Array in [[-13.4, -38.0], [15.0, -44.0], [14.4, -24.0], [-3.4, -23.0], [6.4, -51.0]]:
		Kit.lamp(b, Vector3(q[0], LOW, q[1]), b.rng.randf() * 6, 2.8)
	for q: Array in [[-15.5, -48.0, 1.7], [15.8, -31.5, 1.5], [6.0, -22.0, 1.1], [-12.0, -51.0, 1.3]]:
		b.crystals(Vector3(q[0], LOW, q[1]), q[2], Color(0.32, 0.95, 0.75))
	for q: Vector3 in [Vector3(-8, LOW, -24), Vector3(-6.8, LOW, -23.4), Vector3(14, LOW, -50), Vector3(12, 0, -15), Vector3(13.2, 0, -14.6)]:
		b.crate(q)
	b.barrel(Vector3(-9.5, 0, -14.6))
	b.brazier(Vector3(8, 0, -15), 1.1)
	b.brazier(Vector3(-8, LOW, -27), 1.1)
	b.brazier(Vector3(8.2, LOW, -40.4), 1.0)
	_lost_gallery(b)


func _prop(b: InteriorBuilder, p: Vector3, w: float, h: float) -> void:
	for e: float in [-1.0, 1.0]:
		b.beam(p + Vector3(e * w / 2, 0, 0), p + Vector3(e * (w / 2 - 0.3), h, 0), 0.42, "wood", true)
		b.beam(p + Vector3(e * (w / 2 - 0.2), h * 0.66, 0), p + Vector3(e * (w / 2 - 1.5), h, 0), 0.24)
	b.beam(p + Vector3(-w / 2 - 0.3, h + 0.15, 0), p + Vector3(w / 2 + 0.3, h + 0.15, 0), 0.46)


## Puits central et son chevalement.
func _shaft(b: InteriorBuilder) -> void:
	var c := Vector3(4, LOW, -30)
	b.shape("prism", c + Vector3(0, 0.03, 0), Vector3(5.2, 0.1, 5.2), "trim")
	b.shape("prism", c + Vector3(0, 0.07, 0), Vector3(4.2, 0.1, 4.2), "dark")
	b.light(c + Vector3(0, 0.6, 0), Color(0.3, 1.0, 0.75), 2.2, 9.0)
	b.collide(c + Vector3(0, 0.6, 0), Vector3(4.4, 1.2, 4.4))
	for i in 12:
		var a := i * TAU / 12
		b.box(c + Vector3(cos(a), 0, sin(a)) * 2.4 + Vector3(0, 0.45, 0), Vector3(1.2, 0.9, 0.5), "stone", false, Vector3(0, -a + PI / 2, 0))
	for x: float in [-2.6, 2.6]:
		for z: float in [-2.6, 2.6]:
			b.beam(c + Vector3(x, 0, z), c + Vector3(x * 0.36, 11, z * 0.36), 0.36)
	for y: float in [3.0, 6.0, 8.8]:
		var r := lerpf(2.6, 0.94, y / 11.0)
		for k in 4:
			var p := Vector3(r, y, r).rotated(Vector3.UP, k * PI / 2)
			var q := Vector3(r, y, r).rotated(Vector3.UP, (k + 1) * PI / 2)
			b.beam(c + p, c + q, 0.22)
			b.beam(c + p, c + q * Vector3(0.8, 1, 0.8) + Vector3(0, 2.4, 0), 0.15)
	b.shape("prism", c + Vector3(0, 11.2, 0), Vector3(2.2, 0.3, 2.2), "iron", Vector3(PI / 2, 0, 0))
	Kit.chain(b, c + Vector3(1.0, 11.0, 0), c + Vector3(0.6, 0.4, 0), 0.14)
	Kit.cage(b, c + Vector3(-0.8, 10.4, 0), 4.5, 1.6)


func _lost_gallery(b: InteriorBuilder) -> void:
	b.rib(Vector3(-7.0, LOW + 2.4, -52.6), Vector3(-1.0, LOW + 2.4, -52.6), 2.6, 0.7, "stone")
	for e: float in [-1.0, 1.0]:
		b.box(Vector3(-4 + e * 3.0, LOW + 1.3, -52.7), Vector3(0.9, 2.6, 1.0), "stone")
	b.box(Vector3(-4, LOW + 2.4, -53.2), Vector3(6, 4.8, 0.3), "dark", false)
	b.rubble(Vector3(-4, LOW + 0.4, -52.0), 2.4, 40, "rock")
	for i in 5:
		b.shape("rock", Vector3(-6 + i, LOW + 0.9, -52.6), Vector3(1.9, 2.0, 1.4), "rock", Vector3(i, i, 0))
	b.beam(Vector3(-6.2, LOW + 0.2, -51.0), Vector3(-2.6, LOW + 2.8, -52.4), 0.36)
	b.light(Vector3(-4, LOW + 2.4, -51.0), Color(0.3, 1.0, 0.75), 2.4, 8.0, &"lueur_galerie")


func anchors() -> Array[Dictionary]:
	var echo := Color(0.35, 1.0, 0.75)
	return [
		{ "id": "grum", "pos": Vector3(2.6, 0, -6.0), "yaw": 0.2, "label": "Parler à Grum", "look": "being", "kind": "scribe", "accent": echo },
		{ "id": "puits", "pos": Vector3(4, LOW, -26.0), "label": "Écouter le puits", "look": "marker", "accent": echo },
		{ "id": "eclat_a", "pos": Vector3(-11.2, LOW, -36.2), "label": "Prendre l'éclat résonnant", "look": "part", "accent": echo },
		{ "id": "eclat_b", "pos": Vector3(14.6, LOW, -38.6), "label": "Prendre l'éclat résonnant", "look": "part", "accent": echo },
		{ "id": "eclat_c", "pos": Vector3(3.6, LOW, -50.6), "label": "Prendre l'éclat résonnant", "look": "part", "accent": echo },
		{ "id": "galerie", "pos": Vector3(-4, LOW, -48.6), "yaw": 0.0, "label": "Parler à la galerie effondrée", "look": "lectern", "accent": echo },
	]


func apply(room: InteriorBase, _state: QuestData.State, _step: int, choice: StringName, _animated: bool) -> void:
	var glow := room.piece(&"lueur_galerie") as OmniLight3D
	glow.light_energy = 0.0 if choice == &"sceller_galerie" else (4.5 if choice == &"liberer" else 2.4)
	glow.light_color = Color(1.0, 0.85, 0.6) if choice == &"liberer" else Color(0.3, 1.0, 0.75)
