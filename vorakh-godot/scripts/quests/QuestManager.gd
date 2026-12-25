extends Node
## Autoload. Démarrage, avancement, signaux et sauvegarde JSON des quêtes.
## Ne connaît ni les scènes ni les meshes : les lieux écoutent ses signaux. Les verrous viennent de Campaign, par gate.

signal quest_started(quest_id: StringName)
signal quest_progressed(quest_id: StringName)
signal quest_advanced(quest_id: StringName, step_index: int)
signal quest_resolved(quest_id: StringName, choice_id: StringName)
signal quest_abandoned(quest_id: StringName)
signal reward_granted(quest_id: StringName, reward: Dictionary)
signal choice_requested(quest_id: StringName, anchor_id: StringName, options: Array)
signal message(text: String)
## Refus d'une quête : la raison est déjà passée par message.
signal quest_refused(quest_id: StringName)

const QUEST_DIR := "res://data/quests"
const SAVE_VERSION := 1

var save_path := "user://quetes.json"
## Renvoie la raison d'un refus, ou "" si la quête peut commencer.
var gate: Callable
var quests: Dictionary[StringName, QuestData] = {}
var _records: Dictionary[StringName, Dictionary] = {}


func _ready() -> void:
	_load_catalog()
	load_game()


func _load_catalog() -> void:
	quests.clear()
	for file in DirAccess.get_files_at(QUEST_DIR):
		file = file.trim_suffix(".remap") # nom des ressources dans un jeu exporté
		if not file.ends_with(".tres"):
			continue
		var quest := load(QUEST_DIR.path_join(file)) as QuestData
		if quest == null:
			push_error("Quête illisible : " + file)
			continue
		for error in quest.validate():
			push_error("Quête invalide : " + error)
		quests[quest.id] = quest


func _new_record() -> Dictionary:
	return { "state": QuestData.State.NOT_STARTED, "step": 0, "got": [], "seq": 0, "align": {}, "choice": "", "rewards": [] }


func _record(quest_id: StringName) -> Dictionary:
	if not _records.has(quest_id):
		_records[quest_id] = _new_record()
	return _records[quest_id]


# ---- lecture

func state_of(quest_id: StringName) -> QuestData.State:
	return _record(quest_id)["state"] as QuestData.State


func step_index(quest_id: StringName) -> int:
	return _record(quest_id)["step"]


func choice_of(quest_id: StringName) -> StringName:
	return StringName(_record(quest_id)["choice"])


func current_step(quest_id: StringName) -> Dictionary:
	if state_of(quest_id) != QuestData.State.ACTIVE:
		return {}
	return quests[quest_id].step_at(step_index(quest_id))


func quest_for_monument(monument_id: StringName) -> QuestData:
	for quest: QuestData in quests.values():
		if quest.monument_id == monument_id:
			return quest
	return null


func has_reward(reward_id: StringName) -> bool:
	for record: Dictionary in _records.values():
		if String(reward_id) in record["rewards"]:
			return true
	return false


func align_position(quest_id: StringName, anchor_id: StringName) -> int:
	return int((_record(quest_id)["align"] as Dictionary).get(String(anchor_id), 0))


## Vrai si cette ancre fait avancer la quête maintenant : sert aux indices visuels.
func is_target(quest_id: StringName, anchor_id: StringName) -> bool:
	if not quests.has(quest_id):
		return false
	match state_of(quest_id):
		QuestData.State.NOT_STARTED, QuestData.State.ABANDONED:
			return anchor_id == quests[quest_id].trigger_anchor and _refusal(quest_id) == ""
		QuestData.State.ACTIVE:
			var step := current_step(quest_id)
			if (step.get("wrong", {}) as Dictionary).has(anchor_id):
				return true # un leurre brille comme les autres : à toi d'observer
			return anchor_id in step["targets"] and not String(anchor_id) in _record(quest_id)["got"]
	return false


## Rang de la prochaine cible d'une suite.
func sequence_at(quest_id: StringName) -> int:
	return int(_record(quest_id)["seq"])


