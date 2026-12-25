class_name TouchPad
extends Control
## Commandes tactiles : manche à gauche, regard à droite, boutons du pouce. Tailles, places et zone morte viennent de
## MobileInputComponent (player.touch). Chaque appui agit dans l'événement même, sans attendre l'image suivante.

const STICK := 90.0
## Boutons où la durée de pression compte.
const HELD: Array[String] = ["Garde", "Esquive", "Lourd"]

var player: Player
var _move_id := -1
var _look_id := -1
var _origin := Vector2.ZERO
var _raw := Vector2.ZERO
var _on := {} # doigt -> bouton
var _glow := {} # bouton -> éclat restant
var _drag := ""
## « Plus » ouvert : secondes restantes avant qu'il se referme.
var more := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


## Partie de l'écran hors encoche et barre d'accueil.
func area() -> Rect2:
	var all := Rect2(Vector2.ZERO, size)
	var screen := Vector2(DisplayServer.window_get_size())
	if not OS.has_feature("mobile") or screen.x < 1.0:
		return all
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var k := size / screen
	return all.intersection(Rect2(safe.position * k, safe.size * k)) if safe.has_area() else all


func _spot(id: String) -> Vector2:
	return player.touch.spot(id, area())


## Seuls les boutons utiles sur le moment sont à l'écran ; « Plus » montre les autres.
func shown(id: String) -> bool:
	if more > 0.0 or player.hud.settings.arranging or id == "Plus" or id in _on.values():
		return true
	if player.horse:
		return id == "Agir" or id == "Saut"
	var fight := player._knight.sheath.state != SwordSheath.State.HOLSTERED or player.combat.lock_on.on()
	match id:
		"Lame", "Esquive", "Saut": return true
		"Agir": return player.hud.prompt.text != ""
		"Lourd", "Garde", "Cible", "Épée": return fight
		"Bas": return player.crouched or FortManager.fort_at(player.global_position) != null
		"Fiole": return FortManager.vials > 0 and player.hp < player.max_hp() * 0.6
	return false


func _at(p: Vector2) -> String:
	var best := ""
	var near := 1.0
	for id: String in MobileInputComponent.BASE:
		if not shown(id):
			continue
		var k := p.distance_to(_spot(id)) / (player.touch.radius(id) * 1.12) # un peu de marge pour le pouce
		if k < near:
			near = k
			best = id
	return best


func _input(event: InputEvent) -> void:
	if player.hud.settings.arranging:
		_arrange(event)
		return
	if player.hud.is_choosing():
		_release_all()
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_press_at(t.index, t.position)
		else:
			_lift(t.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _move_id:
			_raw = (d.position - _origin) / STICK
			if _raw.length() > 1.25: # le manche suit le pouce qui s'éloigne : le retour reste immédiat
				_origin = d.position - _raw.normalized() * STICK * 1.25
			_raw = _raw.limit_length(1.0)
		elif d.index == _look_id:
			player._look(d.relative * 0.005)
	player.touch_move = player.touch.shape(_raw)
	queue_redraw()


func _press_at(finger: int, p: Vector2) -> void:
	var id := _at(p)
	if id != "":
		_on[finger] = id
		_glow[id] = 1.0
		_press(id)
		get_viewport().set_input_as_handled()
	elif p.x < size.x * 0.42:
		if _move_id < 0:
			_move_id = finger
			_origin = p
	elif _look_id < 0:
		_look_id = finger


func _lift(finger: int) -> void:
	if finger == _move_id:
		_move_id = -1
		_raw = Vector2.ZERO
	if finger == _look_id:
		_look_id = -1
	if _on.has(finger):
		var id: String = _on[finger]
		_on.erase(finger)
		if id in HELD:
			_unpress(id)


func _release_all() -> void:
	for finger: int in _on.keys():
		_lift(finger)
	_move_id = -1
	_look_id = -1
	_raw = Vector2.ZERO
	player.touch_move = Vector2.ZERO


## L'application passe en arrière-plan : aucun bouton ne reste enfoncé.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and player:
		_release_all()


func _press(id: String) -> void:
	player.touch.buzz(8, 0.35)
	match id:
		"Plus": more = 0.0 if more > 0.0 else 6.0
		"Agir": player.use()
		"Lame": player.attack()
		"Lourd": player.press_heavy()
		"Garde": player.guard()
		"Aigle": player.eagle()
		"Esquive": player.press_dodge()
		"Cible": player.lock_target()
		"Place": player.go_home()
		"Bas": player.crouch()
		"Appât": player.throw_lure()
		"Fiole": player.drink()
		"Épée": player.switch_stance()
		"Dos": player.switch_back()
		"Réglages": player.hud.open_settings()
		"Saut":
			Input.action_press(&"vk_jump")
			get_tree().create_timer(0.1).timeout.connect(func() -> void: Input.action_release(&"vk_jump"))


func _unpress(id: String) -> void:
	match id:
		"Garde": player.combat.release_guard()
		"Esquive": player.combat.dodger.release()
		"Lourd": player.combat.release_heavy()


func _arrange(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_drag = _at(event.position) if event.pressed else ""
	elif event is InputEventScreenDrag and _drag != "":
		player.touch.move_to(_drag, event.position, area())
	queue_redraw()


func _process(delta: float) -> void:
	if _on.is_empty():
		more -= delta
	for id: String in _glow.keys():
		_glow[id] -= 0.0 if id in _on.values() else delta * 5.0
		if _glow[id] <= 0.0:
			_glow.erase(id)
	queue_redraw()


func _draw() -> void:
	if player.hud.is_choosing() and not player.hud.settings.arranging:
		return
	var font := get_theme_default_font()
	var a: float = player.touch.values["opacite"]
	for id: String in MobileInputComponent.BASE:
		if not shown(id):
			continue
		var lit: float = _glow.get(id, 0.0)
		if id == "Cible" and player.combat.lock_on.on():
			lit = maxf(lit, 0.6)
		if id == "Esquive" and player.combat.dodger.counter_left > 0.0:
			lit = maxf(lit, 0.4)
		var at := _spot(id)
		var r := player.touch.radius(id) * (1.0 - 0.08 * lit) - 3.0
		draw_circle(at, r, Color(0.05, 0.04, 0.09, a).lerp(Color(1.0, 0.72, 0.35, minf(1.0, a + 0.25)), lit * 0.55))
		draw_arc(at, r, 0, TAU, 40, Color(1, 0.86, 0.6, minf(1.0, a + 0.1 + lit * 0.5)), 2.0 + lit * 2.0, true)
		var px := int((14 if id in MobileInputComponent.SMALL else 18) * float(player.touch.values["taille"]))
		draw_string(font, at + Vector2(-70, px * 0.35), id, HORIZONTAL_ALIGNMENT_CENTER, 140, px, Color(1, 1, 1, minf(1.0, a + 0.4)))
	var base := _origin if _move_id >= 0 else Vector2(area().position.x + 140, area().end.y - 140)
	draw_arc(base, STICK, 0, TAU, 48, Color(1, 1, 1, a * 0.6), 3.0, true)
	draw_arc(base, STICK * float(player.touch.values["zone_morte"]), 0, TAU, 24, Color(1, 1, 1, a * 0.35), 1.5, true)
	draw_circle(base + _raw * STICK * 0.8, 36, Color(1, 0.86, 0.6, a * (1.0 if _move_id >= 0 else 0.7)))
