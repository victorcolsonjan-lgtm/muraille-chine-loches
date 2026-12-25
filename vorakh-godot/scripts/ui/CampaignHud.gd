class_name CampaignHud
extends Control
## Niveau, XP, acte, jauge de Convergence, objectif et santé ; cartons d'acte et de niveau ; écran titre et écran de fin.

const VIOLET := Color(0.68, 0.45, 1.0)
const GOLD := Color(1.0, 0.82, 0.5)

var player: Player

var _ring := Control.new()
var _state := _label(16)
var _goal := _label(18)
var _card := _label(40)
var _under := _label(20)
var _contract := _label(15)
var _call := _label(26)
var _call_left := 0.0
var _eye := ColorRect.new()
## Cendre dans les yeux, 0 à 1 ; retombe seule.
var ash := 0.0
var _ash := ColorRect.new()
var _compass := Compass.new()
var _fort := FortHud.new()
var _mission := MissionHud.new()
var _red := ColorRect.new()
var _page: Control
var _cards: Array[PackedStringArray] = []
var _hold := 0.0
var _shown := 0.0
var _mark := ObjectiveMark.new()
## La consigne et le niveau ne restent à l'écran que le temps d'être lus.
var _goal_left := 0.0
var _state_left := 0.0


static func _label(size_: int, center := false) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override(&"font_size", size_)
	l.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override(&"outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_red.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_red.color = Color(0.5, 0.0, 0.04, 0.0)
	_red.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_red)
	_ring.position = Vector2(28, 22)
	_ring.custom_minimum_size = Vector2(80, 80)
	_ring.mouse_filter = MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	add_child(_ring)
	_state.position = Vector2(124, 62)
	add_child(_state)
	_goal.position = Vector2(124, 32)
	_goal.modulate = GOLD
	add_child(_goal)
	_contract.position = Vector2(124, 88)
	add_child(_contract)
	_eye.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_eye.color = Color(0, 0, 0, 0)
	_eye.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_eye)
	_call.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_call.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	_call.offset_left = -400
	_call.offset_right = 400
	_call.offset_top = -250
	_call.modulate = GOLD
	add_child(_call)
	_ash.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ash.color = Color(0.13, 0.11, 0.10, 0)
	_ash.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_ash)
	move_child(_ash, 0)
	_mark.player = player
	add_child(_mark)
	add_child(_compass)
	_fort.player = player
	add_child(_fort)
	_mission.player = player
	add_child(_mission)
	_wire_combat()
	_wire_forts()
	_wire_mercenaries()
	_wire_missions()
	for l: Label in [_card, _under]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.modulate.a = 0.0
		add_child(l)
	_card.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	_card.offset_left = -480
	_card.offset_right = 480
	_card.offset_top = 170
	_card.modulate = Color(GOLD, 0.0)
	_under.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	_under.offset_left = -430
	_under.offset_right = 430
	_under.offset_top = 236
	Campaign.xp_gained.connect(func(n: int, _t: int) -> void:
		_state.text = "Niveau %d   +%d XP" % [Campaign.level(), n]
		_state_left = 4.0)
	Campaign.act_unlocked.connect(func(n: int) -> void: show_card("Chapitre %s" % _roman(n), Campaign.ACTS[n - 1]["title"]))
	Campaign.game_finished.connect(func(_e: StringName) -> void: _finish())


func _wire_combat() -> void:
	ACQuestDirector.contract_activated.connect(func(c: ACQuestContract) -> void: show_card(c.code_name, c.order_text()))
	ACQuestDirector.contract_completed.connect(func(c: ACQuestContract, gained: int, _gate: String) -> void: show_card("Contrat rempli", "%s   +%d XP" % [c.code_name, gained]))
	ACQuestDirector.contract_blocked.connect(func(why: String) -> void: QuestManager.message.emit(why))
	Campaign.region_calmed.connect(func(_r: StringName, gained: int) -> void: show_card("Région apaisée", "+%d XP" % gained))
	ACQuestDirector.chain_kill_window_opened.connect(func(n: int, _d: float) -> void: _say("Enchaîne   ×%d" % n, 3.6))
	ACQuestDirector.eagle_pulse_triggered.connect(func(_o: Vector3, color: Color, _r: float) -> void: _eye.color = Color(color, 0.32))


func _wire_forts() -> void:
	FortManager.fort_changed.connect(func(f: Fort) -> void:
		if f.state == Fort.State.DECOUVERT and not f.has_meta(&"annonce"):
			f.set_meta(&"annonce", true)
			show_card(f.title(), f.data["genre"])
		elif f.state == Fort.State.ALERTE:
			_say("On t'a vu", 2.0))
	FortManager.alarm_raised.connect(func(f: Fort) -> void: _say("L'alarme est donnée : %s" % ("fais taire la cloche" if f.data["alarme"] == "cloche" else "étouffe le brasier"), 4.0))
	FortManager.fort_freed.connect(func(f: Fort, xp: int) -> void: show_card("%s : libéré" % f.title(), "+%d XP" % xp))


