extends InteriorPlan
## Cité des Laves : pont-levis au-dessus du fossé de lave, remparts, quartier des forges, donjon d'obsidienne.

const BED := -7.0
const TOP := 6.0
const GLOW := Color(1.0, 0.45, 0.12)


func spawn() -> Dictionary:
	return { "pos": Vector3(0, 0.1, 2), "yaw": 0.0 }


func exit_position() -> Vector3:
	return Vector3(0, 1.5, 6)


func bounds() -> AABB:
	return AABB(Vector3(-32, -12, -76), Vector3(64, 70, 78))


func sky() -> StringName:
	return &"cendre"


func mood() -> Dictionary:
	return { "sky": Color(0.16, 0.13, 0.13), "ambient": Color(0.55, 0.42, 0.38), "ambient_energy": 0.7, "fog": Color(0.27, 0.17, 0.13), "fog_density": 0.009, "sun": Color.WHITE, "sun_energy": 0.35, "exposure": 1.25 }


func ghosts() -> Array[Dictionary]:
	return [
		{ "kind": "braises", "route": [Vector3(1, 0.1, -23), Vector3(2, 0.1, -36)] },
		{ "kind": "braises", "route": [Vector3(-10, 0.1, -36), Vector3(-2, 0.1, -40)] },
		{ "kind": "braises", "route": [Vector3(-6, TOP + 0.1, -57), Vector3(6, TOP + 0.1, -57)] },
	]


func build(b: InteriorBuilder) -> void:
	b.tint = "basalt"
	b.lava(Vector3(0, BED, -34), Vector2(66, 84))
	b.floor_rect(-9, 9, 0, 8, 0.0, "basalt", 1.8)
	b.box(Vector3(0, BED / 2, 4), Vector3(17.6, -BED, 7.6), "basalt")
	b.rocks(Vector3(-9, BED, -0.4), Vector3(-2.6, BED, -0.4), 7, 3.0, "basalt", false)
	b.rocks(Vector3(2.6, BED, -0.4), Vector3(9, BED, -0.4), 7, 3.0, "basalt", false)
	_bridge(b)
	# plateau
	b.floor_rect(-26, 26, -74, -13, 0.0, "basalt", 2.0)
	for e: float in [-1.0, 1.0]:
		for i in 24:
			var z := -13.5 - i * 2.5
			var h := b.rng.randf_range(6.4, 7.6)
			b.shape("prism", Vector3(e * (26.6 + b.rng.randf() * 0.8), BED + h / 2 - 0.4, z), Vector3(2.9, h, 2.9), "basalt")
			b.shape("prism", Vector3(e * (28.6 + b.rng.randf()), BED + h * 0.2, z + 1), Vector3(2.4, h * 0.5, 2.4), "obsidian")
		for i in 10:
			b.shape("prism", Vector3(e * (4 + i * 2.5), BED + 3.2, -12.6), Vector3(2.9, 7.2 + 0.3 * (i % 3), 2.9), "basalt")
		Kit.lavafall(b, Vector3(e * 11, -0.3, -10.9), 7.0, 2.6)
		Kit.lavafall(b, Vector3(e * 30.2, -0.6, -30), 7.0, 3.0, e * PI / 2)
		Kit.rampart(b, Vector3(e * 25, 0, -15), Vector3(e * 25, 0, -72), 6.5, 1.8)
		Kit.tower(b, Vector3(e * 25, 0, -15), 5.0, 9.5, { "fire": true, "smoke": true })
		Kit.tower(b, Vector3(e * 25, 0, -44), 4.6, 9.0, { "fire": true })
		Kit.tower(b, Vector3(e * 5.2, 0, -14.6), 4.0, 10.5, { "glow": GLOW, "fire": true })
		b.torch(Vector3(e * 3.0, 3.0, -13.0), Vector3(0, 0, 1))
	Kit.rampart(b, Vector3(-25, 0, -15), Vector3(25, 0, -15), 6.5, 1.8, [{ "s": 25.0, "w": 4.4, "h": 4.6 }])
	_gate_walk(b)
	b.wall(Vector3(-25, 0, -73), Vector3(25, 0, -73), 6.5, 1.6)
	# quartier des forges
	for q: Array in [[-17, -27, 0.4], [-17, -40, 0.0], [17, -32, -0.6]]:
		_furnace(b, Vector3(q[0], 0, q[1]), q[2])
	Kit.house(b, Vector3(11.5, 0, -24), -0.2, 7.0, 5.0, { "roof": "thatch", "glow": GLOW, "smoke": true })
	Kit.house(b, Vector3(19.6, 0, -42.5), -1.3, 6.6, 5.0, { "roof": "wood", "glow": GLOW })
	Kit.house(b, Vector3(-8.5, 0, -27.5), 0.3, 6.4, 4.8, { "roof": "wood", "glow": GLOW, "storeys": 1 })
	Kit.house(b, Vector3(11, 0, -47), -0.5, 6.4, 4.8, { "roof": "thatch", "glow": GLOW })
	for q: Vector3 in [Vector3(4, 0, -20), Vector3(-4, 0, -34), Vector3(5, 0, -40), Vector3(-6.4, 0, -46)]:
		b.brazier(q, 1.1)
	for q: Vector3 in [Vector3(-13, 0, -22), Vector3(-12, 0, -21), Vector3(15.6, 0, -37.6), Vector3(-12.4, 0, -33.5)]:
		b.crate(q)
	Kit.cart(b, Vector3(3.6, 0, -29.5), 1.1)
	for i in 14: # fissures rougeoyantes dans les dalles
		var p := Vector3(b.rng.randf_range(-20, 20), 0.02, b.rng.randf_range(-46, -19))
		b.lava_vein(p, p + Vector3(b.rng.randf_range(-2, 2), 0.0, b.rng.randf_range(-2, 2)), 0.1)
	_keep(b)
	# volcans au loin
	Kit.mountain(b, Vector3(-52, BED, -86), 30, 34, "basalt", false)
	b.fire(Vector3(-52, 34, -86), 7.0, Color(1.0, 0.3, 0.06), &"", true)
	for i in 6:
		b.lava_vein(Vector3(-50 + i * 1.6, 31 - i * 5.0, -76 + i * 2.5), Vector3(-48.6 + i * 1.7, 26 - i * 5.0, -73 + i * 2.5), 1.4)
	Kit.mountain(b, Vector3(20, BED, -104), 34, 24, "basalt", false)
	for e: float in [-1.0, 1.0]:
		b.light(Vector3(e * 15, BED + 3, -4), GLOW, 9.0, 24.0)
		b.light(Vector3(e * 30, BED + 3, -34), GLOW, 9.0, 24.0)


