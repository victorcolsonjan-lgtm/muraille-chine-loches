extends Node
## Musique du jeu : « Nuit rouge peur », en boucle sans trou, d'une région à l'autre.
## Basse en exploration, elle monte quand Vaelen est poursuivi et s'efface sous les paroles.

const TRACK := preload("res://audio/nuit_rouge_peur.ogg")
## Le morceau s'éteint avant sa fin : la reprise commence ici, par-dessus la chute.
const LOOP_AT := 129.0
const BLEND := 5.0
## Décibels selon le moment (le morceau est enregistré fort).
const LEVELS := { &"calme": -5.0, &"danger": -1.0, &"paroles": -17.0 }
## L'air de chaque région : vent, gouttes, lave, plaintes… (audio/ambiance, faites par tools/voix/faire_sons.py).
const AIR := { &"place": &"neige" }
const AIR_DB := -9.0
## Le danger s'installe vite et retombe lentement.
const HOLD := 6.0

var mood := &"calme"
var loops := 0
var voices: Array[AudioStreamPlayer] = []

var _now := 0
var _level := -60.0
var _blend := 1.0
var _alarm := 0.0
var _player: Player
var air := &""
var airs := {} ## nom -> lecteur
var _last_tick := -1000


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS # la musique ne s'arrête pas avec le jeu
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, &"Musique")
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, &"Effets")
	_wire()
	for i in 2:
		var v := AudioStreamPlayer.new()
		v.stream = TRACK
		v.bus = &"Musique"
		v.volume_db = -60.0
		add_child(v)
		voices.append(v)


func _process(delta: float) -> void:
	if not is_instance_valid(_player) or not _player.is_inside_tree():
		_player = get_tree().get_first_node_in_group(&"player") as Player
		if _player == null:
			_level = move_toward(_level, -60.0, delta * 30.0)
			_breathe(delta, &"")
			_mix()
			return
	# ralentis d'exécution : la musique garde son temps
	delta /= maxf(Engine.time_scale, 0.01)
	mood = _read(delta)
	_breathe(delta, _air_here())
	_level = lerpf(maxf(_level, -26.0), LEVELS[mood], 1.0 - exp(-delta * (2.2 if mood != &"calme" else 0.7)))
	if not voices[_now].playing:
		voices[_now].play()
	elif voices[_now].get_playback_position() >= LOOP_AT:
		_now = 1 - _now
		voices[_now].play()
		_blend = 0.0
		loops += 1
	_blend = minf(1.0, _blend + delta / BLEND)
	_mix()


## Les moments du jeu qui s'entendent : boutons, étapes, quêtes, sceaux brisés, niveaux.
func _wire() -> void:
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is BaseButton:
			(n as BaseButton).pressed.connect(func() -> void: Sfx.ui(get_tree(), &"clic")))
	QuestManager.quest_started.connect(func(_i: StringName) -> void: _tick())
	QuestManager.quest_progressed.connect(func(_i: StringName) -> void: _tick())
	QuestManager.quest_advanced.connect(func(_i: StringName, _s: int) -> void: _tick())
	QuestManager.quest_resolved.connect(func(id: StringName, _c: StringName) -> void:
		_last_tick = Time.get_ticks_msec()
		Sfx.ui(get_tree(), &"sceau" if id in Campaign.main_quests() else &"quete"))
	Campaign.level_up.connect(func(_n: int) -> void:
		await get_tree().create_timer(2.2).timeout
		Sfx.ui(get_tree(), &"niveau"))


## Une étape franchie sonne une seule fois, même si deux nouvelles arrivent ensemble.
func _tick() -> void:
	if Time.get_ticks_msec() - _last_tick > 400:
		_last_tick = Time.get_ticks_msec()
		Sfx.ui(get_tree(), &"etape")


func _air_here() -> StringName:
	var world := get_tree().get_first_node_in_group(&"world") as World
	if world == null:
		return &"neige"
	var inside := world.current.monument_id if world.current else ""
	var key := world._look_for(world.current)
	Sfx.ground = &"bois" if inside == "tour_balise" else (&"neige" if inside == "cite_neige" or (inside == "" and key == &"place") else &"pierre")
	return &"nef" if inside == "cathedrale" else AIR.get(key, key)


## Une ambiance se fond dans la suivante. Sous un toit, elle recule.
func _breathe(delta: float, wanted: StringName) -> void:
	air = wanted
	if wanted != &"" and not airs.has(wanted) and ResourceLoader.exists("res://audio/ambiance/%s.ogg" % wanted):
		var v := AudioStreamPlayer.new()
		var s: AudioStreamOggVorbis = load("res://audio/ambiance/%s.ogg" % wanted)
		s.loop = true
		v.stream = s
		v.bus = &"Effets"
		v.volume_db = -60.0
		add_child(v)
		airs[wanted] = v
	for id: StringName in airs:
		var v: AudioStreamPlayer = airs[id]
		var goal := db_to_linear(AIR_DB - (5.0 if mood == &"paroles" else 0.0)) if id == wanted else 0.0
		var now := move_toward(db_to_linear(v.volume_db), goal, delta * 0.16)
		v.volume_db = linear_to_db(maxf(now, 0.001))
		if goal > 0.0 and not v.playing:
			v.play()
		elif goal == 0.0 and now <= 0.001 and v.playing:
			v.stop()


func _read(delta: float) -> StringName:
	_alarm -= delta
	if ACQuestDirector.hunters() > 0:
		_alarm = HOLD
	if _player.hud.is_choosing() or Narrator.speaking():
		return &"paroles"
	if _alarm > 0.0:
		return &"danger"
	if get_tree().get_nodes_in_group(&"missions").any(func(m: Node) -> bool: return m is Mission and (m as Mission).listening()):
		return &"paroles"
	return &"calme"


func _mix() -> void:
	var wish := float(_player.touch.values["musique"]) if is_instance_valid(_player) else 1.0
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Musique"), linear_to_db(maxf(wish, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Effets"), linear_to_db(maxf(float(_player.touch.values["effets"]) if is_instance_valid(_player) else 1.0, 0.0001)))
	voices[_now].volume_db = _level + linear_to_db(maxf(sin(_blend * PI / 2.0), 0.001))
	voices[1 - _now].volume_db = _level + linear_to_db(maxf(cos(_blend * PI / 2.0), 0.001))
	if _blend >= 1.0 and voices[1 - _now].playing:
		voices[1 - _now].stop()
