extends InteriorPlan
## Hameau des Exécuteurs : cabane de sorcière, forge morte, chapelle et cimetière, tour du mage, potence, et la taverne hantée où l'on entre.

const X0 := 4.0
const X1 := 20.0
const Z0 := -26.0
const Z1 := -14.0
const UP := 4.4
const CAVE := -4.0
const GREEN := Color(0.35, 1.0, 0.4)
const SICK := Color(0.85, 0.85, 0.3)


func spawn() -> Dictionary:
	return { "pos": Vector3(0, 0.1, -1), "yaw": 0.0 }


func exit_position() -> Vector3:
	return Vector3(0, 1.5, 2)


func bounds() -> AABB:
	return AABB(Vector3(-28, -8, -56), Vector3(54, 40, 55))


func sky() -> StringName:
	return &"fantome"


func mood() -> Dictionary:
	return { "sky": Color(0.16, 0.2, 0.2), "ambient": Color(0.36, 0.46, 0.46), "ambient_energy": 0.65, "fog": Color(0.24, 0.31, 0.31), "fog_density": 0.02, "volumetric": 0.02, "sun": Color.WHITE, "sun_energy": 0.3, "exposure": 1.3 }


func ghosts() -> Array[Dictionary]:
	return [
		{ "kind": "revenant", "route": [Vector3(9, 0.1, -23), Vector3(15, 0.1, -18)] },
		{ "kind": "banshee", "route": [Vector3(8, UP + 0.1, -17), Vector3(14, UP + 0.1, -23)] },
		{ "kind": "banshee", "bonus": 3, "route": [Vector3(14, CAVE + 0.1, -17), Vector3(10, CAVE + 0.1, -23)] },
		{ "kind": "banshee", "route": [Vector3(0, 0.1, -42), Vector3(6, 0.1, -38)] },
	]


func build(b: InteriorBuilder) -> void:
	b.tint = "ruin"
	for r in InteriorBuilder.cut(Rect2(-27, -55, 52, 56), [Rect2(X0, Z0, X1 - X0, Z1 - Z0)] as Array[Rect2]):
		b.floor_rect(r.position.x, r.end.x, r.position.y, r.end.y, 0.0, "mud", 2.6)
	_edge(b)
	_gatehouse(b)
	_witch(b, Vector3(-18, 0, -38))
	_dead_forge(b, Vector3(-5, 0, -46))
	_chapel(b, Vector3(8.5, 0, -47))
	_mage_tower(b, Vector3(20, 0, -40))
	_tavern(b)
	# place : puits, réverbères, arbres morts
	b.shape("prism", Vector3(-6, 0.45, -24), Vector3(2.4, 0.9, 2.4), "trim")
	b.shape("prism", Vector3(-6, 0.92, -24), Vector3(1.8, 0.06, 1.8), "dark")
	b.collide(Vector3(-6, 0.5, -24), Vector3(2.2, 1.0, 2.2))
	for x: float in [-7.0, -5.0]:
		b.beam(Vector3(x, 0, -24), Vector3(x, 2.6, -24), 0.18)
	b.beam(Vector3(-7.2, 2.6, -24), Vector3(-4.8, 2.6, -24), 0.18)
	for q: Array in [[1.4, -12.6, 0.4], [-11, -30, 2.0], [2, -33, -0.6]]:
		Kit.lamp(b, Vector3(q[0], 0, q[1]), q[2])
	for q: Array in [[-23, -28, 6], [-24, -46, 7], [1.6, -52, 6], [23, -30, 6], [-13, -14, 5], [23, -10, 6], [14, -36, 5]]:
		Kit.dead_tree(b, Vector3(q[0], 0, q[1]), q[2])
	b.rubble(Vector3(-2, 0, -36), 3.0, 30)
	Kit.cart(b, Vector3(-13.6, 0, -21), 0.7)


func _edge(b: InteriorBuilder) -> void:
	b.rocks(Vector3(-27, 0, 1), Vector3(-27, 0, -55), 7, 5.0, "ruin", true)
	b.rocks(Vector3(-27, 0, -55), Vector3(25, 0, -55), 7, 5.0, "ruin", true)
	b.rocks(Vector3(25, 0, -55), Vector3(25, 0, 1), 7, 5.0, "ruin", true)


