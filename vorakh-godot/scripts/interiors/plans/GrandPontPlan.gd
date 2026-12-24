extends InteriorPlan
## Grand Pont de Liaison : deux barbacanes, cinq arches sur piles à runes, câbles d'ancrage, balcon aux cloches du pilier sud.

const L := 62.0
const RUNE := Color(0.35, 0.85, 1.0)


func spawn() -> Dictionary:
	return { "pos": Vector3(0, 0.1, -0.7), "yaw": 0.0 }


func exit_position() -> Vector3:
	return Vector3(0, 1.5, 3)


func bounds() -> AABB:
	return AABB(Vector3(-14, -40, -62), Vector3(28, 80, 62))


func sky() -> StringName:
	return &"celeste"


func mood() -> Dictionary:
	return { "sky": Color(0.42, 0.36, 0.52), "ambient": Color(0.54, 0.48, 0.64), "ambient_energy": 0.6, "fog": Color(0.55, 0.44, 0.56), "fog_density": 0.004, "sun": Color.WHITE, "sun_energy": 1.2, "exposure": 1.1 }


func ghosts() -> Array[Dictionary]:
	return [
		{ "kind": "ciel", "route": [Vector3(-2, 0.1, -24), Vector3(2, 0.1, -28)] },
		{ "kind": "ciel", "route": [Vector3(2, 0.1, -38), Vector3(-2, 0.1, -42)] },
	]


func build(b: InteriorBuilder) -> void:
	b.tint = "sand"
	b.floor_rect(-4, 4, -L, 0, 0.0, "sand", 1.4)
	var arches: Array = []
	for i in 5:
		arches.append({ "s": 6.4 + i * 12.3, "w": 9.4, "h": 9.0, "kind": "round" })
	for e: float in [-1.0, 1.0]:
		b.wall(Vector3(e * 3.7, -10.6, 0), Vector3(e * 3.7, -10.6, -L), 10.2, 0.8, arches, "stone", false)
		if e < 0.0:
			_parapet(b, e, -4.4, -L + 4.4)
		else:
			_parapet(b, e, -4.4, -43)
			_parapet(b, e, -51, -L + 4.4)
		# câbles d'ancrage : chaînette et suspentes
		for part: Array in [[-3.0, -31.0], [-31.0, -L + 3.0]]:
			var prev := Vector3.ZERO
			for i in 15:
				var t := i / 14.0
				var z := lerpf(part[0], part[1], t)
				var u := absf(z + 31.0) / 28.0
				var p := Vector3(e * 3.9, 1.6 + 8.6 * u * u, z)
				if i > 0:
					b.beam(prev, p, 0.2, "iron")
					b.beam(p, Vector3(p.x, 1.1, p.z), 0.06, "iron")
				prev = p
		for i in 6:
			Kit.lamp(b, Vector3(e * 3.2, 0, -9 - i * 8.6), -e * PI / 2, 2.7) if (i % 2 == 0) == (e > 0.0) else null
	# piles
	for i in 6:
		var z := -0.5 - i * 12.3
		b.box(Vector3(0, -20, z), Vector3(8.0, 20, 2.9), "stone", false)
		b.box(Vector3(0, -10.4, z), Vector3(8.8, 0.8, 3.5), "trim", false)
		b.box(Vector3(0, -30, z), Vector3(9.4, 5.0, 4.4), "stone", false)
		b.box(Vector3(0, -33.4, z), Vector3(10.4, 2.0, 5.2), "trim", false)
		for e: float in [-1.0, 1.0]:
			b._glow("prism", Transform3D(Basis(Vector3.BACK, PI / 2).scaled_local(Vector3(2.4, 0.1, 2.4)), Vector3(e * 4.76, -29.6, z)), RUNE)
			b.box(Vector3(e * 4.8, -29.6, z), Vector3(0.14, 1.9, 0.3), "dark", false)
		b.light(Vector3(6, -28, z), RUNE, 3.0, 12.0)
	for z: float in [-2.2, -L + 2.2]:
		_barbican(b, z)
	_bell_balcony(b)
	b.shape("prism", Vector3(0, 0.05, -31), Vector3(6.4, 0.08, 6.4), "trim")
	for i in 8:
		var a := i * PI / 4
		b._glow("box", Transform3D(Basis(Vector3.UP, -a).scaled_local(Vector3(1.0, 0.04, 0.1)), Vector3(cos(a) * 2.6, 0.11, -31 + sin(a) * 2.6)), RUNE)
	b.add_child(HazardArea.make(Vector3(160, 4, 200), Vector3(0, -40, -31)))