func _wire_missions() -> void:
	MissionManager.mission_changed.connect(func(m: Mission) -> void:
		if m.state in [Mission.State.TAIL, Mission.State.WALK] and not m.has_meta(&"annonce"):
			m.set_meta(&"annonce", true)
			show_card(m.data["titre"], m.data["consigne"] + ".")
		elif m.state == Mission.State.OFF:
			m.remove_meta(&"annonce"))
	MissionManager.alliance_formed.connect(func(camp: String) -> void:
		var c: Dictionary = MissionManager.sheet["camps"][camp]
		show_card("Alliance : %s" % c["nom"], c["effet"]))


func _wire_mercenaries() -> void:
	MercenaryManager.bounty_level_changed.connect(func(n: int, _b: float) -> void:
		if n > 0:
			_say(["", "On parle de toi", "Ta tête est mise à prix", "La Compagnie te cherche", "Prime de sang", "Mort ou vif"][n], 2.6))
	MercenaryManager.mercenary_spawned.connect(func(m: MercenaryAI) -> void:
		var busy := Campaign.next_quest() != &"" and QuestManager.state_of(Campaign.next_quest()) == QuestData.State.ACTIVE
		show_card(m.data.display_name, ("Il interrompt ta quête. " if busy else "Il suit ta trace. ") + m.data.weaknesses))
	MercenaryManager.mercenary_defeated.connect(func(m: MercenaryAI, xp: int, trophy: String) -> void:
		var gains := PackedStringArray()
		if xp > 0:
			gains.append("+%d XP" % xp)
		if trophy != "":
			gains.append("%s : %s" % [trophy, m.data.trophy_effect])
		show_card("%s est tombé" % m.data.display_name, "   ".join(gains) if gains.size() else "Il ne lui restait rien à prendre."))


func _say(text: String, seconds: float) -> void:
	_call.text = text
	_call_left = seconds


static func _roman(n: int) -> String:
	return ["I", "II", "III", "IV", "V"][n - 1]


func show_card(title: String, text: String) -> void:
	_cards.append(PackedStringArray([title, text]))


func hurt() -> void:
	_red.color.a = 0.42


func fallen() -> void:
	_red.color.a = 0.9
	_cards.push_front(PackedStringArray(["Vaelen vacille", "Rien n'est perdu."]))
	_hold = 0.0


func is_blocking() -> bool:
	return _page != null


func _process(delta: float) -> void:
	_red.color.a = move_toward(_red.color.a, 0.0, delta * 0.55)
	ash = move_toward(ash, 0.0, delta * 0.8)
	_ash.color.a = move_toward(_ash.color.a, ash * 0.72, delta * 1.2)
	_compass.player = player
	_compass.visible = _page == null and size.x > 760
	_mark.visible = _page == null
	_fort.sheet_hidden = MissionManager.active != null
	_fort.visible = _page == null
	_mission.visible = _page == null
	_eye.color.a = move_toward(_eye.color.a, 0.0, delta * 0.3)
	_call_left -= delta
	var over_level: bool = player != null and player.combat.engaged() and DifficultyScaler.threat(player.combat.target.level, Campaign.level())["skull"]
	if over_level and _call_left <= 0.0:
		_say("Trop fort : fuis, ou brise sa garde", 0.3)
	_call.modulate.a = clampf(_call_left * 3.0, 0.0, 1.0)
	var c := ACQuestDirector.active_contract
	_contract.text = "%s : %s" % [c.code_name, c.order_text()] if c else ""
	_contract.modulate = Color(1.0, 0.55, 0.55)
	_hold -= delta
	if _hold <= 0.0 and not _cards.is_empty() and _page == null:
		_card.text = _cards[0][0]
		_under.text = _cards[0][1]
		_cards.remove_at(0)
		_hold = 5.0
	var alpha := clampf(minf(5.0 - _hold, _hold) * 1.6, 0.0, 1.0)
	_card.modulate.a = alpha
	_under.modulate.a = alpha
	_shown = move_toward(_shown, Campaign.convergence(), delta * 9.0)
	_ring.queue_redraw()
	_state_left -= delta
	_state.modulate.a = clampf(_state_left, 0.0, 1.0)
	var order := MissionManager.active.order() if MissionManager.active else Campaign.objective()
	if order != _goal.text or player.camera.sense > 0.0 or (player.hud.touch and player.hud.touch.more > 0.0):
		_goal.text = order
		_goal_left = 6.0
	_goal_left -= delta
	_goal.modulate = Color(GOLD, clampf(_goal_left, 0.0, 1.0))
	_goal.size.x = 0
	var small := size.x < 900
	_goal.add_theme_font_size_override(&"font_size", 15 if small else 18)