func progress_text(quest_id: StringName) -> String:
	var step := current_step(quest_id)
	if step.is_empty():
		return ""
	var record := _record(quest_id)
	var total: int = (step["targets"] as Array).size()
	match String(step["type"]):
		"collect":
			return "%s (%d/%d)" % [step["text"], (record["got"] as Array).size(), total]
		"sequence":
			return "%s (%d/%d)" % [step["text"], record["seq"], total]
		"align":
			var good := 0
			for target in step["targets"]:
				if align_position(quest_id, target) == int(step["solution"][target]):
					good += 1
			return "%s (%d/%d)" % [step["text"], good, total]
	return step["text"]


func _refusal(quest_id: StringName) -> String:
	return gate.call(quest_id) if gate.is_valid() else ""


# ---- actions

func start(quest_id: StringName) -> bool:
	if not quests.has(quest_id):
		push_error("Quête inconnue : " + quest_id)
		return false
	var record := _record(quest_id)
	if record["state"] in [QuestData.State.ACTIVE, QuestData.State.RESOLVED]:
		return false
	var refusal := _refusal(quest_id)
	if refusal != "":
		message.emit(refusal)
		quest_refused.emit(quest_id)
		return false
	# Une quête abandonnée reprend à l'étape où elle avait été laissée.
	record["state"] = QuestData.State.ACTIVE
	quest_started.emit(quest_id)
	message.emit(spoken(quest_id, quests[quest_id].synopsis))
	save_game()
	return true


## Réplique signée du donneur de quête.
func spoken(quest_id: StringName, text: String) -> String:
	var giver := quests[quest_id].giver
	return text if giver == "" else "%s\n%s" % [giver, text]


func abandon(quest_id: StringName) -> bool:
	if state_of(quest_id) != QuestData.State.ACTIVE:
		return false
	_record(quest_id)["state"] = QuestData.State.ABANDONED
	quest_abandoned.emit(quest_id)
	message.emit(quests[quest_id].states.get("abandoned", "Quête laissée à l'abandon."))
	save_game()
	return true


## Point d'entrée unique des ancres. Renvoie vrai si l'interaction a eu un effet.
func interact(quest_id: StringName, anchor_id: StringName) -> bool:
	if not quests.has(quest_id):
		return false
	var quest := quests[quest_id]
	match state_of(quest_id):
		QuestData.State.NOT_STARTED, QuestData.State.ABANDONED:
			if anchor_id == quest.trigger_anchor:
				return start(quest_id)
			message.emit(quest.states.get("before", "Rien à faire ici pour l'instant."))
			return false
		QuestData.State.RESOLVED:
			message.emit(quest.states.get("resolved", "Tout est accompli ici."))
			return false
	var step := current_step(quest_id)
	var wrong: Dictionary = step.get("wrong", {})
	if wrong.has(anchor_id):
		Sfx.ui(get_tree(), &"erreur")
		message.emit(wrong[anchor_id])
		return false
	if not anchor_id in step["targets"]:
		message.emit(step.get("hint", step["text"]))
		return false
	var record := _record(quest_id)
	match String(step["type"]):
		"collect":
			if String(anchor_id) in record["got"]:
				return false
			record["got"].append(String(anchor_id))
			var notes: Dictionary = step.get("notes", {})
			if notes.has(anchor_id):
				message.emit(notes[anchor_id])
			if record["got"].size() == step["targets"].size():
				_advance(quest_id)
				return true
		"sequence":
			if step["targets"][int(record["seq"])] == anchor_id:
				record["seq"] = int(record["seq"]) + 1
				if record["seq"] == step["targets"].size():
					_advance(quest_id)
					return true
			else:
				# la première note d'un nouvel essai compte déjà
				record["seq"] = 1 if step["targets"][0] == anchor_id else 0
				Sfx.ui(get_tree(), &"erreur")
				message.emit(step.get("fail", "L'ordre est rompu."))
		"align":
			var count: int = (step["labels"] as Array).size()
			var next := (align_position(quest_id, anchor_id) + 1) % count
			record["align"][String(anchor_id)] = next
			message.emit(String(step["labels"][next]))
			if _aligned(quest_id, step):
				_advance(quest_id)
				return true
		"choice", "answer":
			choice_requested.emit(quest_id, anchor_id, options_of(step))
			return true
	quest_progressed.emit(quest_id)
	save_game()
	return true