## Poste d'exécution : porte à herse, gargouilles, cages et potence.
func _gatehouse(b: InteriorBuilder) -> void:
	b.wall(Vector3(-27, 0, -2), Vector3(-7, 0, -2), 4.4, 1.2)
	b.wall(Vector3(7, 0, -2), Vector3(25, 0, -2), 4.4, 1.2)
	b.wall(Vector3(-7, 0, -2), Vector3(7, 0, -2), 7.4, 1.8, [{ "s": 7.0, "w": 4.2, "h": 4.6 }])
	b.wall(Vector3(-7, 0, -8), Vector3(7, 0, -8), 7.4, 1.4, [{ "s": 7.0, "w": 4.2, "h": 4.6 }])
	b.floor_rect(-6.6, 6.6, -8, -2, 7.4, "stone", 1.5)
	b.crenels(Vector3(-7, 7.4, -1.6), Vector3(7, 7.4, -1.6), 0.7, 0.3)
	b.crenels(Vector3(-7, 7.4, -8.4), Vector3(7, 7.4, -8.4), 0.7, 0.3)
	for e: float in [-1.0, 1.0]:
		b.wall(Vector3(e * 6.6, 0, -2), Vector3(e * 6.6, 0, -8), 7.4, 1.0, [], "stone", false)
		Kit.tower(b, Vector3(e * 7, 0, -2), 2.8, 8.6, { "fire": false })
		b.brazier(Vector3(e * 3.4, 0, 0.4), 1.2)
		# gargouille
		var g := Vector3(e * 3.6, 5.6, -0.8)
		b.shape("rock", g, Vector3(0.9, 0.9, 1.2), "obsidian")
		b.shape("rock", g + Vector3(0, 0.3, 0.8), Vector3(0.6, 0.6, 0.8), "obsidian")
		for x: float in [-0.18, 0.18]:
			b.shape("cone", g + Vector3(x, 0.75, 0.7), Vector3(0.16, 0.5, 0.16), "obsidian")
			b.box(g + Vector3(x * 4.4, 0.45, -0.2), Vector3(0.9, 0.1, 0.8), "obsidian", false, Vector3(0, 0, x * 3))
		# potence
		b.beam(Vector3(e * 4.6, 7.4, -5), Vector3(e * 4.6, 11.6, -5), 0.34)
		b.beam(Vector3(e * 4.6, 11.4, -5), Vector3(e * 1.6, 11.4, -5), 0.28)
		b.beam(Vector3(e * 4.6, 9.8, -5), Vector3(e * 3.1, 11.4, -5), 0.2)
	Kit.cage(b, Vector3(-1.8, 11.4, -5), 0.9, 1.3)
	b.beam(Vector3(1.8, 11.3, -5), Vector3(1.8, 9.6, -5), 0.06, "warm")
	for i in 9:
		b.box(Vector3(-2.0 + i * 0.5, 5.2, -2), Vector3(0.12, 1.4, 0.14), "iron", false)


func _witch(b: InteriorBuilder, p: Vector3) -> void:
	Kit.house(b, p, 0.5, 8.4, 6.2, { "storeys": 1, "wall": "wood", "roof": "thatch", "glow": GREEN, "rise": 5.4, "smoke": true })
	b.light(p + Vector3(2, 1.6, 4.6), GREEN, 3.0, 9.0)
	for e: float in [-1.0, 1.0]:
		var top := p + Vector3(e * 5.2, 6.4, 1.0 - e * 2.0)
		b.beam(p + Vector3(e * 2.4, 7.2, 0), top, 0.2)
		Kit.cage(b, top, 0.7, 0.9)
	Kit.fence(b, p + Vector3(-7, 0, 7), p + Vector3(-1.4, 0, 8))
	Kit.fence(b, p + Vector3(2.4, 0, 8), p + Vector3(7.4, 0, 5))
	b.shape("rock", p + Vector3(5.4, 0.5, 6.0), Vector3(1.4, 1.0, 1.4), "iron")
	b._glow("prism", Transform3D(Basis().scaled(Vector3(1.0, 0.05, 1.0)), p + Vector3(5.4, 0.98, 6.0)), GREEN)


