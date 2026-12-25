extends Node
## Musique du jeu : « Nuit rouge peur », en boucle sans trou, d'une région à l'autre.
## Basse en exploration, elle monte quand Vaelen est poursuivi et s'efface sous les paroles.

const TRACK := preload("res://audio/nuit_rouge_peur.ogg")
## Le morceau s'éteint avant sa fin : la reprise commence ici, par-dessus la chute.
const LOOP_AT := 129.0
const BLEND := 5.0
## Décibels selon le moment (le morceau est enregistré fort).
const LEVELS := { &"calme": -12.0, &"danger": -6.0, &"paroles": -27.0 }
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


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS # la musique ne s'arrête pas avec le jeu
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, &"Musique")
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
			_mix()
			return
	# ralentis d'exécution : la musique garde son temps
	delta /= maxf(Engine.time_scale, 0.01)
	mood = _read(delta)
	_level = lerpf(_level, LEVELS[mood], 1.0 - exp(-delta * (2.2 if mood != &"calme" else 0.7)))
	if not voices[_now].playing:
		voices[_now].play()
	elif voices[_now].get_playback_position() >= LOOP_AT:
		_now = 1 - _now
		voices[_now].play()
		_blend = 0.0
		loops += 1
	_blend = minf(1.0, _blend + delta / BLEND)
	_mix()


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
	voices[_now].volume_db = _level + linear_to_db(maxf(sin(_blend * PI / 2.0), 0.001))
	voices[1 - _now].volume_db = _level + linear_to_db(maxf(cos(_blend * PI / 2.0), 0.001))
	if _blend >= 1.0 and voices[1 - _now].playing:
		voices[1 - _now].stop()