## Choix ouverts maintenant : certains demandent des alliances.
func options_of(step: Dictionary) -> Array:
	return (step["options"] as Array).filter(func(o: Dictionary) -> bool: return o.get("needs", "") != "partage" or MissionManager.can_share())


func choose(quest_id: StringName, option_id: StringName) -> bool:
	var step := current_step(quest_id)
	if step.is_empty() or not step["type"] in ["choice", "answer"]:
		return false
	for option: Dictionary in options_of(step):
		if StringName(option["id"]) == option_id:
			if step["type"] == "answer":
				message.emit(option.get("result", ""))
				if not option.get("ok", false):
					quest_progressed.emit(quest_id)
					return false
				_advance(quest_id)
				return true
			_record(quest_id)["choice"] = String(option_id)
			message.emit(option["result"])
			_advance(quest_id)
			return true
	push_error("Choix inconnu : %s" % option_id)
	return false


func _aligned(quest_id: StringName, step: Dictionary) -> bool:
	for target in step["targets"]:
		if align_position(quest_id, target) != int(step["solution"][target]):
			return false
	return true


func _advance(quest_id: StringName) -> void:
	var record := _record(quest_id)
	record["step"] = int(record["step"]) + 1
	record["got"] = []
	record["seq"] = 0
	if record["step"] < quests[quest_id].steps.size():
		quest_advanced.emit(quest_id, record["step"])
	else:
		record["state"] = QuestData.State.RESOLVED
		_grant_rewards(quest_id)
		quest_resolved.emit(quest_id, StringName(record["choice"]))
	save_game()


func _grant_rewards(quest_id: StringName) -> void:
	var record := _record(quest_id)
	for reward: Dictionary in quests[quest_id].rewards:
		if reward.has("only_if") and String(reward["only_if"]) != record["choice"]:
			continue
		if String(reward["id"]) in record["rewards"]:
			continue
		record["rewards"].append(String(reward["id"]))
		reward_granted.emit(quest_id, reward)


# ---- sauvegarde

func save_game() -> void:
	var data := {}
	for quest_id in _records:
		data[String(quest_id)] = _records[quest_id]
	var file := FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_error("Sauvegarde impossible : %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify({ "version": SAVE_VERSION, "quests": data }, "\t"))
	file.close()
	# on ne remplace l'ancienne sauvegarde qu'une fois la nouvelle entièrement écrite
	DirAccess.rename_absolute(save_path + ".tmp", save_path)


func load_game() -> void:
	_records.clear()
	if not FileAccess.file_exists(save_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not parsed is Dictionary or not (parsed as Dictionary).get("quests") is Dictionary:
		push_warning("Sauvegarde des quêtes illisible : nouvelle partie.")
		return
	for key: String in parsed["quests"]:
		if not quests.has(StringName(key)) or not parsed["quests"][key] is Dictionary:
			continue
		var saved: Dictionary = parsed["quests"][key]
		var record := _new_record()
		record["state"] = clampi(int(saved.get("state", 0)), 0, 3)
		record["step"] = clampi(int(saved.get("step", 0)), 0, quests[StringName(key)].steps.size())
		record["seq"] = int(saved.get("seq", 0))
		record["choice"] = str(saved.get("choice", ""))
		for list in ["got", "rewards"]:
			if saved.get(list) is Array:
				for value in saved[list]:
					record[list].append(str(value))
		if saved.get("align") is Dictionary:
			for anchor in saved["align"]:
				record["align"][str(anchor)] = int(saved["align"][anchor])
		_records[StringName(key)] = record


func reset_all() -> void:
	_records.clear()
	save_game()


## Résout d'un coup une quête permise, avec sa première option : outil de test et de mise au point.
func force_resolve(quest_id: StringName, option := 0) -> bool:
	if state_of(quest_id) == QuestData.State.RESOLVED or (state_of(quest_id) != QuestData.State.ACTIVE and not start(quest_id)):
		return false
	var record := _record(quest_id)
	for step: Dictionary in quests[quest_id].steps:
		if step["type"] == "choice":
			record["choice"] = String(step["options"][option]["id"])
	record["step"] = quests[quest_id].steps.size() - 1
	_advance(quest_id)
	return true
