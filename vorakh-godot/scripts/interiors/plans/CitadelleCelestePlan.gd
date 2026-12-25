extends InteriorPlan
## Citadelle Céleste : remparts, parvis et cathédrale aux cent flèches. À l'intérieur, la nef est à l'envers.

const C := Vector3(0, 0, -36)
const F := -30.0
const END := -64.0
const W := 9.0
const H := 17.0
const WARM := Color(1.0, 0.74, 0.4)
const VIOLET := Color(0.62, 0.36, 1.0)


func spawn() -> Dictionary:
	return { "pos": Vector3(0, 0.1, -1.5), "yaw": 0.0 }


func exit_position() -> Vector3:
	return Vector3(0, 1.5, 1.5)


func bounds() -> AABB:
	return AABB(Vector3(-40, -40, -78), Vector3(80, 130, 78))


func sky() -> StringName:
	return &"surreel"


func mood() -> Dictionary:
	return { "sky": Color(0.2, 0.14, 0.32), "ambient": Color(0.5, 0.42, 0.68), "ambient_energy": 0.7, "fog": Color(0.3, 0.22, 0.42), "fog_density": 0.006, "sun": Color.WHITE, "sun_energy": 0.7, "exposure": 1.2 }


func ghosts() -> Array[Dictionary]:
	return [{ "kind": "ciel", "route": [Vector3(-14, 0.1, -14), Vector3(-6, 0.1, -20)] }, { "kind": "ciel", "route": [Vector3(14, 0.1, -20), Vector3(6, 0.1, -14)] }]


func build(b: InteriorBuilder) -> void:
	Kit.island(b, C, 39.0, "grass", 44.0)
	b.tint = "sand"
	for i in 90:
		var x := b.rng.randf_range(-7, 7)
		b.box(Vector3(x, 0.03, b.rng.randf_range(-29, -2)), Vector3(1.8, 0.1, 1.4), "sand" if i % 3 else "trim", false, Vector3(0, b.rng.randf(), 0))
	# enceinte
	for k in 8:
		if k == 0:
			continue
		var a := k * PI / 4
		var r := 36.4 * cos(PI / 8)
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(cos(a), 0, -sin(a))
		var half := 36.4 * sin(PI / 8)
		Kit.rampart(b, C + out * r - side * half, C + out * r + side * half, 4.4, 1.2)
		Kit.turret(b, C + out * r + side * half, 1.9, 7.5, 5.0, "stone", "roof", WARM)
	for e: float in [-1.0, 1.0]:
		Kit.rampart(b, Vector3(e * 4.2, 0, -2.6), Vector3(e * 13.6, 0, -2.6), 4.4, 1.2)
		b.brazier(Vector3(e * 5.0, 0, -6), 1.1)
		b.brazier(Vector3(e * 5.4, 0, -24), 1.3)
		b.sentinel(Vector3(e * 8.4, 0, -16), 6.0, 0.0)
		Kit.tree(b, Vector3(e * 17, 0, -14), 5.5)
		Kit.tree(b, Vector3(e * 21, 0, -25), 6.0)
		Kit.lamp(b, Vector3(e * 5.4, 0, -12), -e * PI / 2)
	_facade(b)
	_nave(b)
	for i in 8:
		var a := i * 0.8 + 0.2
		var s := b.rng.randf_range(2.5, 6.0)
		b.shape("rock", C + Vector3(cos(a) * 52, -12 + (i % 4) * 9, sin(a) * 52), Vector3(s, s * 1.7, s), "rock", Vector3(0, i, 0))
	for e: float in [-1.0, 1.0]:
		Kit.chain(b, C + Vector3(e * 30, -4, 12), C + Vector3(e * 62, -34, 30), 0.8, 8.0)


