extends InteriorPlan
## Île du Port : bourg aux tuiles rouges, église, quais des dirigeables. Reliée à la terre par un grand escalier de pierre.

const C := Vector3(0, 0, -26)
const RUNE := Color(0.35, 0.85, 1.0)
const WINDOW := Color(1.0, 0.72, 0.36)


func spawn() -> Dictionary:
	return { "pos": Vector3(0, 0.1, -2.6), "yaw": 0.0 }


func exit_position() -> Vector3:
	return Vector3(0, -4.5, 14)


func bounds() -> AABB:
	return AABB(Vector3(-40, -30, -52), Vector3(80, 90, 62))


func sky() -> StringName:
	return &"celeste"


func mood() -> Dictionary:
	return { "sky": Color(0.5, 0.42, 0.55), "ambient": Color(0.6, 0.5, 0.62), "ambient_energy": 0.6, "fog": Color(0.66, 0.5, 0.55), "fog_density": 0.0035, "sun": Color.WHITE, "sun_energy": 1.4, "exposure": 1.1 }


func ghosts() -> Array[Dictionary]:
	return [{ "kind": "ciel", "route": [Vector3(-14, 0.1, -20), Vector3(-15, 0.1, -34)] }, { "kind": "ciel", "route": [Vector3(10, 0.1, -42), Vector3(2, 0.1, -40)] }]


func build(b: InteriorBuilder) -> void:
	# escalier suspendu entre la falaise et l'île
	b.floor_rect(-3.4, 3.4, 12.4, 17, -6.0, "trim", 1.3)
	b.stairs(Vector3(0, -6, 12.4), Vector3(0, 0, 0.4), 5.4, "trim")
	b.floor_rect(-3.4, 3.4, -2.6, 0.4, 0.0, "trim", 1.3)
	for e: float in [-1.0, 1.0]:
		for i in 7:
			var z := 12.0 - i * 1.95
			var y := -6.0 + i * 0.98
			b.box(Vector3(e * 2.8, y + 0.5, z), Vector3(0.5, 1.6, 0.6), "trim", false)
			if i < 6:
				b.beam(Vector3(e * 2.8, y + 1.2, z), Vector3(e * 2.8, y + 2.18, z - 1.95), 0.24, "trim")
		b.collide(Vector3(e * 2.85, -2.2, 6.4), Vector3(0.3, 2.6, 13.4), Vector3(atan2(6.0, 12.0), 0, 0))
		b.brazier(Vector3(e * 2.9, 0, -1.6), 0.8)
		Kit.chain(b, Vector3(e * 3.4, -5, 13), Vector3(e * 6, -4, -4), 0.3, 3.0)
	b.box(Vector3(0, -9.4, 9.0), Vector3(3.6, 7.0, 3.0), "stone", false)
	Kit.island(b, C, 26.0)
	for i in 60: # place pavée
		var a := b.rng.randf() * TAU
		var r := sqrt(b.rng.randf()) * 9.0
		b.box(C + Vector3(cos(a) * r, 0.02, sin(a) * r), Vector3(1.3, 0.08, 1.0), "sand" if i % 3 else "trim", false, Vector3(0, a * 3, 0))
	for i in 22:
		b.box(Vector3(b.rng.randf_range(-1.4, 1.4), 0.02, -2 - i * 2.2), Vector3(1.6, 0.08, 1.2), "sand", false, Vector3(0, i, 0))
	b.tint = "sand"
	var o := { "roof": "tile", "glow": WINDOW }
	Kit.house(b, Vector3(-11, 0, -11.5), 0.5, 7.0, 5.2, o)
	Kit.house(b, Vector3(11.5, 0, -11), -0.4, 7.4, 5.4, o)
	Kit.house(b, Vector3(-19, 0, -26), 1.5, 7.0, 5.2, o)
	Kit.house(b, Vector3(-12.5, 0, -40), 2.5, 7.4, 5.4, o)
	Kit.house(b, Vector3(15, 0, -20.5), -1.2, 6.2, 5.0, { "roof": "tile", "glow": WINDOW, "storeys": 1 })
	Kit.house(b, Vector3(12.4, 0, -40.5), -2.6, 6.6, 5.0, o)
	_church(b, Vector3(-9.6, 0, -27.5))
	b.tint = "stone"
	# puits et arbres
	b.shape("prism", C + Vector3(2.6, 0.45, -1), Vector3(2.2, 0.9, 2.2), "trim")
	b.collide(C + Vector3(2.6, 0.5, -1), Vector3(2, 1, 2))
	for q: Array in [[-5, -8, 4.5], [6, -8.6, 5], [-20, -17, 5], [19, -30, 5.5], [-3, -44, 5], [5.6, -45.6, 4.6], [-16.6, -33, 4.4], [17.4, -34, 4.4]]:
		Kit.tree(b, Vector3(q[0], 0, q[1]), q[2])
	for q: Array in [[4, -14, -0.8], [-4, -20, 0.8], [6.2, -31, -0.6], [-4.4, -36, 0.9]]:
		Kit.lamp(b, Vector3(q[0], 0, q[1]), q[2])
	# parapet du bord, ouvert au nord, aux quais (est) et au pont (sud)
	for k in 8:
		if k in [0, 2, 4]:
			continue
		var a := k * PI / 4
		var r := 24.4 * cos(PI / 8)
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(cos(a), 0, -sin(a))
		var half := 24.4 * sin(PI / 8)
		b.wall(C + out * r - side * half, C + out * r + side * half, 1.2, 0.5, [], "stone", false)
	for e: float in [-1.0, 1.0]:
		b.wall(Vector3(e * 3.2, 0, -3.4), Vector3(e * 9.6, 0, -3.4), 1.2, 0.5, [], "stone", false)
		b.wall(Vector3(e * 4.6, 0, -48.6), Vector3(e * 9.6, 0, -48.6), 1.2, 0.5, [], "stone", false)
		b.wall(Vector3(22.6, 0, -26 + e * 3.4), Vector3(22.6, 0, -26 + e * 9.6), 1.2, 0.5, [], "stone", false)
	_docks(b)
	for i in 9: # îlots à la dérive
		var a := i * 0.7 + 0.3
		var r := 38.0 + (i % 3) * 9
		var s := b.rng.randf_range(2.0, 5.0)
		b.shape("rock", C + Vector3(cos(a) * r, -8 + (i % 4) * 5, sin(a) * r), Vector3(s, s * 1.7, s), "rock", Vector3(0, i, 0))
	for e: float in [-1.0, 1.0]:
		Kit.chain(b, C + Vector3(e * 20, -3, -10), C + Vector3(e * 26, -13, -88), 0.7, 14.0)


