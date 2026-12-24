class_name FortProp
extends InteractableAnchor
## Objet d'un fort : cloche, brasier, guet, coffre, document, relique, prisonnier, cachette (buisson ou malle).
## Les pièces fixes rejoignent le décor ; ici ne vivent que celles qui bougent, brûlent ou disparaissent.

const TALL := { &"brasier": 3.1, &"cloche": 3.3, &"guet": 2.7, &"coffre": 1.3, &"document": 1.5, &"relique": 1.9, &"prisonnier": 2.3, &"malle": 1.5, &"buisson": 1.8 }

var kind: StringName
var index := 0
var fort: Fort
var biome: StringName = &"neige"

var _lid: Node3D
var _bell_node: Node3D
var _fire_red: Flame
var _fire_white: Flame
var _item: Node3D
var _captive: Being
var _glow: OmniLight3D
var _toll := 0.0


func _ready() -> void:
	add_to_group(&"interactables")
	collision_layer = 0
	collision_mask = 0
	if kind in [&"buisson", &"malle"]:
		add_to_group(&"cachettes")
	_body = Node3D.new()
	add_child(_body)
	_hint = Node3D.new()
	_hint.position.y = TALL[kind]
	add_child(_hint)
	accent = { &"guet": Color(0.55, 0.8, 1.0), &"cloche": Color(1.0, 0.45, 0.3), &"brasier": Color(1.0, 0.45, 0.3), &"document": Color(0.95, 0.9, 0.75) }.get(kind, Color(1.0, 0.8, 0.45))
	_light = OmniLight3D.new()
	_light.light_color = accent
	_light.omni_range = 2.6
	_light.light_energy = 0.0
	if not kind in [&"buisson", &"malle"]:
		_piece("gem", Vector3.ZERO, Vector3(0.11, 0.18, 0.11), accent, _hint, 2.6)
		_hint.add_child(_light)
	_build_live()
	refresh(false)


func _process(delta: float) -> void:
	super(delta)
	if kind == &"cloche" and _bell_node:
		var ringing := fort.state == Fort.State.CONFINEMENT
		_toll += delta
		_bell_node.rotation.z = sin(_toll * 5.2) * 0.5 if ringing else move_toward(_bell_node.rotation.z, 0.0, delta)
		if ringing and fmod(_toll, 1.2) < delta and DisplayServer.get_name() != "headless":
			_voice.play()


# ---------------- interaction

func _set_label() -> void:
	label = ""
	match kind:
		&"cloche", &"brasier":
			var bell := kind == &"cloche"
			if fort.state == Fort.State.CONFINEMENT:
				label = "Arrêter la cloche" if bell else "Étouffer le brasier"
			elif fort.ready_to_free():
				label = "Faire sonner la cloche claire" if bell else "Allumer la flamme blanche"
			elif fort.alarm_works():
				label = "Couper la corde de la cloche" if bell else "Noyer le brasier"
		&"guet":
			if not fort.save["observe"]:
				label = "Observer les lieux"
			elif fort.state == Fort.State.LIBERE and not FortManager.destinations(fort).is_empty():
				label = "Voyager"
		&"coffre":
			if not index in fort.save["coffres"]:
				label = "Coffre verrouillé pendant l'alarme" if fort.state == Fort.State.CONFINEMENT else ("Ouvrir le grand coffre" if index == 0 else "Ouvrir le coffre")
		&"document":
			label = "Relire" if index in fort.save["documents"] else "Lire"
		&"relique", &"prisonnier":
			if not fort.save["prisonnier"]:
				label = "Prendre la relique" if kind == &"relique" else "Briser les chaînes"
		&"malle":
			label = "Se cacher"