func _draw_ring() -> void:
	var c := Vector2(40, 40)
	_ring.draw_circle(c, 38, Color(0.03, 0.02, 0.06, 0.6))
	_ring.draw_arc(c, 34, 0, TAU, 48, Color(1, 1, 1, 0.14), 6.0, true)
	_ring.draw_arc(c, 34, -PI / 2, -PI / 2 + TAU * _shown / 100.0 + 0.001, 48, VIOLET, 6.0, true)
	var hp := clampf(player.hp / player.max_hp(), 0.0, 1.0) if player else 1.0
	if player and player.combat.axe.stamina < 99.0: # souffle, à la hache
		_ring.draw_arc(c, 14, -PI / 2, -PI / 2 + TAU * player.combat.axe.stamina / 100.0 + 0.001, 28, Color(0.55, 0.78, 0.45) if player.combat.axe.stamina > 20.0 else Color(0.85, 0.35, 0.2), 2.5, true)
	if player and player.combat.guard < 99.0: # garde de Vaelen
		_ring.draw_arc(c, 19, -PI / 2, -PI / 2 + TAU * player.combat.guard / 100.0 + 0.001, 32, Color(0.75, 0.85, 1.0), 2.5, true)
	_ring.draw_arc(c, 25, 0, TAU, 40, Color(0, 0, 0, 0.5), 5.0, true)
	_ring.draw_arc(c, 25, -PI / 2, -PI / 2 + TAU * hp + 0.001, 40, Color(0.86, 0.2, 0.18) if hp < 0.35 else Color(0.85, 0.62, 0.42), 5.0, true)
	var open := 2.0 + 7.0 * _shown / 100.0
	_ring.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -15), c + Vector2(open, 1), c + Vector2(1, 15), c + Vector2(-open, -1)]), VIOLET)


# ---- pages pleines : titre et fin

func title(on_play: Callable) -> void:
	var fresh := Campaign.xp() == 0 and Campaign.main_quests().all(func(q: StringName) -> bool: return QuestManager.state_of(q) == QuestData.State.NOT_STARTED)
	var play := func(new_: bool) -> void:
		if new_ and not fresh:
			Campaign.new_game()
			get_tree().reload_current_scene.call_deferred()
			return
		_close_page()
		on_play.call()
	var open_ := func() -> void:
		_close_page()
		prologue(on_play)
	var buttons: Array = [["Commencer", open_]] if fresh else [["Continuer", play.bind(false)], ["Revoir l'ouverture", open_], ["Nouvelle partie", play.bind(true)]]
	_open_page("VORAKH", "La Convergence", "", buttons)


## L'ouverture filmée, puis le jeu.
func prologue(on_play: Callable) -> void:
	var film := Prologue.new()
	film.player = player
	film.finished.connect(func() -> void:
		_page = null
		_goal_left = 6.0
		if DisplayServer.get_name() != "headless" and not DisplayServer.is_touchscreen_available():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		on_play.call())
	(get_parent() as QuestHud).menus.add_child(film)
	_page = film


func _finish() -> void:
	await get_tree().create_timer(9.0).timeout
	var e: Dictionary = Campaign.ENDINGS[Campaign.ending()]
	Narrator.on("fin", Campaign.ending())
	var again := ["Nouvelle partie", func() -> void:
		Campaign.new_game()
		get_tree().reload_current_scene.call_deferred()]
	_open_page(e["title"], "Fin", e["text"], [["Ce qu'ils sont devenus", func() -> void: _open_page(e["title"], "Après", Campaign.epilogue(), [["Continuer à explorer", _close_page], again])], ["Continuer à explorer", _close_page], again])


func _open_page(title_: String, sub: String, text: String, buttons: Array) -> void:
	_close_page()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_page = Control.new()
	_page.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	back.color = Color(0.015, 0.01, 0.03, 0.82)
	_page.add_child(back)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = SIZE_EXPAND_FILL
	center.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 760
	box.add_theme_constant_override(&"separation", 12)
	center.add_child(box)
	var a := _label(20, true)
	a.text = sub
	a.modulate = VIOLET
	var t := _label(58, true)
	t.text = title_
	t.modulate = GOLD
	var p := _label(19, true)
	p.text = text
	p.visible = text != ""
	p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for l: Label in [t, a, p]:
		box.add_child(l)
	for q: Array in buttons:
		var button := Button.new()
		button.text = q[0]
		button.custom_minimum_size = Vector2(320, 54)
		button.size_flags_horizontal = SIZE_SHRINK_CENTER
		button.pressed.connect(q[1])
		box.add_child(button)
	(get_parent() as QuestHud).menus.add_child(_page)
	(box.get_child(3) as Button).grab_focus.call_deferred()


func _close_page() -> void:
	if _page:
		_page.queue_free()
		_page = null
		if DisplayServer.get_name() != "headless" and not DisplayServer.is_touchscreen_available():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
