class_name InteractableAnchor
extends Area3D
## Point d'interaction : montre un indice quand il compte, et transmet l'action au QuestManager.

@export var quest_id: StringName
@export var anchor_id: StringName
@export var label := "Examiner"
## being (personnage, voir being_kind), prism, brazier, vial, plaque, rune, marker, book, npc, jar, valve, crest, crystal, bell, scroll, stone, lectern, part
@export var look := "book"
@export var being_kind := ""
@export var accent := Color(1.0, 0.72, 0.32)
## Fréquence jouée à l'interaction (énigmes sonores), 0 pour aucune.
@export var note_hz := 0.0

var _hint: Node3D
var _top := 2.15
var _light: OmniLight3D
var _body: Node3D
var _voice: AudioStreamPlayer3D
var _time := randf() * TAU
var giver: NpcMotion
var _flame: Node3D


func _ready() -> void:
	add_to_group(&"interactables")
	collision_layer = 0
	collision_mask = 0
	_build_look()
	_hint = Node3D.new()
	_hint.position.y = _top
	add_child(_hint)
	if look == "being": # une ampoule au-dessus de ceux qui ont une quête à confier
		_piece("gem", Vector3(0, 0.02, 0), Vector3(0.17, 0.2, 0.17), Color(1.0, 0.86, 0.42), _hint, 3.4)
		_piece("prism", Vector3(0, -0.2, 0), Vector3(0.16, 0.12, 0.16), Color(0.5, 0.42, 0.3), _hint)
		_piece("prism", Vector3(0, -0.29, 0), Vector3(0.1, 0.07, 0.1), Color(0.3, 0.26, 0.2), _hint)
	else:
		_piece("gem", Vector3.ZERO, Vector3(0.16, 0.26, 0.16), accent, _hint, 3.0)
	_light = OmniLight3D.new()
	_light.light_color = accent
	_light.omni_range = 4.5
	_light.light_energy = 1.4
	_hint.add_child(_light)
	if note_hz != 0.0: # négatif : cloche fêlée, courte et fausse
		_voice = AudioStreamPlayer3D.new()
		_voice.stream = _bell(note_hz)
		_voice.unit_size = 14.0
		add_child(_voice)
	for sig: Signal in [QuestManager.quest_started, QuestManager.quest_progressed, QuestManager.quest_abandoned]:
		sig.connect(_on_quest_event)
	QuestManager.quest_advanced.connect(_on_quest_event_extra)
	QuestManager.quest_resolved.connect(_on_quest_event_extra)
	refresh(false)


func _process(delta: float) -> void:
	if not _hint.visible:
		return
	_time += delta
	_hint.position.y = _top + sin(_time * 2.0) * 0.12
	_hint.rotation.y = _time
	_light.light_energy = 1.3 + sin(_time * 3.0) * 0.4


## Hauteur de son repère.
func top() -> float:
	return _top


## Appelé par le joueur.
func interact() -> bool:
	if _voice:
		_voice.play()
	return QuestManager.interact(quest_id, anchor_id)


func _on_quest_event(id: StringName) -> void:
	if id == quest_id:
		refresh(true)


func _on_quest_event_extra(id: StringName, _value: Variant) -> void:
	if id == quest_id:
		refresh(true)


## Met l'ancre en accord avec l'état sauvegardé.
func refresh(animated: bool) -> void:
	_hint.visible = QuestManager.is_target(quest_id, anchor_id)
	if look in ["valve", "crest", "stone", "prism", "lantern"]:
		var angle := QuestManager.align_position(quest_id, anchor_id) * PI / 2.0
		var dial := _body.get_node_or_null(^"Dial") as Node3D
		if dial:
			if animated:
				create_tween().tween_property(dial, ^"rotation:z", -angle, 0.35).set_trans(Tween.TRANS_BACK)
			else:
				dial.rotation.z = -angle
	elif look in ["jar", "scroll", "part", "vial"]:
		_body.visible = not _collected()
	elif look == "brazier":
		_flame.visible = _collected()


func _collected() -> bool:
	if not QuestManager.quests.has(quest_id):
		return false
	var quest := QuestManager.quests[quest_id]
	for i in quest.steps.size():
		if quest.steps[i]["type"] == "collect" and anchor_id in quest.steps[i]["targets"]:
			if QuestManager.step_index(quest_id) > i:
				return true
			return QuestManager.step_index(quest_id) == i \
				and QuestManager.state_of(quest_id) == QuestData.State.ACTIVE \
				and not QuestManager.is_target(quest_id, anchor_id)
	return false