func interact() -> bool:
	_set_label()
	if label == "":
		return false
	var lines: Dictionary = fort.data
	match kind:
		&"cloche", &"brasier":
			if fort.state == Fort.State.CONFINEMENT:
				fort.douse()
				QuestManager.message.emit("L'alarme se tait. La herse s'abaisse.")
			elif fort.ready_to_free():
				if _voice:
					_voice.play()
				fort.liberate()
			else:
				Sfx.play(self, &"garde")
				fort.mark("alarme")
				QuestManager.message.emit("La cloche ne sonnera plus." if kind == &"cloche" else "Le brasier est noyé : aucun signal ne partira.")
		&"guet":
			if not fort.save["observe"]:
				_synchronise()
			else:
				_travel()
		&"coffre":
			if fort.state == Fort.State.CONFINEMENT:
				return false
			var gift: Dictionary = FortManager.sheet["recompenses"]["coffre"]
			fort.mark("coffres", index)
			FortManager.add_loot(int(gift["fioles"]), int(gift["appats"]), lines["eclat"] if index == 0 else "")
			Sfx.play(self, &"arme")
			QuestManager.message.emit(("%s : ta vie s'allonge.\n" % lines["eclat"] if index == 0 else "") + "Fiole de braise +%d, cailloux sonnants +%d" % [gift["fioles"], gift["appats"]])
		&"document":
			var page: Dictionary = lines["documents"][index]
			var first: bool = not index in fort.save["documents"]
			fort.mark("documents", index)
			if first:
				Campaign.grant("fort_%s_doc%d" % [fort.id, index], int(FortManager.sheet["recompenses"]["document_xp"]))
			QuestManager.message.emit("%s\n« %s »" % [page["titre"], page["texte"]])
			if index == 0 and not fort.save["capitaine"]:
				QuestManager.message.emit("Faiblesse connue : %s\n%s peut être abattu par surprise." % [lines["capitaine"]["faiblesse"], lines["capitaine"]["nom"]])
		&"relique", &"prisonnier":
			fort.mark("prisonnier")
			Campaign.grant("fort_%s_prisonnier" % fort.id, int(FortManager.sheet["recompenses"]["prisonnier_xp"]))
			QuestManager.message.emit("%s\n« %s »" % [lines["prisonnier"]["nom"], lines["prisonnier"]["texte"]])
			if _captive:
				_captive.gesture(&"quest_complete")
				var gone := create_tween()
				gone.tween_interval(6.0)
				gone.tween_callback(func() -> void: _captive.visible = false)
		&"malle":
			var p := FortManager.player()
			if FortManager._unseen < float(FortManager.hiding["delai_sans_etre_vu_s"]) and ACQuestDirector.hunters() > 0:
				QuestManager.message.emit("On te voit : impossible de te cacher maintenant.")
				return false
			p.hide_in(self)
	refresh(true)
	return true


## Synchronisation : le lieu se dévoile, garnison et objectifs.
func _synchronise() -> void:
	fort.save["observe"] = true
	fort.discover() if fort.state == Fort.State.INCONNU else FortManager.save_game()
	ACQuestDirector.trigger_eagle_pulse(global_position)
	FortManager.fort_changed.emit(fort)
	var names := PackedStringArray()
	for g in fort.goals():
		if g["requis"]:
			names.append(g["texte"])
	QuestManager.message.emit("%s\n%s" % [fort.title(), " · ".join(names)])
	var p := FortManager.player()
	if DisplayServer.get_name() != "headless" and p:
		p.survey(global_position)


func _travel() -> void:
	var p := FortManager.player()
	if not FortManager.can_travel():
		QuestManager.message.emit("Trop de monde te cherche pour partir maintenant.")
		return
	var options: Array = []
	for f in FortManager.destinations(fort):
		options.append([f.title(), p.travel_to.bind(f)])
	p.hud.ask(options)


# ---------------- état visible

func _on_quest_event(_id: StringName) -> void:
	pass


func _on_quest_event_extra(_id: StringName, _value: Variant) -> void:
	pass