func _dead_forge(b: InteriorBuilder, p: Vector3) -> void:
	Kit.tower(b, p + Vector3(-3.2, 0, 0), 3.4, 7.0)
	b.box(p + Vector3(1.6, 1.7, 0), Vector3(6.4, 3.4, 5.2), "stone")
	Kit.roof(b, Transform3D(Basis(), p + Vector3(1.6, 0, 0)), 3.3, 6.8, 5.8, 2.4, "slate", false, 0.25)
	b.box(p + Vector3(3.4, 5.4, -1.0), Vector3(1.6, 6.0, 1.6), "stone", false)
	b._glow("box", Transform3D(Basis().scaled(Vector3(2.2, 1.9, 0.1)), p + Vector3(1.6, 1.2, 2.66)), Color(1.0, 0.24, 0.06))
	b.rib(p + Vector3(0.3, 1.6, 2.75), p + Vector3(2.9, 1.6, 2.75), 1.2, 0.4)
	b.light(p + Vector3(1.6, 1.6, 4.4), Color(1.0, 0.3, 0.08), 5.0, 11.0)
	b.box(p + Vector3(3.6, 0.8, 4.4), Vector3(1.4, 0.4, 0.5), "iron", true)
	b.box(p + Vector3(3.6, 0.3, 4.4), Vector3(0.6, 0.6, 0.6), "wood", false)
	b.rubble(p + Vector3(-1.4, 0, 4), 1.6, 18, "wood")
	Kit.smoke(b, p + Vector3(3.4, 8.8, -1.0), 1.2, 0.12)


func _chapel(b: InteriorBuilder, p: Vector3) -> void:
	b.box(p + Vector3(0, 3, 0), Vector3(6.4, 6, 9), "obsidian")
	b.box(p + Vector3(0, 0.4, 0), Vector3(7, 0.9, 9.6), "stone", false)
	Kit.roof(b, Transform3D(Basis(Vector3.UP, PI / 2), p), 5.9, 9.0, 6.8, 5.0, "slate", false, 0.12)
	b.put("wedge", Transform3D(Basis(Vector3.UP, PI / 2).scaled_local(Vector3(0.4, 5.2, 6.4)), p + Vector3(0, 8.5, 4.4)), "obsidian")
	b._glow("box", Transform3D(Basis().scaled(Vector3(1.5, 3.4, 0.1)), p + Vector3(0, 2.0, 4.56)), Color(0.2, 0.75, 0.65))
	b.rib(p + Vector3(-1.1, 2.6, 4.7), p + Vector3(1.1, 2.6, 4.7), 2.2, 0.4)
	b._glow("prism", Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled_local(Vector3(1.4, 0.1, 1.4)), p + Vector3(0, 7.4, 4.62)), Color(0.2, 0.75, 0.65))
	for e: float in [-1.0, 1.0]:
		for i in 4:
			b.box(p + Vector3(e * 3.6, 2.6, 3.6 - i * 2.4), Vector3(0.8, 5.2, 0.8), "stone", false)
			b.shape("spire", p + Vector3(e * 3.6, 6.4, 3.6 - i * 2.4), Vector3(0.8, 2.6, 0.8), "obsidian")
			b._glow("box", Transform3D(Basis().scaled(Vector3(0.1, 2.4, 0.8)), p + Vector3(e * 3.24, 3.2, 2.4 - i * 2.4)), Color(0.16, 0.6, 0.55))
	b.box(p + Vector3(0, 12.0, 4.4), Vector3(0.18, 1.8, 0.18), "iron", false)
	b.box(p + Vector3(0, 12.3, 4.4), Vector3(0.9, 0.18, 0.18), "iron", false)
	b.light(p + Vector3(0, 2.4, 6.4), Color(0.25, 0.85, 0.75), 3.0, 10.0)
	Kit.fence(b, p + Vector3(-6, 0, 9), p + Vector3(-1.4, 0, 9), true)
	Kit.fence(b, p + Vector3(1.4, 0, 9), p + Vector3(5.6, 0, 9), true)
	for i in 7:
		var q := p + Vector3(-5 + (i % 4) * 0.9 if i < 4 else 4.6, 0, 7.6 - (i % 4) * 2.0)
		b.box(q + Vector3(0, 0.5, 0), Vector3(0.7, 1.1, 0.2), "stone", false, Vector3(0.1, 0.2 * (i % 3), 0.12 * (i % 3 - 1)))
		b.shape("prism", q + Vector3(0, 1.0, 0), Vector3(0.7, 0.2, 0.7), "stone", Vector3(PI / 2, 0, 0))


