class_name Kit
extends RefCounted
## Assemblages d'architecture posés avec InteriorBuilder : maisons à colombages, tours, remparts, îles, chaînes, arbres.


static func _at(p: Vector3, yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), p)


static func _piece(b: InteriorBuilder, base: Transform3D, kind: String, c: Vector3, size: Vector3, mat: String, rot := Vector3.ZERO) -> void:
	var t := base * Transform3D(Basis.from_euler(rot), c)
	b.put(kind, Transform3D(t.basis.scaled_local(size), t.origin), mat)


## Garniture : couleur fixe, pour ne pas décaler le tirage au sort du reste du décor.
static func _trim(b: InteriorBuilder, base: Transform3D, c: Vector3, size: Vector3, turn := 0.0, mat := "iron") -> void:
	var t := base * Transform3D(Basis(Vector3.BACK, turn), c)
	b.put("box", Transform3D(t.basis.scaled_local(size), t.origin), mat, (InteriorBuilder.COLORS[mat] as Color).lightened(0.05))


static func _window(b: InteriorBuilder, base: Transform3D, c: Vector3, w: float, h: float, turn: float, color: Color, frame := "wood") -> void:
	var t := base * Transform3D(Basis(Vector3.UP, turn), c)
	b._glow("box", Transform3D(t.basis.scaled_local(Vector3(w, h, 0.08)), t.origin), color)
	for q: Array in [[Vector3(0, h / 2, 0.04), Vector3(w + 0.24, 0.14, 0.2)], [Vector3(0, -h / 2, 0.04), Vector3(w + 0.3, 0.16, 0.26)], [Vector3(-w / 2, 0, 0.04), Vector3(0.13, h, 0.2)], [Vector3(w / 2, 0, 0.04), Vector3(0.13, h, 0.2)], [Vector3(0, 0, 0.05), Vector3(0.06, h, 0.08)], [Vector3(0, 0, 0.05), Vector3(w, 0.06, 0.08)]]:
		var u := t * Transform3D(Basis(), q[0])
		b.put("box", Transform3D(u.basis.scaled_local(q[1]), u.origin), frame)


## Toit à deux pans : tuiles en rangs décalés, faîtage, neige ou trous. w : le long du faîte (X), d : en travers.
static func roof(b: InteriorBuilder, base: Transform3D, y: float, w: float, d: float, h: float, mat: String, snow := false, holes := 0.0) -> void:
	var slope := atan2(h, d / 2)
	var length := sqrt(h * h + d * d / 4) + 0.5
	for e: float in [-1.0, 1.0]:
		var rows := maxi(3, roundi(length / 0.62))
		var cols := maxi(3, roundi(w / 1.15))
		_piece(b, base, "box", Vector3(0, y + h / 2 - 0.12, e * d / 4), Vector3(w + 0.5, 0.1, length - 0.25), "wood", Vector3(e * slope, 0, 0))
		for r in rows:
			var t := (r + 0.5) / rows
			for c in cols:
				if holes > 0.0 and b.rng.randf() < holes:
					continue
				var x := (c + 0.5) / cols * (w + 0.9) - (w + 0.9) / 2 + (0.25 if r % 2 else -0.05)
				var s := t * length
				_piece(b, base, "box", Vector3(x, y + h - sin(slope) * s + 0.05 + 0.05 * (r % 2), e * cos(slope) * s), Vector3((w + 0.9) / cols + 0.06, 0.11, length / rows + 0.16), mat, Vector3(e * (slope - 0.09), b.rng.randf_range(-0.03, 0.03), 0))
		if snow:
			for k in 3:
				_piece(b, base, "box", Vector3((k - 1) * w / 3.1, y + h * 0.56 + 0.14, e * d * 0.22), Vector3(w / 3 + 0.1, 0.2, length * (0.74 + 0.08 * (k % 2))), "snow", Vector3(e * slope, 0, 0))
	_piece(b, base, "box", Vector3(0, y + h + 0.1, 0), Vector3(w + 1.0, 0.24, 0.34), "snow" if snow else "wood")