func _bridge(b: InteriorBuilder) -> void:
	b.collide(Vector3(0, -0.2, -6.6), Vector3(4.6, 0.4, 13.6))
	for i in 34:
		b.box(Vector3(b.rng.randf_range(-0.05, 0.05), -0.08, 0.0 - i * 0.4), Vector3(4.6 + b.rng.randf_range(-0.2, 0.2), 0.16, 0.36), "wood", false, Vector3(0, b.rng.randf_range(-0.02, 0.02), 0))
	for e: float in [-1.0, 1.0]:
		b.beam(Vector3(e * 2.0, -0.3, 0.2), Vector3(e * 2.0, -0.3, -13.4), 0.34)
		b.beam(Vector3(e * 2.25, 1.05, 0), Vector3(e * 2.25, 1.05, -12.6), 0.13)
		for i in 7:
			b.beam(Vector3(e * 2.25, 0, -i * 2.1), Vector3(e * 2.25, 1.1, -i * 2.1), 0.15)
		b.collide(Vector3(e * 2.3, 0.6, -6.3), Vector3(0.14, 1.2, 12.6))
		Kit.chain(b, Vector3(e * 3.0, 6.0, -12.6), Vector3(e * 2.2, 0.3, -1.0), 0.14, 0.4)
		b.brazier(Vector3(e * 3.4, 0, 1.2), 1.1)
		for z: float in [-4.4, -8.8]:
			b.beam(Vector3(e * 2.0, -0.4, z), Vector3(e * 0.4, BED, z), 0.3)


## Chemin de ronde au-dessus de la porte : la vanne secondaire y domine le pont de lave.
func _gate_walk(b: InteriorBuilder) -> void:
	b.floor_rect(-9, 9, -20, -15.9, 5.4, "basalt", 1.4)
	for x: float in [-8.4, -3.4, 3.4, 8.4]:
		b.box(Vector3(x, 2.4, -19.4), Vector3(0.9, 5.0, 0.9), "stone")
	b.rib(Vector3(-3.4, 3.4, -19.4), Vector3(3.4, 3.4, -19.4), 1.6, 0.6)
	b.stairs(Vector3(-17.4, 0, -18.4), Vector3(-9, 5.4, -18.4), 2.4, "basalt", true)
	b.balustrade(Vector3(-9, 5.4, -19.9), Vector3(9, 5.4, -19.9))
	b.collide(Vector3(9, 6, -18), Vector3(0.2, 1.2, 4))
	b.beam(Vector3(-2.6, 5.9, -16.2), Vector3(2.6, 5.9, -16.2), 0.4, "gold")
	b.beam(Vector3(2.4, 5.9, -16.2), Vector3(2.4, 9.4, -16.2), 0.3, "gold")