func _mage_tower(b: InteriorBuilder, p: Vector3) -> void:
	Kit.turret(b, p + Vector3(-1.6, 0, 0), 2.2, 11, 0.4, "stone", "slate", SICK)
	b.shape("prism", p + Vector3(-1.6, 12.2, 0), Vector3(6.0, 3.0, 6.0), "wood", Vector3(0, PI / 8, 0))
	b.shape("cone", p + Vector3(-1.6, 10.2, 0), Vector3(6.0, 1.6, 6.0), "wood", Vector3(PI, PI / 8, 0))
	for i in 4:
		var a := i * PI / 2 + PI / 4
		b._glow("box", Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3(0.9, 1.7, 0.1)), p + Vector3(-1.6 + sin(a) * 2.8, 12.3, cos(a) * 2.8)), SICK)
	b.shape("cone", p + Vector3(-1.6, 17.4, 0), Vector3(7.0, 7.6, 7.0), "slate", Vector3(0, PI / 8, 0))
	b.shape("cone", p + Vector3(-1.6, 21.6, 0), Vector3(0.24, 2.4, 0.24), "iron")
	for i in 8:
		var a := i * PI / 4
		b.beam(p + Vector3(-1.6 + sin(a) * 2.6, 13.8, cos(a) * 2.6), p + Vector3(-1.6 + sin(a) * 3.9, 13.5, cos(a) * 3.9), 0.12, "iron")
	Kit.house(b, p + Vector3(2.0, 0, -3.6), 0.0, 5.4, 5.2, { "roof": "slate", "glow": SICK, "ruin": 0.4, "chimney": false })
	b.rib(p + Vector3(-2.7, 1.6, 2.1), p + Vector3(-0.5, 1.6, 2.1), 1.3, 0.4)
	b.box(p + Vector3(-1.6, 1.2, 2.05), Vector3(1.6, 2.4, 0.2), "wood", false)
	b.light(p + Vector3(-1.6, 3, 4), SICK, 2.4, 9.0)


