class_name QuestHud
extends CanvasLayer
## Suivi de quête, invite d'interaction, messages et choix. Lit le QuestManager, ne décide de rien.

@onready var tracker: Label = $Tracker
@onready var prompt: Label = $Prompt
@onready var caption: Label = $Caption
@onready var panel: PanelContainer = $Choice
@onready var choice_box: VBoxContainer = $Choice/Box
@onready var veil: ColorRect = $Veil

var campaign := CampaignHud.new()
var touch: TouchPad
var lock_mark := LockMark.new()
var settings := TouchSettings.new()
## Calque 5 : menus, choix, réglages. Il bloque les commandes ; le reste de l'affichage (calque 4) laisse passer les doigts.
var menus := CanvasLayer.new()
var _quest_id: StringName
var _queue: PackedStringArray = []
var _hold := 0.0


func _ready() -> void:
	var order := CameraProfile.of("calques")
	layer = order["HUD"]
	menus.name = "Menus"
	menus.layer = order["Menus"]
	add_child(menus)
	panel.reparent(menus, false)
	for passive: Control in [tracker, prompt, caption, veil]:
		passive.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.hide()
	veil.modulate.a = 0.0
	caption.text = ""
	QuestManager.message.connect(func(text: String) -> void: _queue.append(text))
	QuestManager.reward_granted.connect(func(_id: StringName, r: Dictionary) -> void: _queue.append("%s\n%s" % [r["label"], r["text"]]))
	QuestManager.choice_requested.connect(_on_choice_requested)
	campaign.player = get_parent() as Player
	add_child(campaign)
	lock_mark.player = campaign.player
	add_child(lock_mark)
	settings.player = campaign.player
	menus.add_child(settings)
	if DisplayServer.is_touchscreen_available():
		get_window().content_scale_factor = 1.2 # textes et boutons lisibles sur un téléphone
		touch = TouchPad.new()
		touch.player = campaign.player
		var floor_ := CanvasLayer.new()
		floor_.name = "TouchPad_Camera"
		floor_.layer = order["TouchPad_Camera"]
		add_child(floor_)
		floor_.add_child(touch)


func _process(delta: float) -> void:
	_hold -= delta
	if _hold <= 0.0:
		if _queue.is_empty():
			caption.modulate.a = move_toward(caption.modulate.a, 0.0, delta * 2.0)
		else:
			caption.text = _queue[0]
			_queue.remove_at(0)
			caption.modulate.a = 1.0
			_hold = clampf(caption.text.length() * 0.055, 2.5, 8.0)
	var near := (get_parent() as Player).nearest_quest()
	if near != &"":
		_quest_id = near
	if _quest_id == &"" or not QuestManager.quests.has(_quest_id):
		tracker.text = ""
	elif QuestManager.state_of(_quest_id) == QuestData.State.ACTIVE:
		tracker.text = "%s\n%s" % [QuestManager.quests[_quest_id].title, QuestManager.progress_text(_quest_id)]
	elif QuestManager.state_of(_quest_id) == QuestData.State.RESOLVED:
		tracker.text = "%s\nRésolue" % QuestManager.quests[_quest_id].title
	else:
		tracker.text = ""


func set_prompt(text: String) -> void:
	prompt.text = "" if text == "" or is_choosing() else ("" if touch else "E   ") + text


func announce(place: String) -> void:
	_queue.append(place)


func is_choosing() -> bool:
	return panel.visible or campaign.is_blocking() or settings.visible


func open_settings() -> void:
	if not is_choosing():
		settings.open()


func hurt() -> void:
	campaign.hurt()


func fallen() -> void:
	campaign.fallen()


func flash() -> void:
	veil.modulate.a = 1.0
	create_tween().tween_property(veil, ^"modulate:a", 0.0, 0.7)


## Menu simple : [[texte, action], ...]
func ask(options: Array) -> void:
	for child in choice_box.get_children():
		choice_box.remove_child(child)
		child.queue_free()
	for q: Array in options + [["Pas maintenant", func() -> void: pass]]:
		var button := Button.new()
		button.text = q[0]
		button.custom_minimum_size = Vector2(460, 48)
		button.pressed.connect(func() -> void:
			_close()
			(q[1] as Callable).call())
		choice_box.add_child(button)
	panel.show()
	(choice_box.get_child(0) as Button).grab_focus.call_deferred()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_choice_requested(quest_id: StringName, _anchor: StringName, options: Array) -> void:
	for child in choice_box.get_children():
		choice_box.remove_child(child)
		child.queue_free()
	for option: Dictionary in options:
		var button := Button.new()
		button.text = option["label"]
		button.custom_minimum_size = Vector2(460, 52)
		button.pressed.connect(func() -> void:
			_close()
			QuestManager.choose(quest_id, StringName(option["id"])))
		choice_box.add_child(button)
	var later := Button.new()
	later.text = "Pas maintenant"
	later.flat = true
	later.pressed.connect(_close)
	choice_box.add_child(later)
	panel.show()
	(choice_box.get_child(choice_box.get_child_count() - options.size() - 1) as Button).grab_focus.call_deferred()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close() -> void:
	panel.hide()
	if DisplayServer.get_name() != "headless" and touch == null:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
