extends InteriorPlan
## Cité des Neiges : enceinte à tours, ville basse, terrasse des maisons, donjon sur son rocher. Les mines s'ouvrent au fond, à droite.

const MID := 4.0
const TOP := 9.0


func spawn() -> Dictionary:
	return { "pos": Vector3(0, 0.1, -1), "yaw": 0.0 }


func exit_position() -> Vector3:
	return Vector3(0, 1.5, 1)


func bounds() -> AABB:
	return AABB(Vector3(-32, -2, -62), Vector3(64, 60, 62))


func sky() -> StringName:
	return &"tempete"


func mood() -> Dictionary:
	return { "sky": Color(0.6, 0.68, 0.78), "ambient": Color(0.5, 0.58, 0.72), "ambient_energy": 0.65, "fog": Color(0.62, 0.69, 0.78), "fog_density": 0.009, "sun": Color.WHITE, "sun_energy": 1.0, "exposure": 1.05 }


func ghosts() -> Array[Dictionary]:
	return [
		{ "kind": "neige", "route": [Vector3(20, 0.1, -20), Vector3(22, 0.1, -40)] },
		{ "kind": "neige", "route": [Vector3(-10, MID + 0.1, -30), Vector3(4, MID + 0.1, -32)] },
		{ "kind": "neige", "route": [Vector3(24, 0.1, -50), Vector3(18, 0.1, -46)] },
	]


func build(b: InteriorBuilder) -> void:
	b.floor_rect(-31, 31, -61, 0, 0.0, "snow", 3.0)
	for i in 30: # chemin de terre battue, de la porte aux mines
		var t := i / 29.0
		var x := lerpf(0.0, 22.0, smoothstep(0.1, 0.6, t))
		b.shape("rock", Vector3(x + b.rng.randf_range(-0.6, 0.6), 0.0, -2 - t * 56), Vector3(4.6, 0.16, 3.4), "mud", Vector3(0, i, 0))
	# enceinte
	Kit.rampart(b, Vector3(-30, 0, -3), Vector3(30, 0, -3), 7.5, 2.0, [{ "s": 30.0, "w": 5.0, "h": 5.4 }], true)
	for e: float in [-1.0, 1.0]:
		Kit.rampart(b, Vector3(e * 30, 0, -3), Vector3(e * 30, 0, -60), 7.5, 2.0, [], true)
		Kit.tower(b, Vector3(e * 5.4, 0, -3), 4.6, 12.0, { "snow": true, "glow": Color(1.0, 0.66, 0.3) })
		for z: float in [-3.0, -31.0, -60.0]:
			Kit.tower(b, Vector3(e * 30, 0, z), 5.4, 11.0 + (z + 60) * 0.02, { "snow": true, "fire": z == -3.0 })
		b.torch(Vector3(e * 3.0, 3.4, -4.1), Vector3(0, 0, -1))
		b.banner(Vector3(e * 5.4, 8.6, -5.45), 4.0, 1.4, PI, Color(0.12, 0.2, 0.4))
	b.box(Vector3(0, 7.9, -3), Vector3(6.4, 1.4, 2.6), "stone", false)
	# falaise du fond, percée par l'entrée des mines
	b.rocks(Vector3(-30, 0, -61), Vector3(18.6, 0, -61), 14, 6.0, "rock", true, true)
	b.rocks(Vector3(25.4, 0, -61), Vector3(31, 0, -61), 14, 6.0, "rock", true, true)
	b.rocks(Vector3(18, 7.4, -61.5), Vector3(26, 7.4, -61.5), 8, 5.0, "rock", false, true)
	_mine_gate(b)
	_middle(b)
	_keep(b)
	# ville basse
	Kit.house(b, Vector3(-15, 0, -11), 0.35, 8.0, 5.6, { "snow": true, "smoke": true })
	Kit.house(b, Vector3(-24, 0, -20), 1.2, 7.0, 5.4, { "snow": true })
	Kit.house(b, Vector3(13, 0, -11.5), -0.3, 7.4, 5.4, { "snow": true, "smoke": true })
	Kit.house(b, Vector3(24.6, 0, -14), -1.35, 6.4, 5.0, { "snow": true, "storeys": 1 })
	_stall(b, Vector3(6.4, 0, -15))
	_stall(b, Vector3(-7.5, 0, -17.2))
	Kit.cart(b, Vector3(-4.6, 0, -8.4), 0.8)
	Kit.watchtower(b, Vector3(-26.4, 0, -9), 8.5)
	Kit.watchtower(b, Vector3(26.2, 0, -26), 9.5)
	for q: Array in [[4.4, -7.0, 2.6], [-4.8, -13.0, 0.6], [11.4, -18.6, 1.0], [17.0, -28.0, -1.0], [25.4, -38.0, -1.6], [17.6, -52.0, 1.4]]:
		Kit.lamp(b, Vector3(q[0], 0, q[1]), q[2])
	for q: Vector3 in [Vector3(1.5, 0, -18.4), Vector3(26.4, 0, -46)]:
		b.brazier(q, 1.0)
	Kit.fence(b, Vector3(9.4, 0, -20), Vector3(9.4, 0, -15.6))
	Kit.palisade(b, Vector3(15.8, 0, -24.5), Vector3(15.8, 0, -36))
	for q: Array in [[-19, -5.6, 4], [19.5, -5.4, 4.5], [-28, -28, 5], [-27.6, -40, 6.5], [-26, -50, 6], [28, -34, 5.5], [28.2, -20, 4], [12.0, -56.6, 5], [-24, -57, 7]]:
		b.fir(Vector3(q[0], 0, q[1]), q[2])
	for i in 4:
		b.crate(Vector3(19.0 + (i % 2) * 1.2, 0 if i < 2 else 0.0, -7.0 - (i / 2) * 1.2), 0.9)
	b.barrel(Vector3(16.4, 0, -16.2))
	# montagnes au loin
	Kit.mountain(b, Vector3(-78, -6, -78), 34, 44)
	Kit.mountain(b, Vector3(20, 30, -96), 30, 30) # au-dessus des mines
	Kit.mountain(b, Vector3(-30, -6, -104), 26, 50)
	Kit.mountain(b, Vector3(84, -6, -90), 32, 38)