## Taverne hantée : grande salle, étage et cave, reliés par deux escaliers le long des murs.
func _tavern(b: InteriorBuilder) -> void:
	var w := X1 - X0
	var d := Z1 - Z0
	var c := Vector3((X0 + X1) / 2, 0, (Z0 + Z1) / 2)
	b.floor_with_hole(X0, X1, Z0, Z1, 0.0, Rect2(X0 + 0.6, Z0 + 2.4, 1.8, 7.2), "wood", 0.9)
	b.floor_with_hole(X0 - 0.4, X1 + 0.4, Z0 - 0.4, Z1 + 0.4, UP, Rect2(X1 - 2.4, Z0 + 2.4, 1.8, 7.2), "wood", 0.9)
	b.floor_rect(X0, X1, Z0, Z1, CAVE, "dark", 1.4)
	# murs : pierre en bas, colombage en haut
	b.wall(Vector3(X0, 0, Z1), Vector3(X1, 0, Z1), UP - 0.5, 0.7, [{ "s": 5.0, "w": 1.9, "h": 2.7 }, { "s": 10.5, "w": 1.2, "h": 1.5, "y": 1.1, "kind": "rect", "glass": Color(1.0, 0.55, 0.2) }, { "s": 13.6, "w": 1.2, "h": 1.5, "y": 1.1, "kind": "rect", "glass": Color(1.0, 0.55, 0.2) }])
	b.wall(Vector3(X0, 0, Z0), Vector3(X1, 0, Z0), UP - 0.5, 0.7, [{ "s": 8.0, "w": 1.2, "h": 1.5, "y": 1.1, "kind": "rect", "glass": Color(0.3, 0.8, 0.7) }])
	for x: float in [X0, X1]:
		b.wall(Vector3(x, 0, Z1), Vector3(x, 0, Z0), UP - 0.5, 0.7)
		b.wall(Vector3(x, CAVE, Z1), Vector3(x, CAVE, Z0), -CAVE - 0.5, 0.6, [], "stone", false)
		b.wall(Vector3(x, UP, Z1 + 0.4), Vector3(x, UP, Z0 - 0.4), 2.8, 0.36, [{ "s": 6.4, "w": 1.1, "h": 1.2, "y": 0.9, "kind": "rect", "glass": Color(0.3, 0.8, 0.7) }], "plaster", false)
	for z: float in [Z0, Z1]:
		b.wall(Vector3(X0, CAVE, z), Vector3(X1, CAVE, z), -CAVE - 0.5, 0.6, [], "stone", false)
		var out := 0.4 if z == Z1 else -0.4
		b.wall(Vector3(X0 - 0.4, UP, z + out), Vector3(X1 + 0.4, UP, z + out), 2.8, 0.36, [{ "s": 3.6, "w": 1.1, "h": 1.2, "y": 0.9, "kind": "rect", "glass": Color(1.0, 0.55, 0.2) }, { "s": 8.6, "w": 1.1, "h": 1.2, "y": 0.9, "kind": "rect", "glass": Color(0.3, 0.8, 0.7) }, { "s": 13.4, "w": 1.1, "h": 1.2, "y": 0.9, "kind": "rect", "glass": Color(1.0, 0.55, 0.2) }], "plaster", false)
		for i in 11:
			var x := X0 - 0.4 + (w + 0.8) * i / 10.0
			b.box(Vector3(x, UP + 1.4, z + out * 1.55), Vector3(0.24, 2.9, 0.16), "wood", false)
			if i % 3 == 0 and i < 10:
				b.box(Vector3(x + 0.85, UP + 1.4, z + out * 1.55), Vector3(0.16, 3.0, 0.12), "wood", false, Vector3(0, 0, 0.55))
		for y: float in [0.0, 2.75]:
			b.box(Vector3(c.x, UP + y, z + out * 1.6), Vector3(w + 1.2, 0.3, 0.2), "wood", false)
	for e: float in [-1.0, 1.0]:
		b.put("wedge", Transform3D(Basis().scaled(Vector3(0.3, 5.6, d + 0.8)), Vector3(c.x + e * (w / 2 + 0.3), UP + 5.6, c.z)), "plaster")
	Kit.roof(b, Transform3D(Basis(), c), UP + 2.8, w + 1.4, d + 1.8, 5.6, "slate", false, 0.07)
	b.box(Vector3(X1 - 3.4, UP + 7.5, Z0 + 2.4), Vector3(1.4, 7.0, 1.4), "stone", false)
	Kit.smoke(b, Vector3(X1 - 3.4, UP + 11.4, Z0 + 2.4), 1.1)
	# escaliers
	b.stairs(Vector3(X0 + 1.5, CAVE, Z0 + 2.4), Vector3(X0 + 1.5, 0, Z0 + 9.6), 1.7, "wood")
	b.stairs(Vector3(X1 - 1.5, 0, Z0 + 2.4), Vector3(X1 - 1.5, UP, Z0 + 9.6), 1.7, "wood")
	b.balustrade(Vector3(X0 + 2.5, 0, Z0 + 2.4), Vector3(X0 + 2.5, 0, Z0 + 9.6), "wood")
	b.balustrade(Vector3(X1 - 2.5, UP, Z0 + 2.4), Vector3(X1 - 2.5, UP, Z0 + 9.6), "wood")
	# enseigne et perron
	b.beam(Vector3(X1, 3.4, Z1 + 0.2), Vector3(X1, 3.4, Z1 + 2.0), 0.14)
	b.box(Vector3(X1, 2.6, Z1 + 1.5), Vector3(0.1, 1.0, 1.0), "wood", false)
	b.box(Vector3(X0 + 5, 0.02, Z1 + 1.0), Vector3(2.6, 0.14, 1.6), "trim", false)
	Kit.lamp(b, Vector3(X0 + 2.6, 0, Z1 + 1.8), 0.6)
	# grande salle
	for q: Array in [[8.6, -18.0], [12.6, -20.6], [13.4, -16.6]]:
		b.shape("prism", Vector3(q[0], 0.85, q[1]), Vector3(1.7, 0.12, 1.7), "wood")
		b.shape("prism", Vector3(q[0], 0.42, q[1]), Vector3(0.24, 0.85, 0.24), "wood")
		b.collide(Vector3(q[0], 0.5, q[1]), Vector3(1.3, 1.0, 1.3))
		for i in 3:
			var a: float = i * 2.1 + q[0]
			b.box(Vector3(q[0] + cos(a) * 1.4, 0.3 if i else 0.2, q[1] + sin(a) * 1.4), Vector3(0.45, 0.55, 0.45), "wood", false, Vector3(0 if i else 1.4, a, 0))
	b.box(Vector3(10.0, 0.6, -24.4), Vector3(5.0, 1.2, 0.8), "wood")
	b.box(Vector3(10.0, 1.24, -24.4), Vector3(5.3, 0.12, 1.1), "wood", false)
	for i in 3:
		b.barrel(Vector3(7.4 + i * 1.1, 0, -25.4))
	b.box(Vector3(16.4, 1.5, Z0 + 0.8), Vector3(2.4, 3.0, 1.0), "stone")
	b.fire(Vector3(16.4, 0.3, Z0 + 1.6), 0.8, Color(0.3, 1.0, 0.8))
	b.torch(Vector3(9.4, 2.2, Z1 - 0.35), Vector3(0, 0, -1))
	b.torch(Vector3(X0 + 0.35, 2.2, Z1 - 1.2), Vector3(1, 0, 0))
	for x: float in [7.0, 11.0, 15.0]:
		b.beam(Vector3(x, UP - 0.7, Z0), Vector3(x, UP - 0.7, Z1), 0.34)
	Kit.cage(b, Vector3(11, UP - 0.8, -18), 0.5, 0.7)
	# étage : lits renversés
	for i in 3:
		b.box(Vector3(6.2 + i * 3.4, UP + 0.35, Z0 + 1.4), Vector3(1.1, 0.4, 2.0), "wood")
		b.box(Vector3(6.2 + i * 3.4, UP + 0.62, Z0 + 1.4), Vector3(1.0, 0.16, 1.9), "cloth" if i == 1 else "plaster", false)
	b.torch(Vector3(12, UP + 1.6, Z1 + 0.15), Vector3(0, 0, -1))
	b.light(Vector3(9, UP + 2.4, -20), Color(0.3, 0.9, 0.75), 2.4, 9.0)
	# cave
	for i in 5:
		b.barrel(Vector3(8.0 + i * 1.3, CAVE, Z1 - 1.0))
	b.crate(Vector3(18.4, CAVE, Z0 + 1.4))
	b.crate(Vector3(17.2, CAVE, Z0 + 1.2), 0.7)
	b.torch(Vector3(12, CAVE + 2.0, Z0 + 0.3), Vector3(0, 0, 1))
	b.light(Vector3(14, CAVE + 2.4, -18), Color(0.3, 0.9, 0.75), 2.6, 10.0)
	b.shape("prism", Vector3(12, CAVE + 0.04, -20), Vector3(4.4, 0.06, 4.4), "dark")
	for i in 8:
		var a := i * PI / 4
		b._glow("box", Transform3D(Basis(Vector3.UP, -a).scaled_local(Vector3(0.9, 0.04, 0.08)), Vector3(12 + cos(a) * 1.8, CAVE + 0.09, -20 + sin(a) * 1.8)), Color(0.2, 0.9, 0.7))


