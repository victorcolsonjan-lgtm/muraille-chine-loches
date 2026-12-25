class_name Prologue
extends Control
## L'ouverture : une bande sonore (voix, vent, coups, cloche) et des plans calés sur elle, puis la caméra du jeu, sans coupure.
## Plans et phrases : data/narration.json, clé « ouverture ». Repères : « monde », ou « joueur » (x à droite, z derrière lui).

signal finished

var player: Player
var time := 0.0
var shot := -1
var _sheet: Dictionary = Narrator.sheet["ouverture"]
var _cam := Camera3D.new()
var _sound := AudioStreamPlayer.new()
var _black := ColorRect.new()
var _line: Label
## Les plans, chacun ouvert un peu avant une phrase : la bande peut être refaite sans recaler l'image.
var _shots: Array = _sheet["plans"].map(func(s: Dictionary) -> Dictionary: return s.merged({ "a": float(_sheet["phrases"][s["phrase"]]["a"]) - float(s["avance"]) if s.has("phrase") else 0.0 }))
var _home: Camera3D
## Revu en cours de partie : Vaelen revient devant la porte le temps du film, puis reprend sa place.
var _back := Vector3.INF
var _back_yaw := 0.0
var _frozen: Array[Node] = []
## Ceux qu'on voit dans le film : la fille, le monstre, les morts. « scene » d'un plan : nom -> [x, y, z, angle, taille].
var _cast: Dictionary[String, Node3D] = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	if player.global_position.distance_to(World.START) > 1.0:
		_back = player.global_position
		_back_yaw = player.rotation.y
		player.global_position = World.START
		player.set_yaw(0.0)
	for g in get_tree().get_nodes_in_group(&"ghosts"): # personne n'entre dans le champ, personne n'attaque
		if (g as Node).process_mode != PROCESS_MODE_DISABLED and (g as Node3D).visible:
			_frozen.append(g)
			g.process_mode = PROCESS_MODE_DISABLED
			(g as Node3D).visible = false
	for who: String in ["elia", "monstre", "mort_a", "mort_b"]:
		var body: Node3D = Elia.new() if who == "elia" else Being.new()
		if body is Being:
			(body as Being).kind = { "monstre": "observateur", "mort_a": "revenant", "mort_b": "neige" }[who]
		body.top_level = true
		body.visible = false
		player.add_child(body)
		_cast[who] = body
	_home = player.get_viewport().get_camera_3d()
	player.add_child(_cam)
	_cam.top_level = true
	_cam.global_transform = _home.global_transform
	_cam.far = _home.far
	_cam.make_current()
	_show_game(false)
	_black.color = Color.BLACK
	_black.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_black.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_black)
	for low: bool in [false, true]: # bandes de cinéma
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(PRESET_FULL_RECT)
		if low:
			bar.anchor_top = 0.9
		else:
			bar.anchor_bottom = 0.1
		add_child(bar)
	_line = CampaignHud._label(24, true)
	_line.set_anchors_preset(PRESET_BOTTOM_WIDE)
	_line.anchor_top = 0.77
	_line.anchor_bottom = 0.89
	_line.anchor_left = 0.14
	_line.anchor_right = 0.86
	_line.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_line)
	var skip := Button.new()
	skip.text = "Passer"
	skip.flat = true
	skip.modulate.a = 0.6
	skip.custom_minimum_size = Vector2(120, 52)
	skip.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	skip.offset_left = -150
	skip.offset_right = -30
	skip.offset_top = 14
	skip.pressed.connect(end)
	add_child(skip)
	_sound.stream = load(Narrator.AUDIO % _sheet["audio"])
	_sound.bus = &"Voix"
	add_child(_sound)
	_sound.play()


func _show_game(on: bool) -> void:
	player.hud.visible = on
	if player.hud.touch:
		player.hud.touch.visible = on
		for layer in player.hud.touch.find_children("*", "CanvasLayer", true, false):
			(layer as CanvasLayer).visible = on


func _process(delta: float) -> void:
	time += delta
	if _sound.playing and absf(_sound.get_playback_position() - time) > 0.25: # l'image suit le son, jamais l'inverse
		time = _sound.get_playback_position()
	var text := ""
	for p: Dictionary in _sheet["phrases"]:
		if time >= float(p["a"]) - 0.1 and time < float(p["a"]) + float(p["duree"]) + 0.7:
			text = p["texte"]
	_line.text = text
	_frame()
	if time >= float(_sheet["duree"]) - 1.6:
		end()


func _frame() -> void:
	var shots := _shots
	var i := 0
	while i + 1 < shots.size() and time >= float(shots[i + 1]["a"]):
		i += 1
	var s: Dictionary = shots[i]
	var stop: float = shots[i + 1]["a"] if i + 1 < shots.size() else float(_sheet["duree"]) - 1.6
	shot = i
	var k := clampf((time - float(s["a"])) / (stop - float(s["a"])), 0.0, 1.0)
	var dark := 0.0
	if s.get("noir", false):
		dark = 1.0
	else: # ouverture et fermeture en fondu
		dark = maxf(1.0 - (time - float(s["a"])) / float(s.get("fondu", 0.7)), 1.0 - (stop - time) / 0.5 if i + 1 < shots.size() else 0.0)
	_black.color.a = clampf(dark, 0.0, 1.0)
	if s.get("noir", false):
		return
	var scene: Dictionary = s.get("scene", {})
	for who in _cast:
		_cast[who].visible = scene.has(who)
		if scene.has(who):
			var at: Array = scene[who]
			_cast[who].global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(at[3])).scaled(Vector3.ONE * float(at[4])), Vector3(at[0], at[1], at[2]))
	WorldSky.film = lerpf(s.get("faille", 1.0), s.get("faille_fin", s.get("faille", 1.0)), smoothstep(0.1, 0.6, k))
	var from := _point(s, "de")
	var to := _point(s, "vers")
	var eye := from.lerp(to, k)
	var aim := _point(s, "vise").lerp(_point(s, "vise_fin") if s.has("vise_fin") else _point(s, "vise"), k)
	var pose := Transform3D(Basis(), eye).looking_at(aim, Vector3.UP)
	var fov := lerpf(float(s.get("champ", 50)), float(s.get("champ_fin", s.get("champ", 50))), k)
	if s.get("rejoint", false): # dernier plan : on glisse jusqu'à la caméra du jeu
		var w := smoothstep(0.25, 1.0, k)
		pose = pose.interpolate_with(_home.global_transform, w)
		fov = lerpf(fov, _home.fov, w)
	_cam.global_transform = pose
	_cam.fov = fov


func _point(s: Dictionary, key: String) -> Vector3:
	var v := Vector3(s[key][0], s[key][1], s[key][2])
	return player.global_transform * v if s.get("repere", "monde") == "joueur" else v


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		end()


func end() -> void:
	if is_queued_for_deletion():
		return
	_home.make_current()
	_cam.queue_free()
	WorldSky.film = -1.0
	for who in _cast:
		_cast[who].queue_free()
	_show_game(true)
	for g in _frozen:
		if is_instance_valid(g):
			g.process_mode = PROCESS_MODE_INHERIT
			(g as Node3D).visible = true
	if _back != Vector3.INF:
		player.global_position = _back
		player.set_yaw(_back_yaw)
		player.hud.flash()
	var tail := _sound # le dernier coup finit de résonner dans le jeu
	if time > float(_sheet["duree"]) - 4.0:
		tail.reparent(player)
		tail.finished.connect(tail.queue_free)
	queue_free()
	finished.emit()