func _piece(kind: String, at: Vector3, size: Vector3, color: Color, parent: Node3D = null, glow := 0.0, tilt := Vector3.ZERO) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = InteriorBuilder.unit_mesh(kind)
	piece.position = at
	piece.scale = size
	piece.rotation = tilt
	piece.material_override = InteriorBuilder.glow_material(color, glow) if glow > 0.0 else InteriorBuilder.plain_material(color)
	(parent if parent else _body).add_child(piece)


func _build_look() -> void:
	_body = Node3D.new()
	add_child(_body)
	var stone := Color(0.36, 0.37, 0.4)
	var wood := Color(0.32, 0.2, 0.12)
	var iron := Color(0.14, 0.14, 0.16)
	match look:
		"being":
			giver = NpcMotion.new()
			giver.setup(being_kind, quest_id)
			add_child(giver)
			_top = 3.0 if being_kind == "tour" else 2.65
			var wall := StaticBody3D.new()
			var col := CollisionShape3D.new()
			var form := CapsuleShape3D.new()
			form.radius = 0.35
			form.height = 1.8
			col.shape = form
			col.position.y = 0.9
			wall.add_child(col)
			add_child(wall)
		"prism":
			_piece("box", Vector3(0, 0.5, 0), Vector3(0.7, 1.0, 0.7), stone)
			var axle := Node3D.new()
			axle.name = "Dial"
			axle.position = Vector3(0, 1.65, 0)
			_body.add_child(axle)
			_piece("crystal", Vector3.ZERO, Vector3(0.6, 1.3, 0.6), accent, axle, 1.0)
			_piece("gem", Vector3(0, 0.75, 0), Vector3(0.12, 0.2, 0.12), Color.WHITE, axle, 3.0)
			for k in 3:
				_piece("prism", Vector3(0, 1.05 + k * 0.6, 0), Vector3(0.9 - k * 0.15, 0.06, 0.9 - k * 0.15), Color(0.6, 0.46, 0.2))
		"brazier":
			_piece("prism", Vector3(0, 0.12, 0), Vector3(1.0, 0.24, 1.0), stone)
			_piece("prism", Vector3(0, 0.5, 0), Vector3(0.36, 0.7, 0.36), stone)
			_piece("cone", Vector3(0, 0.85, 0), Vector3(1.3, 0.8, 1.3), iron, null, 0.0, Vector3(PI, 0, 0))
			_flame = Flame.new()
			(_flame as Flame).setup(1.0, Color(1.0, 0.55, 0.2), false)
			_flame.position.y = 1.2
			_body.add_child(_flame)
			_flame.visible = false
		"vial":
			_piece("box", Vector3(0, 0.4, 0), Vector3(0.6, 0.8, 0.5), wood)
			_piece("prism", Vector3(0, 0.98, 0), Vector3(0.22, 0.36, 0.22), accent, null, 0.8)
			_piece("prism", Vector3(0, 1.22, 0), Vector3(0.1, 0.14, 0.1), Color(0.75, 0.65, 0.5))
		"plaque":
			_piece("box", Vector3(0, 0.75, 0), Vector3(1.0, 1.5, 0.28), stone, null, 0.0, Vector3(-0.08, 0, 0))
			_piece("box", Vector3(0, 0.95, 0.15), Vector3(0.74, 0.74, 0.08), Color(0.5, 0.38, 0.2), null, 0.0, Vector3(-0.08, 0, 0))
			for k in 4:
				_piece("box", Vector3(0, 1.2 - k * 0.15, 0.2), Vector3(0.5 - 0.08 * (k % 2), 0.035, 0.03), accent, null, 0.8)
		"rune":
			_piece("prism", Vector3(0, 0.1, 0), Vector3(1.7, 0.2, 1.7), stone)
			_piece("spire", Vector3(0, 1.0, 0), Vector3(0.5, 1.7, 0.5), stone.darkened(0.25))
			for k in 6:
				var a := k * TAU / 6
				_piece("box", Vector3(cos(a) * 0.6, 0.23, sin(a) * 0.6), Vector3(0.3, 0.04, 0.07), accent, null, 2.2, Vector3(0, -a, 0))
			_piece("gem", Vector3(0, 1.95, 0), Vector3(0.2, 0.34, 0.2), accent, null, 2.4)
		"shadow": # silhouette couchée sur les dalles ; elle s'éloigne de son ancre vers +Z
			_top = 1.7
			var ink := Color(0.015, 0.008, 0.03)
			for q: Array in [[Vector3(0, 0.03, 0.7), Vector3(0.16, 0.02, 1.5)], [Vector3(0.26, 0.03, 0.62), Vector3(0.16, 0.02, 1.4)], [Vector3(0.13, 0.03, 1.9), Vector3(0.6, 0.02, 1.3)], [Vector3(0.62, 0.03, 1.9), Vector3(0.13, 0.02, 1.1)], [Vector3(-0.34, 0.03, 2.0), Vector3(0.13, 0.02, 1.2)]]:
				_piece("box", q[0], q[1], ink)
			_piece("prism", Vector3(0.13, 0.03, 2.8), Vector3(0.44, 0.02, 0.56), ink)
			_piece("box", Vector3(0.7, 0.032, 1.2), Vector3(0.3, 0.02, 0.4), accent, null, 1.6)
			for e: float in [-0.09, 0.09]:
				_piece("prism", Vector3(0.13 + e, 0.045, 2.84), Vector3(0.07, 0.02, 0.07), accent, null, 3.0)
		"lantern":
			_piece("prism", Vector3(0, 0.15, 0), Vector3(1.0, 0.3, 1.0), stone)
			for e: float in [-0.75, 0.75]:
				_piece("box", Vector3(e, 1.0, 0), Vector3(0.1, 2.0, 0.14), Color(0.55, 0.42, 0.2))
			var axle2 := Node3D.new()
			axle2.name = "Dial"
			axle2.position = Vector3(0, 1.6, 0)
			_body.add_child(axle2)
			_piece("box", Vector3.ZERO, Vector3(1.5, 0.08, 0.08), Color(0.55, 0.42, 0.2), axle2)
			for y: float in [-0.46, 0.46]:
				_piece("prism", Vector3(0, y, 0), Vector3(0.7, 0.1, 0.7), Color(0.6, 0.46, 0.22), axle2)
			_piece("cone", Vector3(0, 0.68, 0), Vector3(0.7, 0.36, 0.7), Color(0.6, 0.46, 0.22), axle2)
			for k in 4:
				_piece("box", Vector3(cos(k * PI / 2), 0, sin(k * PI / 2)) * 0.3, Vector3(0.05, 0.9, 0.05), Color(0.6, 0.46, 0.22), axle2)
			_piece("cone", Vector3(0, -0.05, 0), Vector3(0.26, 0.66, 0.26), accent, axle2, 3.0)
		"marker":
			_piece("prism", Vector3(0, 0.6, 0), Vector3(0.28, 1.2, 0.28), stone)
			_piece("prism", Vector3(0, 1.26, 0), Vector3(0.5, 0.14, 0.5), Color(0.55, 0.42, 0.2))
			_piece("gem", Vector3(0, 1.5, 0), Vector3(0.12, 0.2, 0.12), accent, null, 1.8)
		"book", "lectern":
			_piece("prism", Vector3(0, 0.5, 0), Vector3(0.35, 1.0, 0.35), wood)
			_piece("box", Vector3(0, 1.08, 0), Vector3(0.75, 0.08, 0.55), wood, null, 0.0, Vector3(0.35, 0, 0))
			_piece("box", Vector3(-0.16, 1.16, 0.01), Vector3(0.3, 0.05, 0.4), Color(0.82, 0.76, 0.6), null, 0.0, Vector3(0.35, 0, 0.1))
			_piece("box", Vector3(0.16, 1.16, 0.01), Vector3(0.3, 0.05, 0.4), Color(0.82, 0.76, 0.6), null, 0.0, Vector3(0.35, 0, -0.1))
		"npc":
			_piece("cone", Vector3(0, 0.75, 0), Vector3(0.85, 1.5, 0.7), Color(0.2, 0.22, 0.3))
			_piece("prism", Vector3(0, 1.35, 0), Vector3(0.6, 0.35, 0.42), Color(0.26, 0.28, 0.36))
			_piece("rock", Vector3(0, 1.7, 0), Vector3(0.3, 0.36, 0.32), Color(0.75, 0.6, 0.48))
			_piece("cone", Vector3(0, 1.88, -0.03), Vector3(0.5, 0.42, 0.5), Color(0.16, 0.17, 0.24))
			_piece("prism", Vector3(0.48, 0.95, 0.15), Vector3(0.06, 1.9, 0.06), wood)
			_piece("gem", Vector3(0.48, 1.95, 0.15), Vector3(0.12, 0.18, 0.12), accent, null, 2.5)
		"jar":
			_piece("prism", Vector3(0, 0.32, 0), Vector3(0.5, 0.6, 0.5), Color(0.5, 0.3, 0.17))
			_piece("cone", Vector3(0, 0.75, 0), Vector3(0.5, 0.3, 0.5), Color(0.56, 0.34, 0.2))
			_piece("prism", Vector3(0, 0.88, 0), Vector3(0.22, 0.12, 0.22), accent, null, 1.0)
		"valve", "crest", "stone":
			var back := iron if look == "valve" else stone
			_piece("box", Vector3(0, 0.6, -0.12), Vector3(0.7, 1.2, 0.35), back)
			var dial := Node3D.new()
			dial.name = "Dial"
			dial.position = Vector3(0, 1.4, 0.1)
			_body.add_child(dial)
			_piece("prism", Vector3.ZERO, Vector3(1.05, 0.14, 1.05), back.lightened(0.1), dial, 0.0, Vector3(PI / 2, 0, 0))
			if look == "valve":
				for k in 4:
					_piece("box", Vector3(cos(k * PI / 2), sin(k * PI / 2), 0) * 0.33 + Vector3(0, 0, 0.1), Vector3(0.14, 0.14, 0.12), Color(0.55, 0.32, 0.16), dial)
			# l'aiguille lumineuse donne la position, lisible de loin
			_piece("gem", Vector3(0, 0.3, 0.12), Vector3(0.16, 0.34, 0.1), accent, dial, 2.2)
		"crystal":
			for k in 5:
				var a := k * TAU / 5
				_piece("crystal", Vector3(cos(a) * 0.22, 0.45, sin(a) * 0.22), Vector3(0.22, 0.6 + 0.35 * (k % 3), 0.22), accent, null, 0.9, Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35))
			_piece("crystal", Vector3(0, 0.75, 0), Vector3(0.36, 1.5, 0.36), accent, null, 1.3)
		"bell":
			for x: float in [-0.5, 0.5]:
				_piece("box", Vector3(x, 1.0, 0), Vector3(0.12, 2.0, 0.14), wood)
			_piece("box", Vector3(0, 2.0, 0), Vector3(1.25, 0.14, 0.18), wood)
			_piece("cone", Vector3(0, 1.45, 0), Vector3(0.75, 0.85, 0.75), Color(0.62, 0.45, 0.2))
			_piece("prism", Vector3(0, 1.02, 0), Vector3(0.82, 0.12, 0.82), Color(0.7, 0.52, 0.24))
			_piece("gem", Vector3(0, 0.92, 0), Vector3(0.14, 0.2, 0.14), accent, null, 1.5)
		"scroll":
			_piece("box", Vector3(0, 0.35, 0), Vector3(0.8, 0.7, 0.6), stone)
			_piece("prism", Vector3(0, 0.78, 0), Vector3(0.14, 0.7, 0.14), Color(0.85, 0.77, 0.58), null, 0.0, Vector3(0, 0.4, PI / 2))
			_piece("prism", Vector3(0, 0.78, 0), Vector3(0.17, 0.1, 0.17), accent, null, 1.2, Vector3(0, 0.4, PI / 2))
		"part":
			_piece("box", Vector3(0, 0.3, 0), Vector3(0.9, 0.6, 0.7), iron)
			_piece("prism", Vector3(0, 0.75, 0), Vector3(0.55, 0.22, 0.55), Color(0.62, 0.42, 0.2), null, 0.0, Vector3(0.4, 0, 0.3))
			_piece("gem", Vector3(0, 0.95, 0), Vector3(0.18, 0.26, 0.18), accent, null, 2.0)
		_:
			push_warning("Apparence d'ancre inconnue : " + look)


## Petite cloche synthétisée : pas de fichier audio à fournir.
static func _bell(hz: float) -> AudioStreamWAV:
	const RATE := 22050
	var cracked := hz < 0.0
	hz = absf(hz)
	var data := PackedByteArray()
	data.resize(RATE * 2 * 2)
	for i in RATE * 2:
		var t := float(i) / RATE
		var s := sin(TAU * hz * t) * exp(-t * 2.2) + 0.45 * sin(TAU * hz * 2.76 * t) * exp(-t * 4.0) + 0.25 * sin(TAU * hz * 5.4 * t) * exp(-t * 7.0)
		if cracked:
			s = (s + 0.7 * sin(TAU * hz * 1.09 * t) + 0.3 * sin(TAU * hz * 3.3 * t)) * exp(-t * 9.0)
		data.encode_s16(i * 2, int(clampf(s * 0.45 * minf(1.0, t * 200.0), -1, 1) * 32000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav
