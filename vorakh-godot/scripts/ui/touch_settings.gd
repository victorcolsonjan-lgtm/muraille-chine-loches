class_name TouchSettings
extends Control
## Réglages des commandes : curseurs, déplacement des boutons, retour aux valeurs d'origine. Bouton « Réglages » ou F10.

const NAMES := { "zone_morte": "Zone morte du manche", "sensibilite": "Sensibilité du manche", "regard": "Vitesse du regard", "taille": "Taille des boutons", "opacite": "Opacité des boutons", "vibrations": "Vibrations", "camera": "Mouvements de caméra", "musique": "Musique" }

var player: Player
## Déplacement des boutons en cours : on les fait glisser à l'écran.
var arranging := false
var _panel := PanelContainer.new()
var _box := VBoxContainer.new()
var _done := Button.new()
var _warn := Label.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.05, 0.055, 0.07, 0.95)
	back.set_content_margin_all(22)
	_panel.add_theme_stylebox_override(&"panel", back)
	_panel.set_anchors_and_offsets_preset(PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_panel)
	_box.add_theme_constant_override(&"separation", 8)
	_panel.add_child(_box)
	_done.text = "Terminé"
	_done.custom_minimum_size = Vector2(220, 60)
	_done.set_anchors_and_offsets_preset(PRESET_CENTER)
	_done.pressed.connect(func() -> void: _arrange(false))
	add_child(_done)
	_warn.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	_warn.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_warn.offset_top = 130
	_warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_warn)


func open() -> void:
	_fill()
	show()
	_arrange(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	player.touch.save()
	arranging = false
	hide()
	if DisplayServer.get_name() != "headless" and player.hud.touch == null:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _fill() -> void:
	for n in _box.get_children():
		_box.remove_child(n)
		n.queue_free()
	for id: String in NAMES:
		var row := HBoxContainer.new()
		var name_ := Label.new()
		name_.text = NAMES[id]
		name_.custom_minimum_size.x = 250
		var bar := HSlider.new()
		bar.name = id
		bar.min_value = MobileInputComponent.LIMITS[id].x
		bar.max_value = MobileInputComponent.LIMITS[id].y
		bar.step = 0.01
		bar.value = player.touch.values[id]
		bar.custom_minimum_size = Vector2(300, 44)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var said := Label.new()
		said.custom_minimum_size.x = 64
		said.text = "%.2f" % bar.value
		bar.value_changed.connect(func(v: float) -> void:
			player.touch.put(id, v)
			said.text = "%.2f" % v
			if id == "vibrations":
				player.touch.buzz(30))
		for n: Control in [name_, bar, said]:
			row.add_child(n)
		_box.add_child(row)
	var last := HBoxContainer.new()
	last.alignment = BoxContainer.ALIGNMENT_CENTER
	last.add_theme_constant_override(&"separation", 12)
	var acts := [["Fermer", close], ["Graphismes : " + MobileGraphicsManager.NAMES[MobileGraphicsManager.tier], func() -> void:
		MobileGraphicsManager.cycle()
		_fill()], ["Valeurs d'origine", func() -> void:
		player.touch.reset_all()
		_fill()]]
	if player.hud.touch:
		acts.insert(1, ["Déplacer les boutons", func() -> void: _arrange(true)])
	for q: Array in acts:
		var b := Button.new()
		b.text = q[0]
		b.custom_minimum_size = Vector2(150, 52)
		b.pressed.connect(q[1])
		last.add_child(b)
	_box.add_child(last)


func _arrange(on: bool) -> void:
	arranging = on
	_panel.visible = not on
	_done.visible = on
	_warn.visible = on


func _process(_delta: float) -> void:
	if arranging and player.hud.touch:
		var o := player.touch.overlaps(player.hud.touch.area())
		_warn.text = "Fais glisser les boutons." if o.is_empty() else "« %s » et « %s » se chevauchent." % o[0]
