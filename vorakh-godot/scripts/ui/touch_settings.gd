class_name TouchSettings
extends Control
## Réglages des commandes : curseurs, déplacement des boutons, retour aux valeurs d'origine. Bouton « Réglages » ou F10.

const PAGES := {
	"Commandes": { "zone_morte": "Zone morte du manche", "sensibilite": "Sensibilité du manche", "taille": "Taille des boutons", "opacite": "Opacité des boutons", "vibrations": "Vibrations", "musique": "Musique", "voix": "Voix", "effets": "Bruitages" },
	"Caméra": { "regard_x": "Vitesse gauche-droite (°/px)", "regard_y": "Vitesse haut-bas (°/px)", "lissage": "Vivacité (bas : plus doux)", "recul": "Distance", "suivi": "La caméra suit la marche", "aide": "Aide à la visée", "camera": "Secousses et effets" },
	"Carnet": {},
}
## Trois allures toutes prêtes : vitesse horizontale, verticale, vivacité.
const FEELS := { "Doux": [0.15, 0.11, 9.0], "Normal": [0.22, 0.16, 12.0], "Vif": [0.32, 0.23, 18.0] }

var player: Player
## Déplacement des boutons en cours : on les fait glisser à l'écran.
var arranging := false
var page := "Commandes"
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
	_box.add_theme_constant_override(&"separation", 4)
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
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	for name_: String in PAGES:
		tabs.add_child(_button(name_, func() -> void:
			page = name_
			_fill(), name_ == page))
	_box.add_child(tabs)
	for id: String in PAGES[page]:
		var row := HBoxContainer.new()
		var name_ := Label.new()
		name_.text = PAGES[page][id]
		name_.custom_minimum_size.x = 280
		var bar := HSlider.new()
		bar.name = id
		bar.min_value = MobileInputComponent.LIMITS[id].x
		bar.max_value = MobileInputComponent.LIMITS[id].y
		bar.step = 0.01
		bar.value = player.touch.values[id]
		bar.custom_minimum_size = Vector2(300, 40)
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
	if page == "Carnet": # tout ce que l'écran de jeu n'affiche plus
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(700, 300)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var text := Label.new()
		text.text = Campaign.journal()
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size.x = 680
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(text)
		_box.add_child(scroll)
	if page == "Caméra":
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override(&"separation", 12)
		for feel: String in FEELS:
			var same: bool = range(3).all(func(i: int) -> bool: return is_equal_approx(player.touch.values[["regard_x", "regard_y", "lissage"][i]], FEELS[feel][i]))
			row.add_child(_button(feel, func() -> void:
				for i in 3:
					player.touch.put(["regard_x", "regard_y", "lissage"][i], FEELS[feel][i])
				_fill(), same))
		for q: Array in [["inverser_x", "Inverser ↔"], ["inverser_y", "Inverser ↕"]]:
			row.add_child(_button(q[1], func() -> void:
				player.touch.put(q[0], 0.0 if player.touch.values[q[0]] > 0.5 else 1.0)
				_fill(), player.touch.values[q[0]] > 0.5))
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


func _button(text: String, act: Callable, lit := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(120, 46)
	b.pressed.connect(act)
	if lit:
		b.add_theme_color_override(&"font_color", Color(1.0, 0.78, 0.42))
	return b


func _arrange(on: bool) -> void:
	arranging = on
	_panel.visible = not on
	_done.visible = on
	_warn.visible = on


func _process(_delta: float) -> void:
	if arranging and player.hud.touch:
		var o := player.touch.overlaps(player.hud.touch.area())
		_warn.text = "Fais glisser les boutons." if o.is_empty() else "« %s » et « %s » se chevauchent." % o[0]