func refresh(_animated: bool) -> void:
	if _hint == null:
		return
	_set_label()
	var known: bool = fort.state != Fort.State.INCONNU
	_hint.visible = label != "" and known and not kind in [&"buisson", &"malle"] and not (kind == &"document" and index in fort.save["documents"]) and not (kind == &"guet" and fort.save["observe"])
	match kind:
		&"brasier":
			_fire_red.visible = fort.state == Fort.State.CONFINEMENT
			_fire_white.visible = fort.state == Fort.State.LIBERE
		&"cloche":
			_glow.visible = fort.state in [Fort.State.CONFINEMENT, Fort.State.LIBERE]
			_glow.light_color = Color(1.0, 0.25, 0.12) if fort.state == Fort.State.CONFINEMENT else Color(0.85, 0.92, 1.0)
		&"coffre":
			var open: bool = index in fort.save["coffres"]
			if _animated and open:
				create_tween().tween_property(_lid, ^"rotation:x", -1.9, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			else:
				_lid.rotation.x = -1.9 if open else 0.0
			_item.visible = not open
		&"relique":
			_item.visible = not fort.save["prisonnier"]
		&"prisonnier":
			_item.visible = not fort.save["prisonnier"]
			if _captive and not _animated:
				_captive.visible = not fort.save["prisonnier"]


# ---------------- fabrication

func _put(b: InteriorBuilder, shape: String, c: Vector3, size: Vector3, mat: String, rot := Vector3.ZERO) -> void:
	Kit._piece(b, Kit._at(position, rotation.y), shape, c, size, mat, rot)


func _block(b: InteriorBuilder, c: Vector3, size: Vector3) -> void:
	b.collide(position + Basis(Vector3.UP, rotation.y) * c, size, Vector3(0, rotation.y, 0))


func furnish(b: InteriorBuilder) -> void:
	match kind:
		&"brasier": # tripode de signal : socle, trois jambes de fer, grande corbeille
			_put(b, "prism", Vector3(0, 0.14, 0), Vector3(1.7, 0.28, 1.7), "trim")
			_put(b, "prism", Vector3(0, 0.36, 0), Vector3(1.2, 0.2, 1.2), "stone")
			for i in 3:
				var a := TAU * i / 3
				_put(b, "box", Vector3(cos(a) * 0.44, 1.1, sin(a) * 0.44), Vector3(0.11, 1.5, 0.11), "iron", Vector3(-sin(a) * 0.2, 0, cos(a) * 0.2))
				_put(b, "box", Vector3(cos(a) * 0.40, 0.9, sin(a) * 0.40), Vector3(0.08, 0.08, 0.74), "iron", Vector3(0, -a, 0))
			for i in 10:
				var a := TAU * i / 10
				_put(b, "box", Vector3(cos(a) * 0.62, 2.0, sin(a) * 0.62), Vector3(0.07, 0.62, 0.07), "iron", Vector3(sin(a) * 0.3, 0, -cos(a) * 0.3))
				_put(b, "box", Vector3(cos(a) * 0.7, 2.28, sin(a) * 0.7), Vector3(0.07, 0.08, 0.46), "iron", Vector3(0, -a, 0))
				_put(b, "box", Vector3(cos(a) * 0.54, 1.72, sin(a) * 0.54), Vector3(0.07, 0.08, 0.36), "iron", Vector3(0, -a, 0))
			_put(b, "prism", Vector3(0, 1.72, 0), Vector3(1.1, 0.1, 1.1), "iron")
			for i in 5:
				_put(b, "prism", Vector3(sin(i * 2.1) * 0.22, 1.98, cos(i * 1.7) * 0.22), Vector3(0.17, 0.8, 0.17), "wood", Vector3(PI / 2 - 0.2, i * 1.3, 0))
			_block(b, Vector3(0, 1.0, 0), Vector3(1.3, 2.0, 1.3))
		&"cloche": # beffroi de bois
			for x: float in [-0.8, 0.8]:
				_put(b, "box", Vector3(x, 1.5, 0), Vector3(0.2, 3.0, 0.2), "wood")
				_put(b, "box", Vector3(x, 0.12, 0), Vector3(0.26, 0.24, 1.3), "wood")
				for z: float in [-1.0, 1.0]:
					_put(b, "box", Vector3(x, 0.62, z * 0.36), Vector3(0.12, 1.15, 0.12), "wood", Vector3(-z * 0.6, 0, 0))
				_put(b, "box", Vector3(x * 0.68, 2.62, 0), Vector3(0.1, 0.8, 0.12), "wood", Vector3(0, 0, signf(x) * 0.75))
			_put(b, "box", Vector3(0, 2.95, 0), Vector3(2.1, 0.22, 0.26), "wood")
			for z: float in [-1.0, 1.0]:
				_put(b, "box", Vector3(0, 3.3, z * 0.3), Vector3(2.3, 0.07, 0.8), "roof", Vector3(z * 0.7, 0, 0))
			_block(b, Vector3(0, 1.4, 0), Vector3(1.9, 2.8, 0.7))
		&"guet": # mât de guet, aigle de bronze et longue-vue de laiton
			_put(b, "prism", Vector3(0, 0.12, 0), Vector3(1.0, 0.24, 1.0), "trim")
			_put(b, "prism", Vector3(0, 0.75, 0), Vector3(0.3, 1.1, 0.3), "stone")
			_put(b, "prism", Vector3(0, 1.34, 0), Vector3(0.46, 0.12, 0.46), "gold")
			_put(b, "prism", Vector3(0, 1.5, 0.1), Vector3(0.13, 0.62, 0.13), "gold", Vector3(PI / 2 - 0.12, 0, 0))
			_put(b, "prism", Vector3(0, 1.53, 0.42), Vector3(0.19, 0.12, 0.19), "gold", Vector3(PI / 2 - 0.12, 0, 0))
			_put(b, "cone", Vector3(0, 1.88, -0.06), Vector3(0.2, 0.36, 0.2), "gold")
			for x: float in [-1.0, 1.0]:
				_put(b, "box", Vector3(x * 0.27, 1.96, -0.08), Vector3(0.46, 0.05, 0.2), "gold", Vector3(0, x * 0.3, x * 0.5))
			_block(b, Vector3(0, 0.7, 0), Vector3(0.6, 1.4, 0.6))
		&"coffre":
			var w := 1.25 if index == 0 else 0.95
			_put(b, "box", Vector3(0, 0.27, 0), Vector3(w, 0.5, 0.62), "wood")
			for x: float in [-1.0, 0.0, 1.0]:
				_put(b, "box", Vector3(x * (w / 2 - 0.06), 0.27, 0), Vector3(0.09, 0.53, 0.66), "iron")
			_put(b, "box", Vector3(0, 0.03, 0), Vector3(w + 0.06, 0.07, 0.68), "iron")
			_put(b, "box", Vector3(0, 0.44, 0.33), Vector3(0.2, 0.2, 0.05), "gold")
			_block(b, Vector3(0, 0.35, 0), Vector3(w, 0.7, 0.62))
		&"document": # écritoire
			for x: float in [-0.32, 0.32]:
				_put(b, "box", Vector3(x, 0.42, 0), Vector3(0.09, 0.84, 0.4), "wood")
			_put(b, "box", Vector3(0, 0.88, 0), Vector3(0.95, 0.07, 0.6), "wood", Vector3(0.16, 0, 0))
			_put(b, "prism", Vector3(0.36, 1.0, -0.12), Vector3(0.09, 0.16, 0.09), "bone")
			_block(b, Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 0.5))
		&"relique":
			_put(b, "prism", Vector3(0, 0.12, 0), Vector3(1.0, 0.24, 1.0), "trim")
			_put(b, "prism", Vector3(0, 0.6, 0), Vector3(0.46, 0.8, 0.46), "stone")
			_put(b, "prism", Vector3(0, 1.04, 0), Vector3(0.72, 0.12, 0.72), "gold")
			_block(b, Vector3(0, 0.55, 0), Vector3(0.7, 1.1, 0.7))
		&"prisonnier": # poteau et anneau
			_put(b, "box", Vector3(0, 1.3, -0.45), Vector3(0.24, 2.6, 0.24), "wood")
			_put(b, "box", Vector3(0, 2.3, -0.45), Vector3(1.0, 0.16, 0.18), "wood")
			_put(b, "prism", Vector3(0, 0.05, -0.1), Vector3(1.5, 0.1, 1.5), "ruin")
			_block(b, Vector3(0, 1.0, -0.4), Vector3(0.5, 2.0, 0.5))
		&"malle": # grande malle de garnison, on s'y couche
			_put(b, "box", Vector3(0, 0.42, 0), Vector3(1.9, 0.8, 0.85), "wood")
			for x: float in [-0.8, 0.0, 0.8]:
				_put(b, "box", Vector3(x, 0.42, 0), Vector3(0.1, 0.84, 0.9), "iron")
			_put(b, "box", Vector3(0, 0.04, 0), Vector3(1.96, 0.08, 0.9), "iron")
			_block(b, Vector3(0, 0.5, 0), Vector3(1.9, 1.0, 0.85))
		&"buisson": # hautes herbes et branches : on y entre accroupi
			var leaf := "snow" if biome == &"neige" else ("grass" if biome == &"celeste" else "moss")
			for i in 46:
				var a := b.rng.randf() * TAU
				var r := sqrt(b.rng.randf()) * 1.15
				var h := b.rng.randf_range(0.75, 1.35) * (1.0 - r * 0.22)
				_put(b, "cone", Vector3(cos(a) * r, h / 2, sin(a) * r), Vector3(0.13, h, 0.13), "moss" if i % 3 else leaf, Vector3(b.rng.randf_range(-0.4, 0.4), a, b.rng.randf_range(-0.4, 0.4)))
			for i in 9:
				var a := TAU * i / 9
				_put(b, "rock", Vector3(cos(a) * 0.95, 0.24, sin(a) * 0.95), Vector3(0.62, 0.55, 0.62), leaf if i % 2 else "moss", Vector3(0, a, 0))