func anchors() -> Array[Dictionary]:
	var tear := Color(1.0, 0.85, 0.6)
	return [
		{ "id": "pleureur", "pos": Vector3(-3.2, 0, -21.2), "yaw": 0.3, "label": "Parler à l'automate", "look": "being", "kind": "automate", "accent": tear },
		{ "id": "jouet_salle", "pos": Vector3(13.4, 0, -23.4), "label": "Prendre le cheval de bois", "look": "part", "accent": tear },
		{ "id": "jouet_cave", "pos": Vector3(17.6, CAVE, -16.4), "label": "Prendre la poupée", "look": "part", "accent": tear },
		{ "id": "jouet_etage", "pos": Vector3(6.4, UP, -16.0), "label": "Prendre le dessin", "look": "scroll", "accent": tear },
		{ "id": "gong_petit", "pos": Vector3(-14, 0, -28.5), "yaw": 0.6, "label": "Frapper le petit gong", "look": "bell", "accent": tear, "note": 659.3 },
		{ "id": "gong_moyen", "pos": Vector3(-8.5, 0, -33.5), "yaw": 0.2, "label": "Frapper le gong moyen", "look": "bell", "accent": tear, "note": 440.0 },
		{ "id": "gong_grand", "pos": Vector3(-2.4, 0, -31.0), "yaw": -0.2, "label": "Frapper le grand gong", "look": "bell", "accent": tear, "note": 261.6 },
	]
