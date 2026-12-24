class_name TouchPad
extends Control
## Commandes tactiles : manche à gauche, regard à droite, quatre boutons.

const R := 62.0
const BUTTONS := { "Agir": Vector2(-90, -230), "Lame": Vector2(-90, -92), "Lourd": Vector2(-214, -62), "Esquive": Vector2(-206, -186), "Garde": Vector2(-330, -100), "Saut": Vector2(-316, -222), "Place": Vector2(-60, 40), "Aigle": Vector2(-140, 40), "Bas": Vector2(-220, 40), "Appât": Vector2(-300, 40), "Fiole": Vector2(-380, 40), "Épée": Vector2(-460, 40) }
const SMALL: Array[String] = ["Place", "Aigle", "Bas", "Appât", "Fiole", "Épée"]

var player: Player
var _move_id := -1
var _look_id := -1
var _guard_id := -1
var _origin := Vector2.ZERO
var _stick := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _spot(id: String) -> Vector2:
	var p: Vector2 = BUTTONS[id]
	return Vector2(size.x + p.x, p.y if p.y > 0 else size.y + p.y)


func _input(event: InputEvent) -> void:
	if player.hud.is_choosing():
		_release()
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if not t.pressed:
			if t.index == _move_id:
				_move_id = -1
				_stick = Vector2.ZERO
			if t.index == _look_id:
				_look_id = -1
			if t.index == _guard_id:
				_guard_id = -1
				player.combat.release_guard()
		else:
			for id: String in BUTTONS:
				if t.position.distance_to(_spot(id)) < (34.0 if id in SMALL else R):
					if id == "Garde":
						_guard_id = t.index
					_press(id)
					get_viewport().set_input_as_handled()
					return
			if t.position.x < size.x * 0.42:
				_move_id = t.index
				_origin = t.position
			else:
				_look_id = t.index
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _move_id:
			_stick = ((d.position - _origin) / 90.0).limit_length(1.0)
		elif d.index == _look_id:
			player._look(d.relative * 0.005)
	player.touch_move = _stick
	queue_redraw()


func _release() -> void:
	_move_id = -1
	_look_id = -1
	_stick = Vector2.ZERO
	player.touch_move = Vector2.ZERO
	if _guard_id >= 0:
		_guard_id = -1
		player.combat.release_guard()


func _press(id: String) -> void:
	match id:
		"Agir": player.use()
		"Lame": player.attack()
		"Lourd": player.attack(true)
		"Garde": player.guard()
		"Aigle": player.eagle()
		"Esquive": player.dodge()
		"Place": player.go_home()
		"Bas": player.crouch()
		"Appât": player.throw_lure()
		"Fiole": player.drink()
		"Épée": player.switch_stance()
		"Saut":
			Input.action_press(&"vk_jump")
			get_tree().create_timer(0.1).timeout.connect(func() -> void: Input.action_release(&"vk_jump"))


func _draw() -> void:
	var font := get_theme_default_font()
	for id: String in BUTTONS:
		var r := 30.0 if id in SMALL else R - 6
		draw_circle(_spot(id), r, Color(0.05, 0.04, 0.09, 0.45))
		draw_arc(_spot(id), r, 0, TAU, 40, Color(1, 0.86, 0.6, 0.55), 2.0, true)
		draw_string(font, _spot(id) + Vector2(-60, 6), id, HORIZONTAL_ALIGNMENT_CENTER, 120, 17 if not id in SMALL else 13, Color(1, 1, 1, 0.85))
	var base := _origin if _move_id >= 0 else Vector2(130, size.y - 130)
	draw_arc(base, 78, 0, TAU, 48, Color(1, 1, 1, 0.25), 3.0, true)
	draw_circle(base + _stick * 70, 34, Color(1, 0.86, 0.6, 0.35))