func _facade(b: InteriorBuilder) -> void:
	b.wall(Vector3(-6, 0, F), Vector3(6, 0, F), 22, 1.6, [{ "s": 6.0, "w": 4.6, "h": 7.4 }, ])
	b.wall(Vector3(-5, 9, F + 0.9), Vector3(5, 9, F + 0.9), 9.0, 0.5, [{ "s": 5.0, "w": 6.6, "h": 6.6, "y": 1.2, "kind": "rose", "glass": Color(0.75, 0.55, 1.0) }], "stone", false)
	b.put("wedge", Transform3D(Basis(Vector3.UP, PI / 2).scaled_local(Vector3(1.4, 9, 12.4)), Vector3(0, 26.4, F)), "sand")
	for i in 4: # voussures du portail
		b.rib(Vector3(-2.5 - i * 0.36, 4.4 + i * 0.1, F + 0.9 + i * 0.32), Vector3(2.5 + i * 0.36, 4.4 + i * 0.1, F + 0.9 + i * 0.32), 3.4, 0.36)
	b.stairs(Vector3(0, 0, F + 5.0), Vector3(0, 0.02, F + 4.6), 9.0, "trim")
	for e: float in [-1.0, 1.0]:
		Kit.tower(b, Vector3(e * 9.0, 0, F - 1.6), 6.0, 27, { "spire": 17.0, "glow": WARM })
		for s: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				b.shape("spire", Vector3(e * 9 + s * 3.0, 30.4, F - 1.6 + z * 3.0), Vector3(1.0, 5.6, 1.0), "roof")
		for y: float in [8.0, 15.0]:
			b._glow("box", Transform3D(Basis().scaled(Vector3(1.2, 4.0, 0.1)), Vector3(e * 9, y, F + 1.46)), WARM)
			b.rib(Vector3(e * 9 - 0.9, y + 1.4, F + 1.6), Vector3(e * 9 + 0.9, y + 1.4, F + 1.6), 1.6, 0.26)
		# contreforts, arcs-boutants et flèches des flancs
		for i in 6:
			var z := F - 7.0 - i * 5.2
			b.box(Vector3(e * 14.4, 5, z), Vector3(1.6, 10, 1.3), "stone")
			b.box(Vector3(e * 14.4, 1.0, z), Vector3(2.2, 2.0, 1.9), "trim", false)
			b.shape("spire", Vector3(e * 14.4, 12.6, z), Vector3(1.4, 5.4, 1.4), "roof")
			b.beam(Vector3(e * 14.0, 9.4, z), Vector3(e * 9.6, 15.0, z), 0.6, "stone")
			b.shape("spire", Vector3(e * 9.6, 20.6, z), Vector3(1.0, 4.6, 1.0), "roof")
		Kit.turret(b, Vector3(e * 17, 0, F - 24), 2.6, 15, 10, "stone", "roof", WARM)
		Kit.turret(b, Vector3(e * 22, 0, F - 10), 2.2, 11, 8, "stone", "roof", WARM)
		# toit de la nef
		b.box(Vector3(e * 5.0, 21.0, (F + END) / 2 - 1), Vector3(12.4, 0.5, END * -1 + F + 2), "roof", false, Vector3(0, 0, -e * 0.78))
	# grande flèche à la croisée
	b.box(Vector3(0, 27, -50), Vector3(8, 14, 8), "stone", false)
	for k in 4:
		var a := k * PI / 2
		for x: float in [-1.6, 1.6]:
			b._glow("box", Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3(1.0, 6.0, 0.1)), Vector3(0, 28, -50) + Basis(Vector3.UP, a) * Vector3(x, 0, 4.05)), WARM)
		b.shape("spire", Vector3(0, 36.6, -50) + Basis(Vector3.UP, a) * Vector3(3.9, 0, 3.9), Vector3(1.4, 7, 1.4), "roof")
	b.shape("spire", Vector3(0, 47, -50), Vector3(7.2, 26, 7.2), "roof")
	b.shape("cone", Vector3(0, 61.4, -50), Vector3(0.4, 4, 0.4), "gold")


