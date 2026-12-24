extends InteriorPlan
## Esplanade défoncée entre deux files d'arches, donjon éventré au fond, et les piles au-dessus du vide à gauche.

const PIERS := [Vector3(-20, 0, 2), Vector3(-26, 1.4, -5), Vector3(-26, 2.8, -14), Vector3(-20.5, 4.0, -21)]


func spawn() -> Dictionary:
	return { "pos": Vector3(0, 0.1, 16), "yaw": 0.0 }


func exit_position() -> Vector3:
	return Vector3(0, 1.5, 21)


func bounds() -> AABB:
	return AABB(Vector3(-30, -20, -32), Vector3(46, 40, 46))


func mood() -> Dictionary:
	return { "sky": Color(0.6, 0.67, 0.74), "ambient": Color(0.48, 0.54, 0.62), "ambient_energy": 0.55, "fog": Color(0.56, 0.62, 0.68), "fog_density": 0.006, "sun": Color(1.0, 0.94, 0.84), "sun_energy": 1.5, "sun_rot": Vector3(-44, -50, 0), "exposure": 1.1 }


func patrol() -> Array[Vector3]:
	return [Vector3(-9, 0.1, 6), Vector3(-9, 0.1, -12), Vector3(3, 0.1, -13), Vector3(9, 0.1, 4)]


func build(b: InteriorBuilder) -> void:
	b.floor_rect(-14, 14, -32, 20, 0.0, "stone", 1.9)
	for i in 90: # dalles soulevées et mousse
		var p := Vector3(b.rng.randf_range(-13, 13), 0.03, b.rng.randf_range(-16, 18))
		b.box(p, Vector3(b.rng.randf_range(0.7, 1.7), 0.14, b.rng.randf_range(0.6, 1.4)), "moss" if i % 3 == 0 else "trim", false, Vector3(b.rng.randf_range(-0.05, 0.05), b.rng.randf() * TAU, b.rng.randf_range(-0.05, 0.05)))
	_arcade(b, Vector3(-11.5, 0, 14), Vector3(-11.5, 0, -10), 2)
	_arcade(b, Vector3(11.5, 0, 12), Vector3(11.5, 0, -10), 3)
	for q: Vector3 in [Vector3(6.4, 0, 14), Vector3(-6.6, 0, 11.6)]: # obélisques debout
		b.box(q + Vector3(0, 0.4, 0), Vector3(1.8, 0.8, 1.8), "trim")
		b.box(q + Vector3(0, 2.8, 0), Vector3(1.15, 4.2, 1.15), "stone")
		b.shape("spire", q + Vector3(0, 5.3, 0), Vector3(1.15, 0.9, 1.15), "stone")
	b.rubble(Vector3(7, 0, 2), 4.0, 50)
	b.rubble(Vector3(-5, 0, -4), 3.0, 34)
	_keep(b)
	_side_tower(b)
	# parapet rongé du côté du vide, ouvert face à la première pile
	b.wall(Vector3(-13.8, 0, -4), Vector3(-13.8, 0, -16), 1.1, 0.6, [], "stone", false)
	b.wall(Vector3(-13.8, 0, 19.6), Vector3(-13.8, 0, 6.6), 1.0, 0.6, [], "stone", false)
	b.wall(Vector3(13.8, 0, 19.6), Vector3(13.8, 0, -16), 1.1, 0.6, [], "stone", false)
	_void(b)


func _arcade(b: InteriorBuilder, a: Vector3, c: Vector3, broken: int) -> void:
	var n := 4
	var step := (c - a) / n
	for i in n + 1:
		b.pillar(a + step * i, 5.2 if i != broken else 2.6, 0.6)
	for i in n:
		var p := a + step * i + Vector3(0, 5.0, 0)
		var q := a + step * (i + 1) + Vector3(0, 5.0, 0)
		if i == broken or i + 1 == broken: # arche rompue : il ne reste que l'amorce
			var from := p if i + 1 == broken else q
			var to := q if i + 1 == broken else p
			b.beam(from, from.lerp(to, 0.18) + Vector3(0, 1.3, 0), 0.8, "stone")
			b.beam(from.lerp(to, 0.18) + Vector3(0, 1.3, 0), from.lerp(to, 0.34) + Vector3(0, 1.8, 0), 0.7, "stone")
			b.rubble(Vector3(to.x, 0, lerpf(from.z, to.z, 0.7)), 1.5, 16)
			continue
		b.rib(p, q, 2.5, 0.85, "stone")
		b.beam(p + Vector3(0, 2.9, 0), q + Vector3(0, 2.9, 0), 0.7, "stone")
		b.beam(p + Vector3(0, 3.35, 0), q + Vector3(0, 3.35, 0), 0.5, "trim")