## Maison à colombages : soubassement de pierre, étage en encorbellement, fenêtres allumées, cheminée.
## o : storeys, roof, wall, snow, glow, ruin, chimney (fumée), solid
static func house(b: InteriorBuilder, p: Vector3, yaw: float, w: float, d: float, o := {}) -> void:
	var t := _at(p, yaw)
	var n: int = o.get("storeys", 2)
	var plaster: String = o.get("wall", "plaster")
	var glow: Color = o.get("glow", Color(1.0, 0.62, 0.25))
	var ruin: float = o.get("ruin", 0.0)
	var base_h := 2.7
	_piece(b, t, "box", Vector3(0, base_h / 2 - 0.4, 0), Vector3(w, base_h + 0.8, d), "stone")
	for i in int(w * 3):
		var e := 1.0 if i % 2 else -1.0
		_piece(b, t, "box", Vector3(b.rng.randf_range(-w / 2 + 0.4, w / 2 - 0.4), b.rng.randf_range(0.2, base_h - 0.3), e * d / 2), Vector3(b.rng.randf_range(0.4, 0.9), 0.34, 0.2), "trim" if i % 3 else "stone")
	_piece(b, t, "box", Vector3(0, 0.15, 0), Vector3(w + 0.4, 0.5, d + 0.4), "trim")
	# porte
	_piece(b, t, "box", Vector3(-w * 0.2, 1.05, d / 2 + 0.03), Vector3(1.15, 2.1, 0.14), "wood")
	_piece(b, t, "box", Vector3(-w * 0.2, 2.2, d / 2 + 0.08), Vector3(1.6, 0.26, 0.3), "wood")
	for yy: float in [0.45, 1.65]: # pentures forgées, et l'anneau
		_trim(b, t, Vector3(-w * 0.2 - 0.12, yy, d / 2 + 0.11), Vector3(0.84, 0.085, 0.03))
		_trim(b, t, Vector3(-w * 0.2 + 0.32, yy, d / 2 + 0.11), Vector3(0.12, 0.12, 0.03), PI / 4)
	_trim(b, t, Vector3(-w * 0.2 + 0.4, 1.05, d / 2 + 0.12), Vector3(0.13, 0.13, 0.05), PI / 4)
	for e: float in [-1.0, 1.0]: # volets ouverts
		_trim(b, t, Vector3(w * 0.24 + e * 0.79, 1.45, d / 2 + 0.05), Vector3(0.52, 1.02, 0.06), 0.0, "wood")
		for yy: float in [1.15, 1.75]:
			_trim(b, t, Vector3(w * 0.24 + e * 0.72, yy, d / 2 + 0.09), Vector3(0.38, 0.05, 0.02))
	for e: float in [-1.0, 1.0]:
		_piece(b, t, "box", Vector3(-w * 0.2 + e * 0.7, 1.05, d / 2 + 0.07), Vector3(0.2, 2.2, 0.24), "wood")
	_piece(b, t, "box", Vector3(-w * 0.2, 0.1, d / 2 + 0.55), Vector3(1.8, 0.24, 0.9), "trim")
	_window(b, t, Vector3(w * 0.24, 1.45, d / 2 + 0.03), 0.9, 0.95, 0.0, glow)
	_window(b, t, Vector3(w / 2 + 0.03, 1.45, 0), 0.8, 0.9, PI / 2, glow)
	var y := base_h
	var ww := w
	var dd := d
	for s in n - 1:
		ww += 0.7
		dd += 0.7
		_piece(b, t, "box", Vector3(0, y + 1.35, 0), Vector3(ww - 0.1, 2.7, dd - 0.1), plaster)
		for yy: float in [0.1, 2.6]:
			for e: float in [-1.0, 1.0]:
				_piece(b, t, "box", Vector3(0, y + yy, e * dd / 2), Vector3(ww + 0.12, 0.24, 0.2), "wood")
				_piece(b, t, "box", Vector3(e * ww / 2, y + yy, 0), Vector3(0.2, 0.24, dd + 0.12), "wood")
		var k := maxi(3, roundi(ww / 1.7))
		for i in k + 1:
			var x := -ww / 2 + ww * i / k
			for e: float in [-1.0, 1.0]:
				_piece(b, t, "box", Vector3(x, y + 1.35, e * dd / 2), Vector3(0.2, 2.6, 0.2), "wood")
				if i < k and i % 2 == 0:
					_piece(b, t, "box", Vector3(x + ww / k / 2, y + 1.35, e * dd / 2), Vector3(0.14, 2.7, 0.15), "wood", Vector3(0, 0, 0.55 * e))
		var kd := maxi(2, roundi(dd / 1.7))
		for i in kd + 1:
			for e: float in [-1.0, 1.0]:
				_piece(b, t, "box", Vector3(e * ww / 2, y + 1.35, -dd / 2 + dd * i / kd), Vector3(0.2, 2.6, 0.2), "wood")
		for i in range(1, k, 2):
			for e: float in [-1.0, 1.0]:
				if ruin > 0.0 and b.rng.randf() < ruin:
					continue
				_window(b, t, Vector3(-ww / 2 + ww * (i + 0.5) / k, y + 1.45, e * (dd / 2 + 0.02)), 0.75, 1.05, 0.0 if e > 0.0 else PI, glow)
		y += 2.7
	var h: float = o.get("rise", dd * 0.62)
	for e: float in [-1.0, 1.0]: # pignons
		var g := t * Transform3D(Basis(), Vector3(e * (ww / 2 - 0.15), y + h / 2, 0))
		b.put("wedge", Transform3D(g.basis.scaled_local(Vector3(0.3, h, dd)), g.origin), plaster if n > 1 else "stone")
		_piece(b, t, "box", Vector3(e * ww / 2, y + h * 0.42, 0), Vector3(0.18, h * 0.84, 0.2), "wood")
		_piece(b, t, "box", Vector3(e * ww / 2, y + 0.75, 0), Vector3(0.18, 0.18, dd * 0.66), "wood")
	roof(b, t, y - 0.1, ww + 0.5, dd + 0.8, h, o.get("roof", "roof"), o.get("snow", false), ruin * 0.4)
	if o.get("chimney", true):
		var c := t * Vector3(ww * 0.28, y + h * 0.75, -dd * 0.16)
		b.box(c, Vector3(0.9, h * 1.1, 0.9), "stone", false, Vector3(0, yaw, 0))
		b.box(c + Vector3(0, h * 0.55, 0), Vector3(1.15, 0.25, 1.15), "trim", false, Vector3(0, yaw, 0))
		if o.get("smoke", false):
			smoke(b, c + Vector3(0, h * 0.7, 0), 0.8)
	b.collide(p + Vector3(0, (y + h * 0.4) / 2, 0), Vector3(w + 0.1, y + h * 0.4, d + 0.1), Vector3(0, yaw, 0))