func _parapet(b: InteriorBuilder, e: float, z0: float, z1: float) -> void:
	b.wall(Vector3(e * 3.8, 0, z0), Vector3(e * 3.8, 0, z1), 1.1, 0.5, [], "stone", false)
	for i in int(absf(z1 - z0) / 2.4):
		b.box(Vector3(e * 3.8, 1.35, z0 - 1.2 - i * 2.4), Vector3(0.6, 0.5, 1.2), "stone", false)


func _barbican(b: InteriorBuilder, z: float) -> void:
	for e: float in [-1.0, 1.0]:
		Kit.tower(b, Vector3(e * 5.4, 0, z), 4.4, 12.5, { "glow": Color(1.0, 0.7, 0.35), "fire": true })
		b.torch(Vector3(e * 2.9, 3.0, z + 2.0), Vector3(0, 0, 1))
	b.wall(Vector3(-4, 0, z), Vector3(4, 0, z), 9.0, 3.0, [{ "s": 4.0, "w": 5.2, "h": 6.0 }])
	b.crenels(Vector3(-4, 9, z + 1.2), Vector3(4, 9, z + 1.2), 0.6)
	b.banner(Vector3(0, 8.6, z + 1.75), 2.2, 1.6, 0.0, Color(0.2, 0.14, 0.42))


## Élargissement du pilier sud : trois cloches, une seule est fêlée.
func _bell_balcony(b: InteriorBuilder) -> void:
	b.floor_rect(3.9, 11, -51, -43, 0.0, "sand", 1.4)
	b.box(Vector3(7.4, -3.4, -47), Vector3(7.0, 5.8, 7.6), "stone", false)
	b.shape("spire", Vector3(7.4, -9.4, -47), Vector3(7.0, 6.4, 7.6), "stone", Vector3(PI, 0, 0))
	b.wall(Vector3(10.8, 0, -43), Vector3(10.8, 0, -51), 1.1, 0.5, [], "stone", false)
	b.wall(Vector3(4, 0, -43.2), Vector3(11, 0, -43.2), 1.1, 0.5, [], "stone", false)
	b.wall(Vector3(4, 0, -50.8), Vector3(11, 0, -50.8), 1.1, 0.5, [], "stone", false)


func anchors() -> Array[Dictionary]:
	var bell := Color(0.95, 0.75, 0.4)
	return [
		{ "id": "penitent", "pos": Vector3(-2.0, 0, -7.6), "yaw": 0.3, "label": "Parler au Pénitent", "look": "being", "kind": "penitent", "accent": bell },
		{ "id": "borne_centrale", "pos": Vector3(0, 0, -31), "label": "Lire la borne du milieu", "look": "marker", "accent": RUNE },
		{ "id": "cloche_juste_a", "pos": Vector3(6.6, 0, -44.6), "yaw": 0.0, "label": "Faire parler la cloche", "look": "bell", "accent": bell, "note": 392.0 },
		{ "id": "cloche_juste_b", "pos": Vector3(9.4, 0, -47), "yaw": -PI / 2, "label": "Faire parler la cloche", "look": "bell", "accent": bell, "note": 329.6 },
		{ "id": "cloche_felee", "pos": Vector3(6.6, 0, -49.4), "yaw": PI, "label": "Faire parler la cloche", "look": "bell", "accent": bell, "note": -311.0 },
		{ "id": "tronc_peage", "pos": Vector3(1.8, 0, -55.4), "yaw": 0.0, "label": "S'arrêter devant le tronc du péage", "look": "lectern", "accent": bell },
	]
