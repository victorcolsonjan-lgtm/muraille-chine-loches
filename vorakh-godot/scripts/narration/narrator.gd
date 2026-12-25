extends Node
## Autoload. Les voix du jeu : donneurs de quête, capitaines, et le récit de Vaelen. Tout est décrit dans data/narration.json :
## « lignes » (qui parle, quoi) et « declencheurs » (quand, sur quoi, avec quelle priorité). Une seule voix à la fois.

signal said(who: String, text: String, seconds: float)

const AUDIO := "res://audio/voix/%s.ogg"

var save_path := "user://voix.json"
var sheet: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/narration.json"))
var lines: Dictionary = sheet["lignes"]
var heard := {} ## lignes déjà entendues dans cette partie
var now := "" ## ligne en cours

var _by_text := {}
var _queue: Array = [] # [id, priorité]
var _level := 0
var _left := 0.0
var _quiet := 999.0
var _voice := AudioStreamPlayer.new()
var _player: Player


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, &"Voix")
	_voice.bus = &"Voix"
	add_child(_voice)
	for id: String in lines:
		_by_text[lines[id]["texte"]] = id
	_load()
	QuestManager.quest_started.connect(func(id: StringName) -> void: on("quete_debut", id))
	QuestManager.quest_resolved.connect(func(id: StringName, _c: StringName) -> void: on("quete_fin", id))
	Campaign.act_unlocked.connect(func(n: int) -> void: on.call_deferred("chapitre", str(n)))
	FortManager.alarm_raised.connect(func(f: Fort) -> void: on("fort_alarme", f.id, { "alarme": f.data["alarme"] }))
	FortManager.fort_freed.connect(func(f: Fort, _xp: int) -> void: on("fort_libre", f.id))
	FortManager.fort_changed.connect(func(f: Fort) -> void:
		if f.state == Fort.State.INFILTRATION:
			on("fort_entree", f.id)
		elif f.state == Fort.State.ALERTE:
			on("fort_alerte", f.id))


## Un moment du jeu : dit la ligne prévue, s'il y en a une. Renvoie les lignes retenues.
func on(when: String, target: String, extra := {}) -> Array:
	var out := []
	for d: Dictionary in sheet["declencheurs"]:
		if d["quand"] != when or d.get("cible", target) != target or _quiet < float(d.get("silence_s", 0)) or (now != "" and d.has("silence_s")):
			continue
		var fresh: Array = d["lignes"].map(func(l: String) -> String: return l.format(extra.merged({ "cible": target }))).filter(func(l: String) -> bool: return lines.has(l) and not (d.get("une_fois", false) and heard.has(l)))
		if fresh.is_empty():
			continue
		fresh.sort_custom(func(a: String, b: String) -> bool: return int(heard.get(a, 0)) < int(heard.get(b, 0)))
		say(fresh[0], int(d["priorite"]))
		out.append(fresh[0])
	return out


## Une voix importante coupe une voix de passage ; deux importantes se suivent ; une voix de passage n'attend pas.
func say(id: String, priority := 2) -> void:
	if now == "":
		_start(id, priority)
	elif priority > _level and _level < 3:
		_start(id, priority)
	elif priority >= 3:
		_queue.append([id, priority])


## Ce message est-il une réplique enregistrée ? Alors elle est dite, et n'a pas à être écrite deux fois.
func echo(message: String) -> bool:
	var id: String = _by_text.get(message.get_slice("\n", message.get_slice_count("\n") - 1).trim_prefix("« ").trim_suffix(" »"), "")
	if id == "":
		return false
	if now != id and not _queue.any(func(q: Array) -> bool: return q[0] == id):
		say(id, 3)
	return true


func speaking() -> bool:
	return now != ""


func hush() -> void:
	_queue.clear()
	_voice.stop()
	now = ""
	_left = 0.0


func clear_all() -> void:
	hush()
	heard = {}
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)


func _start(id: String, priority: int) -> void:
	now = id
	_level = priority
	heard[id] = int(heard.get(id, 0)) + 1
	_save()
	var text: String = lines[id]["texte"]
	_left = 1.2 + text.length() * 0.07
	var path := AUDIO % id.replace("/", "_")
	if ResourceLoader.exists(path):
		_voice.stream = load(path)
		_voice.play()
		_left = _voice.stream.get_length() + 0.25
	said.emit(lines[id]["qui"], text, _left)


func _process(delta: float) -> void:
	delta /= maxf(Engine.time_scale, 0.01)
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Player
	var wish := float(_player.touch.values["voix"]) if is_instance_valid(_player) else 1.0
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Voix"), linear_to_db(maxf(wish, 0.0001)))
	if now == "":
		_quiet += delta
		return
	_left -= delta
	if _left > 0.0:
		return
	now = ""
	_quiet = 0.0
	if not _queue.is_empty():
		var q: Array = _queue.pop_front()
		_start(q[0], q[1])


func _save() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(heard))


func _load() -> void:
	if FileAccess.file_exists(save_path):
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
		if v is Dictionary:
			heard = v