static func smoke(b: InteriorBuilder, p: Vector3, size := 1.0, dark := 0.28) -> void:
	var c := CPUParticles3D.new()
	c.position = p
	c.amount = 16
	c.lifetime = 7.0
	c.preprocess = 7.0
	c.mesh = InteriorBuilder.unit_mesh("rock")
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(dark, dark, dark * 1.05, 0.2)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	c.material_override = m
	c.direction = Vector3(0.25, 1, 0)
	c.spread = 8.0
	c.gravity = Vector3(0.2, 0.2, 0)
	c.initial_velocity_min = 0.8 * size
	c.initial_velocity_max = 1.5 * size
	c.scale_amount_min = 0.7 * size
	c.scale_amount_max = 2.0 * size
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.9))
	fade.set_color(1, Color(1, 1, 1, 0))
	c.color_ramp = fade
	c.visibility_range_end = 120.0
	b.add_child(c)


## Tour carrée de rempart : talus, chaînes d'angle, meurtrières, mâchicoulis, créneaux, brasier facultatif.
static func tower(b: InteriorBuilder, p: Vector3, w: float, h: float, o := {}) -> void:
	var mat: String = o.get("mat", "stone")
	b.box(p + Vector3(0, h / 2 - 1, 0), Vector3(w, h + 2, w), mat)
	b.box(p + Vector3(0, 0.6, 0), Vector3(w + 0.7, 2.4, w + 0.7), mat, false)
	for i in int(h / 0.9):
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				b.box(p + Vector3(sx * w / 2, 0.5 + i * 0.9, sz * w / 2), Vector3(0.95 if i % 2 else 0.6, 0.6, 0.6 if i % 2 else 0.95), "trim" if mat == "stone" else mat, false)
	for k in 4:
		var a := k * PI / 2
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(cos(a), 0, -sin(a))
		b.box(p + out * w / 2 + Vector3(0, h * 0.62, 0), Vector3(0.3, 1.5, 0.12), "dark", false, Vector3(0, a, 0))
		if o.has("glow"):
			b._glow("box", Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3(0.36, 1.2, 0.1)), p + out * (w / 2 + 0.02) + Vector3(0, h * 0.62, 0)), o["glow"])
		for i in 5:
			b.box(p + out * (w / 2 + 0.25) + side * (i - 2) * w / 4.6 + Vector3(0, h - 0.7, 0), Vector3(0.34, 1.0, 0.7), "trim" if mat == "stone" else mat, false, Vector3(0, a, 0))
		var n := maxi(3, roundi(w / 1.5))
		for i in n:
			var tall := 1.7 if b.rng.randf() > 0.12 else 1.1
			b.box(p + out * (w / 2 + 0.35) + side * ((i + 0.5) / n - 0.5) * (w + 0.9) + Vector3(0, h + tall / 2, 0), Vector3((w + 0.9) / n * 0.6, tall, 0.5), mat, false, Vector3(0, a, 0))
	b.box(p + Vector3(0, h, 0), Vector3(w + 1.3, 0.5, w + 1.3), mat, false)
	if o.get("snow", false):
		b.box(p + Vector3(0, h + 0.3, 0), Vector3(w + 0.8, 0.2, w + 0.8), "snow", false)
	if o.has("spire"):
		b.shape("spire", p + Vector3(0, h + float(o["spire"]) / 2 + 0.2, 0), Vector3(w * 0.95, o["spire"], w * 0.95), o.get("roof", "roof"))
	elif o.get("fire", false):
		b.brazier(p + Vector3(0, h + 0.2, 0), 1.5, &"", o.get("smoke", false))