func _church(b: InteriorBuilder, p: Vector3) -> void:
	b.box(p + Vector3(0, 2.6, 0), Vector3(5.4, 5.2, 8.0), "stone")
	Kit.roof(b, Transform3D(Basis(Vector3.UP, PI / 2), p), 5.1, 8.0, 5.8, 3.4, "tile")
	b.put("wedge", Transform3D(Basis(Vector3.UP, PI / 2).scaled_local(Vector3(0.3, 3.4, 5.4)), p + Vector3(0, 6.8, 3.9)), "stone")
	for e: float in [-1.0, 1.0]:
		for i in 3:
			b._glow("box", Transform3D(Basis().scaled(Vector3(0.1, 2.0, 0.8)), p + Vector3(e * 2.74, 2.8, 2.4 - i * 2.4)), WINDOW)
			b.box(p + Vector3(e * 2.9, 2.0, 1.2 - i * 2.4 + 2.4), Vector3(0.6, 4.0, 0.6), "trim", false)
	b.box(p + Vector3(0, 1.3, 4.05), Vector3(1.6, 2.6, 0.2), "wood", false)
	b._glow("prism", Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled_local(Vector3(1.4, 0.1, 1.4)), p + Vector3(0, 5.2, 4.06)), WINDOW)
	Kit.tower(b, p + Vector3(0, 0, -5.2), 3.4, 11.5, { "spire": 6.0, "roof": "tile", "glow": WINDOW })


