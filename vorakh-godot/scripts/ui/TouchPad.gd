class_name TouchPad
extends Control
## Commandes tactiles : manche à gauche, regard à droite, boutons du pouce. Tailles, places et zone morte viennent de
## MobileInputComponent (player.touch). Chaque appui agit dans l'événement même, sans attendre l'image suivante.

const STICK := 90.0
## Boutons où la durée de pression compte.
const HELD: Array[String] = ["Garde", "Esquive", "Lourd"]
## Touches de combat : elles partent à l'appui. Les autres attendent que le doigt se lève sans avoir glissé.
const INSTANT: Array[String] = ["Lame", "Garde", "Esquive", "Lourd"]
const SLIDE := 16.0
## Regard : radians par unité d'écran. Un demi-écran fait à peu près un quart de tour.
const LOOK := Vector2(0.0021, 0.0015)
## Pousser le pouce franchement hors de l'anneau fait courir ; dedans, Vaelen marche.
const RUN_OUT := 1.35
const RUN_KEEP := 0.8
const ART := "res://textures/touches/%s.png"

var player: Player
var _move_id := -1
var _look_id := -1
var _origin := Vector2.ZERO
var _raw := Vector2.ZERO
var _on := {} # doigt -> bouton
var _glow := {} # bouton -> éclat restant
var _drag := ""
var _from := {} # doigt -> point d'appui
var _slid := {} # doigt -> il a glissé : c'est un regard, plus une touche
var _look_left := Vector2.ZERO
var _run := false
var _dropping := false
var _art := {}
## « Plus » ouvert : secondes restantes avant qu'il se referme.
var more := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for id: String in MobileInputComponent.BASE.keys() + ["socle", "pommeau", "braise"]:
		_art[id] = load(ART % id.to_lower().replace("é", "e").replace("â", "a"))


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
		var k := p.distance_to(_spot(id)) / (player.touch.radius(id) * (1.1 if id in INSTANT else 1.0)) # un peu de marge pour le pouce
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
			if _raw.length() > RUN_OUT:
				_run = true
				_origin = d.position - _raw.normalized() * STICK * RUN_OUT # le manche suit le pouce : le retour reste immédiat
			elif _raw.length() < RUN_KEEP:
				_run = false
			_raw = _raw.limit_length(1.0)
		elif d.index == _look_id:
			_look_left += d.relative * LOOK
		elif _on.has(d.index): # glisser depuis une touche tourne la caméra
			if not _slid.has(d.index) and d.position.distance_to(_from[d.index]) > SLIDE:
				_slid[d.index] = true
			if _slid.has(d.index):
				_look_left += d.relative * LOOK
	player.touch_move = _stick()
	queue_redraw()


func _press_at(finger: int, p: Vector2) -> void:
	var id := _at(p)
	if id != "":
		_on[finger] = id
		_glow[id] = 1.0
		_from[finger] = p
		if id in INSTANT:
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
		_run = false
	if finger == _look_id:
		_look_id = -1
	if _on.has(finger):
		var id: String = _on[finger]
		_on.erase(finger)
		if id in HELD:
			_unpress(id)
		elif not id in INSTANT and not _slid.has(finger) and not _dropping:
			_press(id)
		_slid.erase(finger)
		_from.erase(finger)


## Manche utile : la marche s'arrête au bord de l'anneau, la course commence au-delà.
func _stick() -> Vector2:
	var out := player.touch.shape(_raw)
	return out.normalized() if _run and out.length() > 0.5 else out.limit_length(0.9)


func _release_all() -> void:
	_dropping = true # interrompu : rien ne se déclenche
	for finger: int in _on.keys():
		_lift(finger)
	_dropping = false
	_look_left = Vector2.ZERO
	_run = false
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
	if _look_left.length() > 0.00005: # le regard glisse au lieu de sauter
		var part := _look_left * (1.0 - exp(-delta * 26.0))
		_look_left -= part
		player._look(part)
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
	var a := minf(1.0, float(player.touch.values["opacite"]) + 0.3)
	for id: String in MobileInputComponent.BASE:
		if not shown(id):
			continue
		var lit: float = _glow.get(id, 0.0)
		if id == "Cible" and player.combat.lock_on.on():
			lit = maxf(lit, 0.7)
		if id == "Esquive" and player.combat.dodger.counter_left > 0.0:
			lit = maxf(lit, 0.5)
		var at := _spot(id)
		var r := player.touch.radius(id) * (1.0 - 0.07 * lit)
		_stamp(id, at, r, Color(1, 1, 1, a).lerp(Color(1.35, 1.2, 1.05, 1.0), lit))
		if lit > 0.0:
			_stamp("braise", at, r * 1.16, Color(1, 1, 1, lit))
		if more > 0.0 or player.hud.settings.arranging: # les noms, quand on cherche une touche
			var px := int(13 * float(player.touch.values["taille"]))
			var under := at + Vector2(-70, r + px * 0.75)
			draw_string_outline(font, under, id, HORIZONTAL_ALIGNMENT_CENTER, 140, px, 5, Color(0.04, 0.02, 0.02, 0.9))
			draw_string(font, under, id, HORIZONTAL_ALIGNMENT_CENTER, 140, px, Color(1.0, 0.88, 0.66))
	var held := _move_id >= 0
	var base := _origin if held else Vector2(area().position.x + 140, area().end.y - 172)
	_stamp("socle", base, STICK * 1.12, Color(1, 1, 1, a * (0.9 if held else 0.55)))
	if _run:
		_stamp("braise", base, STICK * 1.3, Color(1, 1, 1, 0.8))
	_stamp("pommeau", base + _raw * STICK * (1.0 if _run else 0.72), 40, Color(1, 1, 1, a * (1.0 if held else 0.7)))


func _stamp(id: String, at: Vector2, r: float, tint: Color) -> void:
	draw_texture_rect(_art[id], Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, tint)