## Tour ronde gothique à flèche.
static func turret(b: InteriorBuilder, p: Vector3, r: float, h: float, spire: float, mat := "stone", roof_mat := "roof", glow := Color.TRANSPARENT) -> void:
	b.shape("prism", p + Vector3(0, h / 2 - 1, 0), Vector3(r * 2, h + 2, r * 2), mat, Vector3(0, PI / 8, 0))
	for y: float in [0.6, h * 0.45, h * 0.75, h - 0.3]:
		b.shape("prism", p + Vector3(0, y, 0), Vector3(r * 2.25, 0.4, r * 2.25), "trim" if mat == "stone" else mat, Vector3(0, PI / 8, 0))
	b.shape("cone", p + Vector3(0, h + spire / 2, 0), Vector3(r * 2.5, spire, r * 2.5), roof_mat, Vector3(0, PI / 8, 0))
	b.shape("cone", p + Vector3(0, h + spire + 0.7, 0), Vector3(0.24, 1.8, 0.24), "gold")
	if glow.a > 0.0:
		for i in 4:
			var a := i * PI / 2 + PI / 4
			for y: float in [h * 0.32, h * 0.6, h * 0.86]:
				b._glow("box", Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3(r * 0.34, 1.5, 0.12)), p + Vector3(sin(a), 0, cos(a)) * r * 0.93 + Vector3(0, y, 0)), glow)
	b.collide(p + Vector3(0, h / 2, 0), Vector3(r * 1.75, h, r * 1.75))


## Rempart : mur plein, contreforts, corbeaux, chemin de ronde crénelé.
static func rampart(b: InteriorBuilder, a: Vector3, c: Vector3, h: float, thick := 1.8, openings: Array = [], snow := false) -> void:
	b.wall(a, c, h, thick, openings)
	b.crenels(a + Vector3(0, h, 0), c + Vector3(0, h, 0), thick * 0.5)
	var length := a.distance_to(c)
	var dir := (c - a) / length
	var side := Vector3(-dir.z, 0, dir.x)
	var rot := Vector3(0, atan2(-dir.z, dir.x), 0)
	for i in int(length / 4.5):
		var s := (i + 0.5) * length / int(length / 4.5)
		if openings.any(func(o: Dictionary) -> bool: return absf(float(o["s"]) - s) < float(o["w"]) / 2 + 0.9):
			continue
		for e: float in [-1.0, 1.0]:
			b.box(a + dir * s + side * e * (thick / 2 + 0.3) + Vector3(0, h * 0.4, 0), Vector3(0.9, h * 0.8, 0.7), "stone", false, rot)
			b.box(a + dir * s + side * e * (thick / 2 + 0.45) + Vector3(0, 0.6, 0), Vector3(1.2, 1.2, 1.1), "trim", false, rot)
	if snow:
		b.box((a + c) / 2 + Vector3(0, h + 0.95, 0), Vector3(length, 0.16, thick * 0.6), "snow", false, rot)