func _stall(b: InteriorBuilder, p: Vector3) -> void:
	for x: float in [-1.5, 1.5]:
		for z: float in [-1.0, 1.0]:
			b.beam(p + Vector3(x, 0, z), p + Vector3(x, 2.4, z), 0.16)
	b.box(p + Vector3(0, 0.9, 0.6), Vector3(3.0, 0.14, 0.9), "wood")
	b.box(p + Vector3(0, 2.6, 0), Vector3(3.8, 0.14, 2.8), "wood", false, Vector3(0.2, 0, 0))
	b.box(p + Vector3(0, 2.74, 0), Vector3(3.7, 0.16, 2.7), "snow", false, Vector3(0.2, 0, 0))
	for i in 5:
		b.shape("rock", p + Vector3(-1.1 + i * 0.5, 1.1, 0.6), Vector3(0.34, 0.3, 0.34), ["warm", "moss", "cloth"][i % 3])
	b.collide(p + Vector3(0, 0.6, 0.6), Vector3(3.0, 1.2, 0.9))


## Terrasse des maisons : 4 m au-dessus de la ville basse, grand escalier de bois.
func _middle(b: InteriorBuilder) -> void:
	b.floor_rect(-24, 12, -47, -26, MID, "snow", 3.0)
	b.box(Vector3(-6, MID / 2 - 0.3, -36.5), Vector3(35.6, MID - 0.6, 20.6), "rock")
	b.rocks(Vector3(-24, 0, -26), Vector3(-5.4, 0, -26), 3.6, 2.6, "rock", false)
	b.rocks(Vector3(1.4, 0, -26), Vector3(12, 0, -26), 3.6, 2.6, "rock", false)
	b.rocks(Vector3(12, 0, -26), Vector3(12, 0, -47), 3.6, 2.6, "rock", false)
	b.rocks(Vector3(-24, 0, -26), Vector3(-24, 0, -47), 3.6, 2.6, "rock", false)
	b.stairs(Vector3(-2, 0, -18.6), Vector3(-2, MID, -26.1), 4.0, "wood", true)
	Kit.house(b, Vector3(-16, MID, -32), 0.2, 8.0, 5.8, { "snow": true, "smoke": true })
	Kit.house(b, Vector3(6.8, MID, -31.4), -0.25, 7.0, 5.4, { "snow": true })
	Kit.house(b, Vector3(-19.5, MID, -42), 1.4, 6.4, 5.0, { "snow": true, "smoke": true })
	Kit.fence(b, Vector3(-23.6, MID, -26.4), Vector3(-4.4, MID, -26.4))
	Kit.fence(b, Vector3(0.6, MID, -26.4), Vector3(11.6, MID, -26.4))
	Kit.fence(b, Vector3(11.7, MID, -26.6), Vector3(11.7, MID, -46))
	Kit.lamp(b, Vector3(-5.4, MID, -28), 0.8)
	Kit.lamp(b, Vector3(1.4, MID, -37), -0.8)
	b.brazier(Vector3(-8.4, MID, -31), 1.1)
	b.shape("prism", Vector3(-9.5, MID + 0.45, -36.5), Vector3(2.2, 0.9, 2.2), "trim") # puits
	b.shape("prism", Vector3(-9.5, MID + 0.92, -36.5), Vector3(1.6, 0.05, 1.6), "dark")
	b.collide(Vector3(-9.5, MID + 0.5, -36.5), Vector3(2, 1, 2))