## Nef surréelle : voûte sous les pieds, bancs et chandeliers au plafond, la faille au fond.
func _nave(b: InteriorBuilder) -> void:
	b.tint = "dark"
	b.floor_rect(-W, W, END, F, 0.0, "obsidian", 2.2)
	for e: float in [-1.0, 1.0]:
		var windows: Array = []
		for i in 5:
			windows.append({ "s": 4.4 + i * 6.2, "w": 2.0, "h": 8.0, "y": 5.0, "glass": VIOLET if i % 2 else Color(0.3, 0.55, 1.0) })
		b.wall(Vector3(e * W, 0, F - 0.8), Vector3(e * W, 0, END), H, 1.0, windows)
		for i in 6: # colonnes dont le chapiteau est en bas
			var z := F - 3.4 - i * 5.8
			b.shape("prism", Vector3(e * 6.4, H / 2, z), Vector3(1.0, H, 1.0), "trim")
			b.shape("cone", Vector3(e * 6.4, 0.6, z), Vector3(2.2, 1.2, 2.2), "trim")
			b.shape("prism", Vector3(e * 6.4, 1.3, z), Vector3(1.4, 0.24, 1.4), "gold")
			b.shape("prism", Vector3(e * 6.4, H - 0.3, z), Vector3(1.7, 0.6, 1.7), "trim")
			b.collide(Vector3(e * 6.4, 2, z), Vector3(1.4, 4, 1.4))
			b.rib(Vector3(e * 6.4, 0.06, z), Vector3(e * 6.4, 0.06, z - 5.8), 0.02, 0.26, "gold") if i < 5 else null
		for i in 9: # bancs suspendus
			var z := F - 5.0 - i * 2.8
			b.box(Vector3(e * 3.2, H - 0.75, z), Vector3(3.4, 0.14, 0.7), "wood", false)
			b.box(Vector3(e * 3.2, H - 1.2, z + 0.4), Vector3(3.4, 0.9, 0.12), "wood", false)
	b.wall(Vector3(-W, 0, F - 1.2), Vector3(W, 0, F - 1.2), H, 0.6, [{ "s": W, "w": 4.6, "h": 7.4 }], "dark", false)
	b.floor_rect(-W, W, END - 1, F, H + 0.6, "dark", 2.4, 0.6)
	b.box(Vector3(0, H - 0.05, -46), Vector3(1.8, 0.06, 28), "cloth", false)
	for i in 4: # chandeliers dressés : la chaîne monte du sol
		var p := Vector3(0 if i % 2 else 0.0, 0, F - 8.0 - i * 6.6)
		if i == 0:
			continue
		for e: float in [-1.0, 1.0]:
			var q := p + Vector3(e * 4.4, 0, 0)
			Kit.chain(b, q, q + Vector3(0, 3.0, 0), 0.12)
			b.shape("prism", q + Vector3(0, 3.1, 0), Vector3(1.7, 0.14, 1.7), "gold")
			for k in 6:
				var a := k * TAU / 6
				b.box(q + Vector3(cos(a) * 0.75, 2.86, sin(a) * 0.75), Vector3(0.09, 0.4, 0.09), "bone", false)
				b._glow("cone", Transform3D(Basis(Vector3.RIGHT, PI).scaled_local(Vector3(0.14, 0.36, 0.14)), q + Vector3(cos(a) * 0.75, 2.5, sin(a) * 0.75)), Color(0.72, 0.55, 1.0))
			b.light(q + Vector3(0, 2.4, 0), Color(0.72, 0.5, 1.0), 2.6, 9.0)
	# rosace du fond et faille
	b.wall(Vector3(-W, 0, END), Vector3(W, 0, END), H, 1.2, [{ "s": W, "w": 9.4, "h": 9.4, "y": 4.4, "kind": "rose", "glass": Color(0.95, 0.75, 1.0) }])
	b.light(Vector3(0, 8, END + 4), Color(0.85, 0.66, 1.0), 9.0, 34.0, &"grande_lumiere", true)
	b.shape("prism", Vector3(0, 0.2, END + 5.6), Vector3(9, 0.4, 9), "trim")
	b.collide(Vector3(0, 0.15, END + 5.6), Vector3(8, 0.3, 8))
	for i in 26: # débris qui montent vers la faille
		var a := i * 2.4
		var s := b.rng.randf_range(0.2, 0.8)
		b.shape("rock" if i % 2 else "box", Vector3(cos(a) * (3 + i * 0.12), 3 + i * 0.46, END + 5.6 + sin(a) * 3), Vector3(s, s * 1.4, s), "trim", Vector3(i, a, 0))


func anchors() -> Array[Dictionary]:
	return [
		{ "id": "observateur", "pos": Vector3(0, 0.4, END + 5.0), "yaw": 0.0, "label": "Parler au monstre", "look": "being", "kind": "observateur", "accent": VIOLET },
		{ "id": "ombre_sage_a", "pos": Vector3(-3.4, 0, F - 9.0), "yaw": 0.0, "label": "Observer l'ombre", "look": "shadow", "accent": VIOLET },
		{ "id": "ombre_libre", "pos": Vector3(3.2, 0, F - 14.0), "yaw": PI, "label": "Observer l'ombre", "look": "shadow", "accent": VIOLET },
		{ "id": "ombre_sage_b", "pos": Vector3(-2.6, 0, F - 18.4), "yaw": 0.0, "label": "Observer l'ombre", "look": "shadow", "accent": VIOLET },
		{ "id": "lanterne_laiton", "pos": Vector3(0, 0, F - 22.4), "yaw": 0.0, "label": "Tourner la lanterne de laiton", "look": "lantern", "accent": Color(1.0, 0.72, 0.3) },
	]


func apply(room: InteriorBase, _state: QuestData.State, step: int, choice: StringName, animated: bool) -> void:
	var big := room.piece(&"grande_lumiere") as OmniLight3D
	big.light_color = Color(1.0, 0.86, 0.62) if choice in [&"refuser", &"partager"] else Color(0.85, 0.66, 1.0)
	big.light_energy = 9.0 + step * 2.0
	if choice == &"" or room.has_node(^"Elia"):
		return
	# la fin : le monstre se défait, Élia sort de la lumière
	var girl := Elia.new()
	girl.name = "Elia"
	girl.position = Vector3(0.9, 0.4, END + 6.4)
	room.add_child(girl)
	for a: InteractableAnchor in room.find_children("*", "InteractableAnchor", true, false):
		if a.anchor_id != &"observateur":
			continue
		if animated:
			girl.scale = Vector3.ONE * 0.01
			var t := room.create_tween()
			t.tween_property(a, ^"scale", Vector3(0.05, 1.6, 0.05), 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.parallel().tween_property(girl, ^"scale", Vector3.ONE, 0.8).set_delay(1.6)
			t.tween_property(a, ^"position:y", -60.0, 0.0)
		else:
			a.position.y = -60.0