## Tour de guet en bois sur socle de pierre.
static func watchtower(b: InteriorBuilder, p: Vector3, h := 9.0, snow := true) -> void:
	b.box(p + Vector3(0, 1.4, 0), Vector3(3.4, 2.8, 3.4), "stone")
	b.box(p + Vector3(0, 0.3, 0), Vector3(3.9, 0.8, 3.9), "trim", false)
	for x: float in [-1.4, 1.4]:
		for z: float in [-1.4, 1.4]:
			b.beam(p + Vector3(x, 2.6, z), p + Vector3(x * 1.05, h + 2.4, z * 1.05), 0.3)
	for k in 4:
		var a := Vector3(1.4, 0, 1.4).rotated(Vector3.UP, k * PI / 2)
		var c := Vector3(1.4, 0, 1.4).rotated(Vector3.UP, (k + 1) * PI / 2)
		b.beam(p + a + Vector3(0, 3, 0), p + c + Vector3(0, h - 0.4, 0), 0.16)
		b.beam(p + c + Vector3(0, 3, 0), p + a + Vector3(0, h - 0.4, 0), 0.16)
		b.beam(p + a * 1.45 + Vector3(0, h + 1.0, 0), p + c * 1.45 + Vector3(0, h + 1.0, 0), 0.16)
		for i in 6:
			var q := p + a.lerp(c, i / 6.0) * 1.42
			b.box(q + Vector3(0, h + 0.5, 0), Vector3(0.16, 1.1, 0.16), "wood", false)
	b.box(p + Vector3(0, h, 0), Vector3(4.2, 0.24, 4.2), "wood", false)
	b.shape("spire", p + Vector3(0, h + 3.4, 0), Vector3(4.9, 2.2, 4.9), "wood")
	if snow:
		b.shape("spire", p + Vector3(0, h + 3.62, 0), Vector3(4.6, 2.1, 4.6), "snow")
	b.fire(p + Vector3(0, h + 0.3, 0), 0.5)


static func palisade(b: InteriorBuilder, a: Vector3, c: Vector3, h := 2.6) -> void:
	var length := a.distance_to(c)
	var n := int(length / 0.42)
	for i in n:
		var k := h * b.rng.randf_range(0.85, 1.12)
		var p := a.lerp(c, (i + 0.5) / n)
		b.shape("prism", p + Vector3(0, k / 2, 0), Vector3(0.4, k, 0.4), "wood")
		b.shape("cone", p + Vector3(0, k + 0.25, 0), Vector3(0.4, 0.55, 0.4), "wood")
	b.beam(a + Vector3(0, h * 0.66, 0), c + Vector3(0, h * 0.66, 0), 0.16)
	var dir := (c - a) / length
	b.collide((a + c) / 2 + Vector3(0, h / 2, 0), Vector3(length, h, 0.4), Vector3(0, atan2(-dir.z, dir.x), 0))


static func fence(b: InteriorBuilder, a: Vector3, c: Vector3, iron := false) -> void:
	var n := maxi(2, int(a.distance_to(c) / (0.35 if iron else 1.5)))
	for i in n + 1:
		var p := a.lerp(c, float(i) / n)
		if iron:
			b.box(p + Vector3(0, 0.75, 0), Vector3(0.06, 1.5, 0.06), "iron", false)
			b.shape("cone", p + Vector3(0, 1.6, 0), Vector3(0.13, 0.26, 0.13), "iron")
		else:
			b.beam(p, p + Vector3(b.rng.randf_range(-0.06, 0.06), 1.15, 0), 0.16)
	for y: float in ([0.3, 1.25] if iron else [0.5, 0.95]):
		b.beam(a + Vector3(0, y, 0), c + Vector3(0, y, 0), 0.07 if iron else 0.12, "iron" if iron else "wood")
	var dir := (c - a).normalized()
	b.collide((a + c) / 2 + Vector3(0, 0.7, 0), Vector3(a.distance_to(c), 1.4, 0.16), Vector3(0, atan2(-dir.z, dir.x), 0))


## Lanterne sur poteau de bois.
static func lamp(b: InteriorBuilder, p: Vector3, yaw := 0.0, h := 3.2) -> void:
	var out := Vector3(sin(yaw), 0, cos(yaw))
	b.beam(p, p + Vector3(0, h, 0), 0.2)
	b.beam(p + Vector3(0, h - 0.2, 0), p + out * 0.9 + Vector3(0, h - 0.1, 0), 0.13)
	b.beam(p + Vector3(0, h - 0.9, 0), p + out * 0.55 + Vector3(0, h - 0.2, 0), 0.09)
	var q := p + out * 0.8 + Vector3(0, h - 0.65, 0)
	b.box(q + Vector3(0, 0.3, 0), Vector3(0.4, 0.08, 0.4), "iron", false)
	b.box(q + Vector3(0, -0.24, 0), Vector3(0.36, 0.07, 0.36), "iron", false)
	b._glow("box", Transform3D(Basis().scaled(Vector3(0.22, 0.42, 0.22)), q), Color(1.0, 0.72, 0.32))
	b.light(q, Color(1.0, 0.66, 0.3), 2.4, 8.0)