## Donjon : porte au pied, escalier jusqu'au plancher haut, ciel ouvert.
func _keep(b: InteriorBuilder) -> void:
	b.wall(Vector3(-5, 0, -18), Vector3(5, 0, -18), 18.0, 1.4, [{ "s": 5.0, "w": 3.0, "h": 4.6 }])
	b.wall(Vector3(-5, 0, -30), Vector3(5, 0, -30), 18.0, 1.4, [{ "s": 5.0, "w": 1.8, "h": 4.0, "y": 11.4 }])
	b.wall(Vector3(5, 0, -17.3), Vector3(5, 0, -30.7), 18.0, 1.4, [{ "s": 6.5, "w": 1.6, "h": 3.4, "y": 6.0 }])
	# mur gauche éventré
	b.wall(Vector3(-5, 0, -17.3), Vector3(-5, 0, -30.7), 9.4, 1.4, [{ "s": 6.5, "w": 1.6, "h": 3.4, "y": 4.4 }])
	b.wall(Vector3(-5, 9.4, -26.5), Vector3(-5, 9.4, -30.7), 6.0, 1.4)
	b.crenels(Vector3(-2, 18, -17.7), Vector3(5.4, 18, -17.7), 0.7, 0.4)
	b.crenels(Vector3(5.3, 18, -18), Vector3(5.3, 18, -30), 0.7, 0.4)
	b.square_stairs(-4.3, 4.3, -29.3, -18.7, 1.5, 0.0, 4, 2.5, "stone")
	b.floor_with_hole(-4.3, 4.3, -29.3, -18.7, 10.0, b.stair_hole(-4.3, 4.3, -29.3, -18.7, 1.5, 3), "wood", 1.1)
	b.brazier(Vector3(0.4, 0, -25), 1.0)
	b.torch(Vector3(4.25, 13, -24), Vector3(-1, 0, 0))
	b.rubble(Vector3(-1, 0, -22), 1.2, 14)
	# arc isolé sur le toit, comme sur la silhouette
	b.rib(Vector3(1, 18, -30), Vector3(5, 18, -30), 3.4, 0.7, "stone")
	for e: float in [-1.0, 1.0]: # murs de liaison
		b.wall(Vector3(e * 5.7, 0, -19), Vector3(e * 14, 0, -19), 6.5, 1.2, [{ "s": 4.1, "w": 2.4, "h": 4.0 }])
		b.crenels(Vector3(e * 5.7, 6.5, -19), Vector3(e * 14, 6.5, -19), 0.7, 0.35)
	b.wall(Vector3(-14, 0, -31.4), Vector3(14, 0, -31.4), 7.0, 1.2)
	b.wall(Vector3(14, 0, -19), Vector3(14, 0, -31.4), 7.0, 1.0)


func _side_tower(b: InteriorBuilder) -> void:
	b.wall(Vector3(-14, 0, -24), Vector3(-14, 0, -31.4), 10.0, 1.2)
	b.wall(Vector3(-14, 0, -19), Vector3(-14, 0, -24), 4.0, 1.2)
	b.crenels(Vector3(-14, 10, -24.4), Vector3(-14, 10, -31), 0.7, 0.4)
	# escalier vers le chemin de ronde, d'où part la dernière planche
	b.stairs(Vector3(-7.6, 0, -29.8), Vector3(-12.6, 4.0, -29.8), 1.7, "stone")
	b.floor_rect(-14.6, -11.4, -29.0, -19.6, 4.0, "stone", 1.4)
	b.box(Vector3(-13, 3.85, -29.8), Vector3(1.8, 0.3, 1.8), "stone")