func _keep(b: InteriorBuilder) -> void:
	b.floor_rect(-22, 10, -60, -43.5, TOP, "snow", 3.0)
	b.box(Vector3(-6, TOP / 2 - 0.3, -51.6), Vector3(31.6, TOP - 0.6, 16.0), "rock")
	b.rocks(Vector3(-22, MID, -43.6), Vector3(-5.4, MID, -43.6), 4.6, 3.0, "rock", false, true)
	b.rocks(Vector3(1.6, MID, -43.6), Vector3(10, MID, -43.6), 4.6, 3.0, "rock", false, true)
	b.rocks(Vector3(10, 0, -44), Vector3(10, 0, -60), 8.6, 3.6, "rock", false, true)
	b.rocks(Vector3(-22.5, 0, -44), Vector3(-22.5, 0, -60), 8.6, 3.6, "rock", false, true)
	b.stairs(Vector3(-2, MID, -35.6), Vector3(-2, TOP, -43.6), 3.4, "wood", true)
	b.crenels(Vector3(-22, TOP, -43.9), Vector3(-4.4, TOP, -43.9), 0.8)
	b.crenels(Vector3(0.6, TOP, -43.9), Vector3(10, TOP, -43.9), 0.8)
	# donjon
	b.box(Vector3(-6, TOP + 6, -54.5), Vector3(16, 12, 9), "stone")
	b.crenels(Vector3(-14, TOP + 12, -50.2), Vector3(2, TOP + 12, -50.2), 0.8)
	b.box(Vector3(-6, TOP + 0.6, -54.5), Vector3(16.8, 1.6, 9.8), "trim", false)
	for x: float in [-13.4, 1.4]:
		Kit.tower(b, Vector3(x, TOP, -50.4), 4.0, 14.0, { "snow": true, "glow": Color(1.0, 0.7, 0.35) })
	b.box(Vector3(-6, TOP + 17, -55.5), Vector3(8, 12, 7), "stone", false)
	for x: float in [-2.2, 0.0, 2.2]:
		b._glow("box", Transform3D(Basis().scaled(Vector3(0.7, 2.2, 0.1)), Vector3(-6 + x, TOP + 18, -51.95)), Color(1.0, 0.68, 0.32))
		b._glow("box", Transform3D(Basis().scaled(Vector3(0.7, 1.8, 0.1)), Vector3(-6 + x * 2.2, TOP + 8, -49.95)), Color(1.0, 0.68, 0.32))
	Kit.tower(b, Vector3(-6, TOP + 22, -55.5), 5.6, 6.0, { "spire": 8.0, "glow": Color(1.0, 0.7, 0.35) })
	b.shape("spire", Vector3(-6, TOP + 32.6, -55.5), Vector3(5.0, 7.4, 5.0), "snow")
	b.box(Vector3(-6, TOP + 2.2, -49.9), Vector3(3.4, 4.4, 0.4), "wood", false)
	b.rib(Vector3(-8.2, TOP + 2.8, -49.8), Vector3(-3.8, TOP + 2.8, -49.8), 2.4, 0.5)
	b.brazier(Vector3(-9.4, TOP, -48.4), 1.2)
	b.brazier(Vector3(-2.6, TOP, -48.4), 1.2)


func _mine_gate(b: InteriorBuilder) -> void:
	for e: float in [-1.0, 1.0]:
		b.box(Vector3(22 + e * 2.6, 2.4, -59.6), Vector3(1.2, 4.8, 2.0), "stone")
		b.beam(Vector3(22 + e * 1.9, 0, -58.4), Vector3(22 + e * 1.7, 4.4, -58.4), 0.4)
		b.torch(Vector3(22 + e * 2.6, 2.6, -58.5), Vector3(0, 0, 1))
	b.beam(Vector3(19.6, 4.5, -58.4), Vector3(24.4, 4.5, -58.4), 0.46)
	b.rib(Vector3(19.4, 4.4, -59.8), Vector3(24.6, 4.4, -59.8), 2.2, 0.8, "stone")
	b.box(Vector3(22, 7.2, -60.4), Vector3(7, 1.4, 2), "stone", false)
	Kit.rails(b, [Vector3(22, 0, -61), Vector3(22, 0, -51)])
	Kit.wagon(b, Vector3(22, 0, -50.4), 0.3)