## Cage suspendue, avec sa chaîne.
static func cage(b: InteriorBuilder, hook: Vector3, drop := 1.0, s := 1.0) -> void:
	chain(b, hook, hook - Vector3(0, drop, 0), 0.1 * s)
	var p := hook - Vector3(0, drop, 0)
	b.shape("cone", p - Vector3(0, 0.12 * s, 0), Vector3(0.8, 0.3, 0.8) * s, "iron")
	for y: float in [0.3, 0.85, 1.4]:
		b.shape("prism", p - Vector3(0, y * s, 0), Vector3(0.82, 0.06, 0.82) * s, "iron")
	for i in 8:
		var a := i * PI / 4
		b.box(p + Vector3(cos(a) * 0.38, -0.85, sin(a) * 0.38) * s, Vector3(0.05, 1.15, 0.05) * s, "iron", false)


## Chaîne en maillons, avec sa flèche (sag).
static func chain(b: InteriorBuilder, a: Vector3, c: Vector3, link: float, sag := 0.0) -> void:
	var n := maxi(1, int(a.distance_to(c) / (link * 2.1)))
	var prev := a
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := a.lerp(c, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		var d := p - prev
		if d.length() > 0.001:
			var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
			var basis_ := Basis.looking_at(d, up) * Basis(Vector3.BACK, (i % 2) * PI / 2)
			for e: float in [-1.0, 1.0]: # deux longs, deux courts : un vrai maillon
				b.put("box", Transform3D(basis_.scaled_local(Vector3(link * 0.3, link * 0.3, d.length() * 1.3)), (p + prev) / 2 + basis_.x * e * link * 0.45), "iron")
				b.put("box", Transform3D(basis_.scaled_local(Vector3(link * 1.1, link * 0.3, link * 0.3)), (p + prev) / 2 + basis_.z * e * d.length() * 0.62), "iron")
		prev = p


static func dead_tree(b: InteriorBuilder, p: Vector3, h := 5.0) -> void:
	_branch(b, p, Vector3(b.rng.randf_range(-0.15, 0.15), 1, b.rng.randf_range(-0.15, 0.15)).normalized(), h * 0.36, h * 0.075, 4)
	b.collide(p + Vector3(0, 1, 0), Vector3(0.5, 2, 0.5))


static func _branch(b: InteriorBuilder, p: Vector3, d: Vector3, length: float, thick: float, depth: int) -> void:
	var q := p + d * length
	b.beam(p, q, thick, "wood")
	if depth <= 0:
		return
	for i in 2:
		var turn := Vector3(b.rng.randf_range(-1, 1), b.rng.randf_range(-0.1, 0.7), b.rng.randf_range(-1, 1)) * 0.75
		_branch(b, q, (d + turn).normalized(), length * b.rng.randf_range(0.6, 0.82), thick * 0.62, depth - 1)


## Arbre feuillu en boules.
static func tree(b: InteriorBuilder, p: Vector3, h := 5.0, color := Color(0.2, 0.31, 0.12)) -> void:
	b.beam(p, p + Vector3(0, h * 0.5, 0), h * 0.07)
	for i in 6:
		var a := i * 2.4
		var r := h * 0.17 * (0 if i == 0 else 1)
		var s := h * b.rng.randf_range(0.36, 0.5)
		b.put("rock", Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3(s, s * 0.85, s)), p + Vector3(cos(a) * r, h * (0.62 + 0.06 * (i % 3)), sin(a) * r)), "moss", color * b.rng.randf_range(0.8, 1.2))
	b.collide(p + Vector3(0, 1, 0), Vector3(0.5, 2, 0.5))