## Piles dressées dans le vide, reliées par des planches instables.
func _void(b: InteriorBuilder) -> void:
	for p: Vector3 in PIERS:
		b.box(p + Vector3(0, -0.4, 0), Vector3(3.4, 0.8, 3.4), "trim")
		b.box(p + Vector3(0, -11.0, 0), Vector3(2.6, 20.5, 2.6), "stone")
		b.box(p + Vector3(0, -21.0, 0), Vector3(4.0, 5.0, 4.0), "stone", false)
		b.box(p + Vector3(1.3, 0.4, -1.3), Vector3(0.6, 0.9, 0.6), "stone", false)
	for i in PIERS.size() - 1:
		b.rib(PIERS[i] + Vector3(0, -7, 0), PIERS[i + 1] + Vector3(0, -7, 0), 3.4, 1.0, "stone")
	var points: Array[Vector3] = [Vector3(-13.6, 0, 2.4)]
	points.append_array(PIERS)
	points.append(Vector3(-14.6, 4.0, -22))
	for i in points.size() - 1:
		_planks(b, points[i], points[i + 1], 1.7 if i > 0 else 0.0, 1.7 if i < points.size() - 2 else 0.0)
	b.rocks(Vector3(-14.5, -14, 19), Vector3(-14.5, -14, -30), 13.4, 4.5, "rock", false)
	b.rocks(Vector3(-32, -22, 14), Vector3(-32, -22, -30), 14, 6.0, "rock", false, true)
	b.mover(&"pont_raccourci", Vector3(-17.1, -7, 4.95), Vector3(6.4, 0.3, 2.4), "wood")
	b.add_child(HazardArea.make(Vector3(24, 5, 60), Vector3(-26.4, -9, -6)))


func _planks(b: InteriorBuilder, a: Vector3, c: Vector3, start: float, stop: float) -> void:
	var dir := (c - a).normalized()
	var flat := Vector3(dir.x, 0, dir.z).normalized()
	var p := a + flat * start
	var q := c - flat * stop
	dir = (q - p).normalized()
	var length := p.distance_to(q)
	var n := maxi(2, roundi(length / 1.15))
	for i in n:
		var plank := CrumblingPlank.new()
		plank.size = Vector3(2.2, 0.2, length / n - 0.08)
		plank.position = p.lerp(q, (i + 0.5) / n) - Vector3(0, 0.12, 0)
		plank.basis = Basis.looking_at(dir, Vector3.UP)
		b.add_child(plank)
	var side := Vector3(-flat.z, 0, flat.x)
	for e: float in [-1.15, 1.15]: # cordes affaissées
		var prev := p + side * e + Vector3(0, 1.0, 0)
		for i in range(1, 9):
			var t := i / 8.0
			var next := p.lerp(q, t) + side * e + Vector3(0, 1.0 - 1.4 * t * (1.0 - t), 0)
			b.beam(prev, next, 0.06)
			prev = next


func anchors() -> Array[Dictionary]:
	var paper := Color(1.0, 0.82, 0.5)
	var sky := Color(0.5, 0.8, 1.0)
	return [
		{ "id": "sacoche", "pos": Vector3(3.2, 0, 11.5), "yaw": 0.4, "label": "Fouiller la sacoche de l'arpenteur", "look": "book", "accent": paper },
		{ "id": "plan_pile", "pos": PIERS[1] + Vector3(-0.8, 0, -0.6), "label": "Prendre le plan coincé", "look": "scroll", "accent": paper },
		{ "id": "plan_ronde", "pos": Vector3(-12.6, 4.0, -25), "label": "Prendre le plan coincé", "look": "scroll", "accent": paper },
		{ "id": "plan_donjon", "pos": Vector3(2.6, 10, -27.4), "label": "Prendre le plan coincé", "look": "scroll", "accent": paper },
		{ "id": "borne_ouest", "pos": Vector3(-6.8, 0, 5), "yaw": 0.8, "label": "Orienter la borne ouest", "look": "stone", "accent": sky },
		{ "id": "borne_est", "pos": Vector3(6.8, 0, -4), "yaw": -0.8, "label": "Orienter la borne est", "look": "stone", "accent": sky },
		{ "id": "borne_nord", "pos": Vector3(0, 0, -13), "label": "Orienter la borne nord", "look": "stone", "accent": sky },
		{ "id": "table_arpenteur", "pos": Vector3(-2.4, 10, -25), "yaw": 0.5, "label": "Achever le tracé", "look": "lectern", "accent": paper },
	]


func apply(room: InteriorBase, state: QuestData.State, _step: int, _choice: StringName, animated: bool) -> void:
	if state == QuestData.State.RESOLVED:
		# un pont solide relie l'esplanade à la première pile
		room.move_to(&"pont_raccourci", Vector3(-17.1, -0.16, 4.95), animated)