## Quais de bois vers l'est, treuil d'ancrage et dirigeable amarré.
func _docks(b: InteriorBuilder) -> void:
	b.floor_rect(21, 36, -28.4, -23.6, 0.0, "wood", 0.8, 0.24)
	b.floor_rect(31, 36, -38, -28.4, 0.0, "wood", 0.8, 0.24)
	for q: Array in [[24, -28.3], [24, -23.7], [30, -28.3], [30, -23.7], [35.8, -28.3], [35.8, -23.7], [31.2, -37.8], [35.8, -37.8]]:
		b.beam(Vector3(q[0], -5, q[1]), Vector3(q[0], 1.3, q[1]), 0.34, "wood", true)
		b.beam(Vector3(q[0], -5, q[1]), Vector3(q[0] - 4, -1, q[1]), 0.22)
	Kit.fence(b, Vector3(22.4, 0, -23.7), Vector3(35.8, 0, -23.7))
	Kit.fence(b, Vector3(22.4, 0, -28.3), Vector3(30.9, 0, -28.3))
	Kit.fence(b, Vector3(31.1, 0, -28.4), Vector3(31.1, 0, -37.8))
	Kit.fence(b, Vector3(35.9, 0, -23.7), Vector3(35.9, 0, -37.8))
	Kit.fence(b, Vector3(31.1, 0, -37.9), Vector3(35.9, 0, -37.9))
	Kit.lamp(b, Vector3(29.4, 0, -24.2), PI)
	Kit.lamp(b, Vector3(35.2, 0, -33), -PI / 2)
	b.crate(Vector3(25.4, 0, -27.5))
	b.crate(Vector3(26.6, 0, -27.4), 0.7)
	Kit.chain(b, Vector3(34, 0.6, -36.4), Vector3(44, -14, -60), 0.5, 3.0)
	# coque
	var s := Vector3(42, 0.6, -31)
	for i in 13:
		var t := (i - 6) / 6.0
		var w := 3.8 * sqrt(maxf(0.05, 1.0 - t * t * 0.92))
		b.box(s + Vector3(0, -0.6 + t * t * 0.9, t * 9), Vector3(w, 2.4 - t * t * 0.8, 1.6), "wood", false)
		b.box(s + Vector3(0, 0.75 + t * t * 0.9, t * 9), Vector3(w + 0.3, 0.2, 1.6), "gold" if i % 2 else "wood", false)
	b.box(s + Vector3(0, 1.8, 6.6), Vector3(2.6, 2.0, 3.0), "wood", false)
	b._glow("box", Transform3D(Basis().scaled(Vector3(1.6, 0.8, 0.1)), s + Vector3(0, 2.0, 5.06)), WINDOW)
	# enveloppe et cordages
	for i in 11:
		var t := (i - 5) / 5.0
		var r := 7.2 * sqrt(maxf(0.04, 1.0 - t * t * 0.97))
		b.shape("prism", s + Vector3(0, 10.5, t * 11), Vector3(r, 2.5, r), "sand" if i % 2 else "cloth", Vector3(PI / 2, 0, 0))
		if i % 2:
			for e: float in [-1.0, 1.0]:
				b.beam(s + Vector3(e * 1.5, 0.8, t * 8), s + Vector3(e * r * 0.42, 9.0, t * 11), 0.07)
	b.shape("cone", s + Vector3(0, 10.5, -13.4), Vector3(2.0, 3.0, 2.0), "cloth", Vector3(-PI / 2, 0, 0))
	for e: float in [-1.0, 1.0]:
		b.box(s + Vector3(e * 2.4, 10.5, 12.4), Vector3(3.4, 0.16, 3.0), "cloth", false)
		b.beam(Vector3(36, 0.8, -31 + e * 4), s + Vector3(-1.8, 0.8, e * 4), 0.1)


func anchors() -> Array[Dictionary]:
	return [
		{ "id": "aria", "pos": Vector3(3.4, 0, -18.4), "yaw": 0.0, "label": "Parler à Aria la Navigatrice", "look": "being", "kind": "tisserande", "accent": WINDOW },
		{ "id": "rune_nord", "pos": Vector3(19.0, 0, -13.6), "label": "Vérifier la rune", "look": "rune", "accent": RUNE },
		{ "id": "rune_eglise", "pos": Vector3(-15.4, 0, -21.0), "label": "Vérifier la rune", "look": "rune", "accent": RUNE },
		{ "id": "rune_quai", "pos": Vector3(19.6, 0, -37.0), "label": "Vérifier la rune", "look": "rune", "accent": RUNE },
		{ "id": "ancre", "pos": Vector3(33.4, 0, -36.2), "yaw": 0.0, "label": "Tendre la chaîne d'ancre", "look": "valve", "accent": RUNE },
		{ "id": "journal", "pos": Vector3(28.0, 0, -25.0), "yaw": 0.0, "label": "Ouvrir le journal de bord", "look": "book", "accent": WINDOW },
	]