## Gravures lumineuses sur les quatre faces d'un pilier carré.
static func engrave(b: InteriorBuilder, center: Vector3, out: float, color: Color) -> void:
	for k in 4:
		var turn := Basis(Vector3.UP, k * PI / 2)
		for i in 5:
			var w := 0.5 if i % 2 else 0.24
			b._glow("box", Transform3D(turn.scaled_local(Vector3(w, 0.09, 0.05)), center + turn * Vector3(0.12 * (i % 3 - 1), 0.6 - i * 0.3, out)), color)
			b._glow("box", Transform3D((turn * Basis(Vector3.BACK, 0.5 * (1 if i % 2 else -1))).scaled_local(Vector3(0.08, 0.36, 0.05)), center + turn * Vector3(0.1 * (i % 2), 0.5 - i * 0.3, out)), color)


## Île flottante octogonale : dessus plat (y du point donné), racine rocheuse en dessous.
static func island(b: InteriorBuilder, c: Vector3, r: float, top := "grass", depth := 0.0) -> void:
	var low := depth if depth > 0.0 else r * 1.15
	b.put("prism", Transform3D(Basis(Vector3.UP, PI / 8).scaled_local(Vector3(r * 2, 1.0, r * 2)), c - Vector3(0, 0.5, 0)), top)
	var apothem := r * cos(PI / 8)
	for k in 4:
		b.collide(c - Vector3(0, 0.5, 0), Vector3(apothem * 2, 1.0, r * sin(PI / 8) * 2), Vector3(0, k * PI / 4, 0))
	for j in 7:
		var t := j / 6.0
		var rr := r * (1.0 - pow(t, 1.5)) * 0.93 + 1.5
		var n := maxi(5, int(rr * 1.25))
		for i in n:
			var a := TAU * i / n + j * 0.4
			var s := (r * 0.30) * b.rng.randf_range(0.8, 1.3)
			var f := rr * b.rng.randf_range(0.84, 0.97)
			b.put("rock", Transform3D(Basis.from_euler(Vector3(b.rng.randf() * 0.5, a * 3, 0)).scaled_local(Vector3(s, s * 1.9, s)), c + Vector3(cos(a) * f, -1.0 - t * low - s * 0.75, sin(a) * f)), "rock")
	b.put("cone", Transform3D(Basis(Vector3.RIGHT, PI).scaled_local(Vector3(r * 1.84, low * 1.25, r * 1.84)), c - Vector3(0, low * 0.63 + 0.9, 0)), "rock")
	for i in int(r * 1.6): # touffes et cailloux du bord
		var a := b.rng.randf() * TAU
		var f := r * b.rng.randf_range(0.84, 0.95)
		b.shape("rock", c + Vector3(cos(a) * f, 0.0, sin(a) * f), Vector3(b.rng.randf_range(0.8, 2.2), b.rng.randf_range(0.4, 1.0), b.rng.randf_range(0.8, 2.0)), "moss" if i % 3 else "rock", Vector3(0, a, 0))


## Coulée verticale de lave.
static func lavafall(b: InteriorBuilder, top: Vector3, h: float, w: float, yaw := 0.0) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	m.mesh = q
	var mat := MaterialLibrary.lava().duplicate() as ShaderMaterial
	mat.set_shader_parameter("fall", 9.0)
	m.material_override = mat
	m.position = top - Vector3(0, h / 2, 0)
	m.rotation.y = yaw
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(m)
	b.light(top - Vector3(0, h * 0.7, 0) + Vector3(sin(yaw), 0, cos(yaw)) * 1.5, Color(1.0, 0.42, 0.1), 5.0, 14.0)


## Rochers de fond, loin, sans collision.
static func mountain(b: InteriorBuilder, c: Vector3, r: float, h: float, mat := "rock", snow := true) -> void:
	for i in 16:
		var a := i * 2.4
		var t := sqrt(i / 16.0)
		var s := r * (1.15 - t * 0.55)
		b.put("rock", Transform3D(Basis.from_euler(Vector3(0.1 * sin(a), a, 0)).scaled_local(Vector3(s, h * (1.25 - t * 0.8), s)), c + Vector3(cos(a) * r * t * 0.8, h * (0.25 - t * 0.2), sin(a) * r * t * 0.8)), mat)
		if snow and i < 9:
			b.put("rock", Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3(s * 0.66, h * 0.42, s * 0.66)), c + Vector3(cos(a) * r * t * 0.8, h * (0.66 - t * 0.55), sin(a) * r * t * 0.8)), "snow")