func _furnace(b: InteriorBuilder, p: Vector3, yaw: float) -> void:
	var t := Basis(Vector3.UP, yaw)
	b.box(p + Vector3(0, 1.8, 0), Vector3(5.0, 3.6, 4.4), "stone", true, Vector3(0, yaw, 0))
	b.box(p + Vector3(0, 0.4, 0), Vector3(5.6, 0.9, 5.0), "trim", false, Vector3(0, yaw, 0))
	b.shape("spire", p + Vector3(0, 4.7, 0), Vector3(4.8, 2.6, 4.2), "stone", Vector3(0, yaw, 0))
	b.box(p + Vector3(0, 7.2, 0), Vector3(1.9, 7.4, 1.9), "stone", false, Vector3(0, yaw, 0))
	for y: float in [5.6, 7.6, 9.6]:
		b.box(p + Vector3(0, y, 0), Vector3(2.15, 0.22, 2.15), "iron", false, Vector3(0, yaw, 0))
	b.box(p + Vector3(0, 11.0, 0), Vector3(2.4, 0.5, 2.4), "trim", false, Vector3(0, yaw, 0))
	var m := t * Vector3(0, 0, 2.25)
	b._glow("box", Transform3D(t.scaled_local(Vector3(1.9, 1.7, 0.1)), p + m + Vector3(0, 1.1, 0)), Color(1.0, 0.36, 0.06))
	b.rib(p + m + t * Vector3(-1.15, 1.5, 0.1), p + m + t * Vector3(1.15, 1.5, 0.1), 1.0, 0.36, "trim")
	b.light(p + m * 1.7 + Vector3(0, 1.4, 0), GLOW, 5.0, 11.0)
	b.box(p + t * Vector3(2.2, 0.45, 3.9), Vector3(0.7, 0.9, 0.7), "wood", true, Vector3(0, yaw, 0))
	b.box(p + t * Vector3(2.2, 1.05, 3.9), Vector3(1.4, 0.34, 0.5), "iron", false, Vector3(0, yaw, 0))
	Kit.smoke(b, p + Vector3(0, 11.6, 0), 1.5, 0.14)


## Rocher et donjon d'obsidienne.
func _keep(b: InteriorBuilder) -> void:
	b.floor_rect(-17, 17, -72, -53, TOP, "obsidian", 1.8)
	b.box(Vector3(0, TOP / 2 - 0.3, -62.5), Vector3(33.6, TOP - 0.6, 18.8), "obsidian")
	b.rocks(Vector3(-17, 0, -53), Vector3(-3.4, 0, -53), 5.4, 3.4, "obsidian", false)
	b.rocks(Vector3(3.4, 0, -53), Vector3(17, 0, -53), 5.4, 3.4, "obsidian", false)
	b.stairs(Vector3(0, 0, -43.4), Vector3(0, TOP, -53.1), 4.4, "basalt", false)
	b.crenels(Vector3(-17, TOP, -53.5), Vector3(-2.8, TOP, -53.5), 0.7)
	b.crenels(Vector3(2.8, TOP, -53.5), Vector3(17, TOP, -53.5), 0.7)
	for e: float in [-1.0, 1.0]:
		b.crenels(Vector3(e * 16.7, TOP, -53.5), Vector3(e * 16.7, TOP, -72), 0.7)
		Kit.turret(b, Vector3(e * 9.5, TOP, -61.5), 2.0, 14, 7, "obsidian", "obsidian", GLOW)
		Kit.turret(b, Vector3(e * 13.5, TOP, -68), 1.6, 9, 5, "obsidian", "obsidian", GLOW)
		Kit.turret(b, Vector3(e * 4.6, TOP + 14, -64), 1.1, 12, 6, "obsidian", "obsidian", GLOW)
		b.beam(Vector3(e * 13.5, TOP + 7, -64), Vector3(e * 6, TOP + 13, -64), 0.9, "obsidian")
		b.brazier(Vector3(e * 3.6, TOP, -59.4), 1.3)
	b.box(Vector3(0, TOP + 7.5, -65.5), Vector3(16, 15, 9), "obsidian")
	b.box(Vector3(0, TOP + 21, -65.5), Vector3(8.4, 13, 7), "obsidian", false)
	b.shape("spire", Vector3(0, TOP + 31.5, -65.5), Vector3(7.4, 9, 6.6), "obsidian")
	for i in 9:
		b.box(Vector3(-8 + i * 2, TOP + 7.4, -60.8), Vector3(0.6, 15.4, 0.7), "obsidian", false)
		if i < 8 and i != 3 and i != 4:
			b._glow("box", Transform3D(Basis().scaled(Vector3(0.6, 3.4, 0.1)), Vector3(-7 + i * 2, TOP + 8.4, -60.95)), GLOW)
	for x: float in [-2.2, 0.0, 2.2]:
		b._glow("box", Transform3D(Basis().scaled(Vector3(0.8, 5.0, 0.1)), Vector3(x, TOP + 21, -61.95)), GLOW)
	b._glow("box", Transform3D(Basis().scaled(Vector3(3.0, 5.2, 0.1)), Vector3(0, TOP + 2.6, -60.92)), Color(1.0, 0.3, 0.05))
	for i in 6:
		b.box(Vector3(-1.25 + i * 0.5, TOP + 2.6, -60.8), Vector3(0.12, 5.2, 0.16), "iron", false)
	b.rib(Vector3(-2.0, TOP + 4.0, -60.6), Vector3(2.0, TOP + 4.0, -60.6), 2.8, 0.7, "obsidian")
	b.light(Vector3(0, TOP + 3, -58), GLOW, 5.0, 14.0)


func anchors() -> Array[Dictionary]:
	return [
		{ "id": "vanne_secondaire", "quest": "q07_cooled_heart", "pos": Vector3(0, 5.4, -17.0), "yaw": PI, "label": "Tourner la vanne secondaire", "look": "valve", "accent": GLOW },
	]