func _solid(on: Node3D, shape: String, c: Vector3, size: Vector3, family: String, rot := Vector3.ZERO) -> void:
	var m := MeshInstance3D.new()
	m.mesh = InteriorBuilder.unit_mesh(shape)
	m.position = c
	m.scale = size
	m.rotation = rot
	m.material_override = MaterialLibrary.decor(family if family in ["iron", "gold", "wood"] else "doux", biome, InteriorBuilder.COLORS[family], true)
	on.add_child(m)


func _build_live() -> void:
	match kind:
		&"brasier":
			for white: bool in [false, true]:
				var f := Flame.new()
				f.setup(1.9, Color(0.75, 0.88, 1.0) if white else Color(1.0, 0.32, 0.08), not white)
				f.position.y = 2.1
				f.visible = false
				_body.add_child(f)
				if white:
					_fire_white = f
				else:
					_fire_red = f
		&"cloche":
			_bell_node = Node3D.new()
			_bell_node.position.y = 2.84
			_body.add_child(_bell_node)
			_solid(_bell_node, "prism", Vector3(0, -0.12, 0), Vector3(0.12, 0.24, 0.12), "iron")
			_solid(_bell_node, "cone", Vector3(0, -0.55, 0), Vector3(0.95, 0.9, 0.95), "gold")
			_solid(_bell_node, "prism", Vector3(0, -1.0, 0), Vector3(1.02, 0.13, 1.02), "gold")
			_solid(_bell_node, "prism", Vector3(0, -1.12, 0), Vector3(0.18, 0.2, 0.18), "iron")
			_solid(_bell_node, "box", Vector3(0.5, -1.2, 0.16), Vector3(0.035, 1.6, 0.035), "wood")
			_voice = AudioStreamPlayer3D.new()
			_voice.stream = _bell(392.0)
			_voice.unit_size = 22.0
			add_child(_voice)
			_glow = OmniLight3D.new()
			_glow.omni_range = 9.0
			_glow.light_energy = 3.0
			_glow.position.y = 2.2
			_body.add_child(_glow)
		&"coffre":
			var w := 1.25 if index == 0 else 0.95
			_lid = Node3D.new()
			_lid.position = Vector3(0, 0.53, -0.31)
			_body.add_child(_lid)
			_solid(_lid, "box", Vector3(0, 0.08, 0.31), Vector3(w, 0.16, 0.62), "wood")
			_solid(_lid, "box", Vector3(0, 0.18, 0.31), Vector3(w * 0.98, 0.08, 0.4), "wood")
			for x: float in [-1.0, 0.0, 1.0]:
				_solid(_lid, "box", Vector3(x * (w / 2 - 0.06), 0.1, 0.31), Vector3(0.1, 0.26, 0.66), "iron")
			_item = Node3D.new()
			_body.add_child(_item)
		&"document":
			_item = Node3D.new()
			_body.add_child(_item)
			_solid(_item, "box", Vector3(-0.08, 0.93, 0.02), Vector3(0.36, 0.015, 0.46), "bone", Vector3(0.16, 0.12, 0))
			_solid(_item, "box", Vector3(0.12, 0.94, 0.0), Vector3(0.32, 0.015, 0.42), "bone", Vector3(0.16, -0.2, 0))
		&"relique":
			_item = Node3D.new()
			_body.add_child(_item)
			_piece("gem", Vector3(0, 1.38, 0), Vector3(0.26, 0.42, 0.26), Color(0.75, 0.9, 1.0), _item, 2.2)
		&"prisonnier":
			_captive = Being.new()
			_captive.kind = "erudit"
			_captive.position = Vector3(0, 0.1, 0.1)
			_body.add_child(_captive)
			_captive.gesture(&"quest_abandoned")
			_item = Node3D.new()
			_body.add_child(_item)
			for x: float in [-0.42, 0.42]:
				for i in 6:
					_solid(_item, "box", Vector3(x * (1.0 - i * 0.05), 2.2 - i * 0.16, -0.4 + i * 0.07), Vector3(0.07, 0.17, 0.03), "iron", Vector3(0, PI / 2 * (i % 2), 0))
		&"malle":
			_lid = Node3D.new()
			_body.add_child(_lid)
			_solid(_lid, "box", Vector3(0, 0.88, 0), Vector3(1.94, 0.12, 0.9), "wood")
			_solid(_lid, "box", Vector3(0, 0.97, 0), Vector3(1.9, 0.07, 0.6), "wood")
			for x: float in [-0.8, 0.0, 0.8]:
				_solid(_lid, "box", Vector3(x, 0.93, 0), Vector3(0.11, 0.2, 0.93), "iron")