static func cart(b: InteriorBuilder, p: Vector3, yaw := 0.0) -> void:
	var t := _at(p, yaw)
	_piece(b, t, "box", Vector3(0, 0.85, 0), Vector3(1.5, 0.14, 2.3), "wood")
	for e: float in [-1.0, 1.0]:
		_piece(b, t, "box", Vector3(e * 0.75, 1.15, 0), Vector3(0.1, 0.6, 2.3), "wood")
		for z: float in [-0.75, 0.75]:
			_piece(b, t, "prism", Vector3(e * 0.9, 0.48, z), Vector3(0.95, 0.14, 0.95), "wood", Vector3(0, 0, PI / 2))
		_piece(b, t, "box", Vector3(e * 0.5, 0.75, 1.9), Vector3(0.1, 0.1, 1.7), "wood")
	b.collide(p + Vector3(0, 0.75, 0), Vector3(1.9, 1.5, 2.3), Vector3(0, yaw, 0))


## Wagonnet de mine.
static func wagon(b: InteriorBuilder, p: Vector3, yaw := 0.0, load_mat := "rock") -> void:
	var t := _at(p, yaw)
	_piece(b, t, "box", Vector3(0, 0.75, 0), Vector3(1.1, 0.8, 1.7), "iron")
	_piece(b, t, "box", Vector3(0, 1.16, 0), Vector3(1.3, 0.12, 1.9), "gold")
	for i in 5:
		_piece(b, t, "rock", Vector3(b.rng.randf_range(-0.3, 0.3), 1.25, b.rng.randf_range(-0.6, 0.6)), Vector3(0.6, 0.5, 0.6), load_mat, Vector3(0, i, 0))
	for e: float in [-1.0, 1.0]:
		for z: float in [-0.55, 0.55]:
			_piece(b, t, "prism", Vector3(e * 0.5, 0.3, z), Vector3(0.52, 0.12, 0.52), "iron", Vector3(0, 0, PI / 2))
	b.collide(p + Vector3(0, 0.7, 0), Vector3(1.2, 1.4, 1.8), Vector3(0, yaw, 0))


static func rails(b: InteriorBuilder, points: Array) -> void:
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var c: Vector3 = points[i + 1]
		var side := (c - a).normalized().cross(Vector3.UP)
		for e: float in [-0.5, 0.5]:
			b.beam(a + side * e + Vector3(0, 0.14, 0), c + side * e + Vector3(0, 0.14, 0), 0.1, "iron")
		var n := int(a.distance_to(c) / 0.8)
		for j in n:
			var p := a.lerp(c, (j + 0.5) / n)
			b.box(p + Vector3(0, 0.05, 0), Vector3(1.6, 0.1, 0.24), "wood", false, Vector3(0, atan2(c.x - a.x, c.z - a.z) + b.rng.randf_range(-0.06, 0.06), 0))


## Brasero en corbeille : barreaux de fer évasés à pointe recourbée, trois cercles, quatre pieds, bûches.
static func basket(b: InteriorBuilder, p: Vector3, s := 1.0) -> void:
	for i in 14:
		var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 14)
		var prev := p + (d * 0.26 + Vector3(0, 0.3, 0)) * s
		for q: Array in [[0.46, 0.42], [0.52, 0.75], [0.56, 1.0], [0.68, 1.12], [0.66, 1.2]]:
			var next := p + (d * float(q[0]) + Vector3(0, q[1], 0)) * s
			b.beam(prev, next, 0.05 * s, "iron")
			prev = next
	for q: Array in [[0.45, 0.42], [0.51, 0.68], [0.555, 0.95]]:
		for i in 18:
			var u := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 18)
			var v := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 18)
			var up := Vector3(0, q[1], 0)
			b.beam(p + (u * float(q[0]) + up) * s, p + (v * float(q[0]) + up) * s, 0.065 * s, "iron")
	b.shape("prism", p + Vector3(0, 0.36, 0) * s, Vector3(0.9, 0.08, 0.9) * s, "iron")
	for i in 4:
		var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 0.5) / 4)
		b.beam(p + (d * 0.3 + Vector3(0, 0.36, 0)) * s, p + d * 0.5 * s, 0.07 * s, "iron")
	for i in 7:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		b.beam(p + (d * -0.3 + Vector3(0, 0.44 + i * 0.03, 0)) * s, p + (d * 0.32 + Vector3(0, 0.52 + i * 0.03, 0)) * s, 0.12 * s, "wood")
	b.collide(p + Vector3(0, 0.6, 0) * s, Vector3(1.1, 1.2, 1.1) * s)
	b.fire(p + Vector3(0, 0.5, 0) * s, s * 0.72)
