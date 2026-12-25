extends Node
## Autoload. Histoire en cinq actes : XP, niveau de Convergence, verrous, objectif, fin.
##
## Le combat (contrats, régions apaisées) ajoute un peu d'XP, sauvegardée à part ; les verrous exigent toujours les quêtes.
## Le reste n'est pas sauvegardé : l'XP, le niveau, l'acte et la jauge se recalculent
## à partir des quêtes résolues. La progression ne peut donc ni se désynchroniser ni se bloquer.

signal xp_gained(amount: int, total: int)
signal level_up(level: int)
signal act_unlocked(act: int)
signal convergence_changed(percent: int)
signal game_finished(ending: StringName)

const ACTS: Array[Dictionary] = [
	{ "id": 1, "title": "La neige qui se souvient", "quests": [&"q01_cathedral_choir", &"q02_beacon_oil"], "level": 1, "requires": [],
		"curse": "On doit un nom à Vaelen : celui qui a fait fermer la porte." },
	{ "id": 2, "title": "Ceux qui ont fermé la porte", "quests": [&"q03_sentinel_oath", &"q04_mine_echoes"], "level": 3, "requires": [&"q01_cathedral_choir", &"q02_beacon_oil"],
		"curse": "Ceux du dehors se relèvent. Ils le reconnaissent avant qu'il ne les voie." },
	{ "id": 3, "title": "Ce que la pierre a gardé", "quests": [&"q05_crypt_roots", &"q06_ruins_surveyor"], "level": 5, "requires": [&"q03_sentinel_oath", &"q04_mine_echoes"],
		"curse": "Son ombre prend du retard. La faille s'ouvre comme un œil." },
	{ "id": 4, "title": "La chaleur empruntée", "quests": [&"q07_cooled_heart", &"q08_sky_anchors"], "level": 7, "requires": [&"q05_crypt_roots", &"q06_ruins_surveyor"],
		"curse": "Il sait qu'il est mort à la porte. Il continue." },
	{ "id": 5, "title": "Le regard", "quests": [&"q09_bridge_toll", &"q10_inverted_lantern"], "level": 9, "requires": [&"q07_cooled_heart", &"q08_sky_anchors"],
		"curse": "Le nom qu'il cherchait est au bout du pont." },
]
## Choix de clémence : ils nuancent l'épilogue, jamais la progression.
const MERCY: Array[StringName] = [&"chanter", &"allumer", &"briser", &"liberer", &"transmettre", &"dire", &"detruire", &"noter", &"payer", &"refuser", &"partager"]
const EPILOGUE := {
	&"chanter": "Dans la cathédrale, quarante voix chantent chaque hiver un nom qu'aucun livre ne porte.",
	&"bruler_partition": "La cathédrale se tait. La neige y tombe droite, enfin sans personne à appeler.",
	&"allumer": "La balise brûle. On ne sait plus qui l'entretient.",
	&"garder": "La tour reste noire, et la dernière huile a sauvé ceux qui fuyaient.",
	&"sceller": "La Porte des Sentinelles tient le serment. Plus personne ne le relit.",
	&"briser": "Alaric a rendu sa clé. Son horloge s'est arrêtée à l'heure juste.",
	&"liberer": "Au fond des mines, les pioches sont posées en cercle. Le vent y passe librement.",
	&"sceller_galerie": "La galerie est murée. Certaines nuits, on frappe encore, poliment.",
	&"dire": "Le Voyant raconte la vérité à qui la demande. Peu la demandent.",
	&"taire": "Le Voyant garde le secret, et ses racines ont refleuri.",
	&"transmettre": "Des enfants franchissent les Ruines sur les plans d'une arpenteuse morte.",
	&"effacer": "Les hautes arches n'ont plus de carte. Elles n'ont plus de chutes non plus.",
	&"detruire": "La forge refroidit. Ignis réapprend à fondre des cloches.",
	&"achever": "Le prototype bat sous la montagne, régulier, patient.",
	&"noter": "Les îles savent qu'elles dérivent. Elles ont recommencé à se dire adieu.",
	&"omettre": "Le journal d'Aria est calme. Les îles s'éloignent sans que personne le sache.",
	&"payer": "Le Pénitent a sonné une dernière fois. La cloche était juste.",
	&"passer": "Le Pénitent compte toujours. Il lui manquera toujours un nom.",
}
const ENDINGS := {
	&"accepter": { "title": "Le Veilleur", "text": "Vaelen soutient le regard. La faille se ferme, et lui avec.\nLa vallée vit. Elle ne saura jamais ce qui la garde." },
	&"partager": { "title": "La Relève", "text": "Vaelen tend la lanterne. Une main la prend. Puis une autre.\nCe n'est plus un serment. C'est un tour de garde." },
	&"refuser": { "title": "L'Aube", "text": "Vaelen souffle la lanterne, et s'assied enfin dans la neige.\nAu matin, la porte est ouverte. Personne ne sait ce qui entrera." },
}

const REGION_XP := 30

signal region_calmed(region: StringName, xp_gained: int)

var checkpoint_path := "user://reprise.json"
var combat_path := "user://combat.json"
var contracts_done: Dictionary = {} ## id -> XP reçue
var calmed: Dictionary = {} ## région -> XP reçue
var kills := 0
var executions := 0
var _down: Dictionary = {} # spectres dissous dans cette visite, par région
var _level := 1
var _xp := 0
var _act := 1
var _over := false


func _ready() -> void:
	QuestManager.gate = block_reason
	QuestManager.quest_resolved.connect(func(_id: StringName, _choice: StringName) -> void: _recount(true))
	load_combat()
	_recount(false)


# ---- combat

## Un spectre est tombé. Vider une région une première fois rapporte de l'XP, une seule fois.
func register_kill(ghost: Ghost, executed: bool) -> void:
	kills += 1
	executions += 1 if executed else 0
	MercenaryManager.crime(&"silent_kill" if executed and ACQuestDirector.hunters() == 0 else &"kill")
	if ghost.region == &"":
		save_combat()
		return
	var here: Dictionary = _down.get_or_add(ghost.region, {})
	here[ghost.get_path()] = true
	var all := get_tree().get_nodes_in_group(&"ghosts").filter(func(g: Ghost) -> bool: return g.region == ghost.region)
	if not calmed.has(ghost.region) and all.all(func(g: Ghost) -> bool: return here.has(g.get_path())):
		calmed[ghost.region] = REGION_XP
		region_calmed.emit(ghost.region, REGION_XP)
		_recount(true)
	save_combat()


## Récompense d'un contrat, une seule fois. Renvoie faux s'il était déjà rempli.
func finish_contract(contract: ACQuestContract) -> bool:
	if contracts_done.has(contract.id):
		return false
	contracts_done[contract.id] = contract.xp_reward
	save_combat()
	_recount(true)
	return true


## XP d'un exploit nommé (mercenaire vaincu...), une seule fois. Renvoie ce qui a été donné.
func grant(id: String, amount: int) -> int:
	if contracts_done.has(id):
		return 0
	contracts_done[id] = clampi(amount, 0, 200)
	save_combat()
	_recount(true)
	return amount


func save_combat() -> void:
	var file := FileAccess.open(combat_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({ "version": 1, "contracts": contracts_done, "calmed": calmed, "kills": kills, "executions": executions }))


func load_combat() -> void:
	contracts_done = {}
	calmed = {}
	kills = 0
	executions = 0
	_down = {}
	if not FileAccess.file_exists(combat_path):
		return
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(combat_path))
	if not v is Dictionary:
		return
	var d := v as Dictionary
	for key: String in ["contracts", "calmed"]:
		var part: Variant = d.get(key)
		if part is Dictionary:
			for id: String in part:
				if part[id] is float:
					(contracts_done if key == "contracts" else calmed)[id if key == "contracts" else StringName(id)] = clampi(int(part[id]), 0, 200)
	kills = int(d.get("kills", 0))
	executions = int(d.get("executions", 0))


# ---- lecture

## XP totale nécessaire pour atteindre un niveau : 0, 100, 250, 450, 700, 1000, 1350, 1750, 2200, 2700, 3250.
static func xp_for_level(n: int) -> int:
	return 25 * (n - 1) * (n + 2)


func xp() -> int:
	return _xp


func level() -> int:
	return _level


func act() -> int:
	return _act


func is_done(quest_id: StringName) -> bool:
	return QuestManager.quests.has(quest_id) and QuestManager.state_of(quest_id) == QuestData.State.RESOLVED


## Quêtes obligatoires dans l'ordre de l'histoire.
func main_quests() -> Array[StringName]:
	var out: Array[StringName] = []
	for a in ACTS:
		for q: StringName in a["quests"]:
			out.append(q)
	return out


## Jauge globale : chaque quête obligatoire rend un dixième de Vaelen.
func convergence() -> int:
	return main_quests().filter(is_done).size() * 100 / main_quests().size()


func ending() -> StringName:
	return QuestManager.choice_of(&"q10_inverted_lantern") if is_done(&"q10_inverted_lantern") else &""


func mercies() -> int:
	return main_quests().filter(func(q: StringName) -> bool: return is_done(q) and QuestManager.choice_of(q) in MERCY).size()


## Vrai si l'acte suivant (ou l'acte donné) est ouvert : niveau atteint ET quêtes requises résolues.
func can_advance_act(target := 0) -> bool:
	var n := target if target > 0 else _act + 1
	if n > ACTS.size():
		return false
	var a := ACTS[n - 1]
	return _level >= int(a["level"]) and (a["requires"] as Array).all(is_done)


## Pourquoi ces conditions ne sont pas remplies, et quoi faire. Vide si tout est bon.
func missing(level_needed: int, quests_needed: Array) -> String:
	for q: StringName in quests_needed:
		if not is_done(q):
			var data := QuestManager.quests[q]
			return "Trouve d'abord %s." % data.giver
	if _level < level_needed:
		return "Il te faut le niveau %d (tu es au %d)." % [level_needed, _level]
	return ""


func block_reason(quest_id: StringName) -> String:
	var q := QuestManager.quests[quest_id]
	var why := missing(q.required_level, q.required_quests)
	return "" if why == "" else QuestManager.spoken(quest_id, "« Pas encore. »\n" + why)


## Première quête obligatoire à faire, "" quand tout est fini.
func next_quest() -> StringName:
	for q in main_quests():
		if not is_done(q):
			return q
	return &""


func objective() -> String:
	var q := next_quest()
	if q == &"":
		return "La faille s'est refermée."
	var data := QuestManager.quests[q]
	if QuestManager.state_of(q) == QuestData.State.ACTIVE:
		return QuestManager.progress_text(q)
	return "Trouve %s" % data.giver


# ---- progression

## Termine une quête permise (tests et mise au point). En jeu, c'est QuestManager qui la résout étape par étape.
func complete_quest(quest_id: StringName, option := 0) -> bool:
	return QuestManager.force_resolve(quest_id, option)


func _recount(announce: bool) -> void:
	var before := _xp
	var old_level := _level
	var old_act := _act
	_xp = 0
	for q: QuestData in QuestManager.quests.values():
		if is_done(q.id):
			_xp += q.xp_reward
	for amount: int in contracts_done.values() + calmed.values():
		_xp += amount
	_level = 1
	while _xp >= xp_for_level(_level + 1):
		_level += 1
	_act = 1
	while can_advance_act(_act + 1):
		_act += 1
	if not announce or _xp == before:
		convergence_changed.emit(convergence())
		_over = ending() != &""
		return
	xp_gained.emit(_xp - before, _xp)
	for n in range(old_level + 1, _level + 1):
		level_up.emit(n)
	convergence_changed.emit(convergence())
	for n in range(old_act + 1, _act + 1):
		act_unlocked.emit(n)
	if ending() != &"" and next_quest() == &"" and not _over:
		game_finished.emit(ending())
	_over = ending() != &""


func epilogue() -> String:
	var lines := PackedStringArray([ENDINGS[ending()]["text"], ""])
	for q in main_quests():
		if EPILOGUE.has(QuestManager.choice_of(q)):
			lines.append(EPILOGUE[QuestManager.choice_of(q)])
	lines.append_array(MissionManager.epilogue())
	lines.append(fort_echo())
	var n := mercies()
	lines.append("")
	lines.append("Les veilleurs se sont pardonnés." if n >= 7 else ("Les veilleurs ne se parlent plus, mais ils se souviennent." if n >= 4 else "Les veilleurs sont partis, chacun de son côté, sans se retourner."))
	return "\n".join(lines)


## Ce que valent les forts repris : chacun libère des vivants, chacun ôte un clou à la faille.
func fort_echo() -> String:
	var n := freed_forts()
	return "Les forts sont tombés. Tout le monde est libre, et la faille n'a plus un seul clou." if n >= 9 else ("La moitié des feux sont éteints. On dort mieux, et il fait plus froid." if n >= 4 else "Les forts tiennent toujours. Chaque soir, on y raye un nom.")


func freed_forts() -> int:
	return get_tree().get_nodes_in_group(&"forts").filter(func(f: Fort) -> bool: return f.state == Fort.State.LIBERE).size()


## Le carnet : tout ce que l'écran de jeu ne montre pas.
func journal() -> String:
	var out := PackedStringArray()
	var q := next_quest()
	if q != &"":
		var d := QuestManager.quests[q]
		out.append("MAINTENANT\n%s\n%s, %s." % [objective(), d.giver, d.place])
		if QuestManager.state_of(q) == QuestData.State.ACTIVE:
			out.append(String(QuestManager.current_step(q).get("hint", "")))
	out.append("\nVAELEN\nChapitre %d : %s. Niveau %d, %d XP. Forts libérés : %d." % [_act, ACTS[_act - 1]["title"], _level, _xp, freed_forts()])
	var back := PackedStringArray()
	var read := PackedStringArray()
	for id in QuestManager.quests:
		if is_done(id):
			var d := QuestManager.quests[id]
			if d.memory != "":
				back.append("%s, par %s" % [d.memory, d.giver])
			for r: Dictionary in d.rewards:
				if r["type"] == "lore":
					read.append("%s\n%s" % [r["label"], r["text"]])
	if back.size():
		out.append("\nCE QU'ON LUI A RENDU\n" + "\n".join(back))
	if read.size():
		out.append("\nCE QU'IL A LU\n" + "\n".join(read))
	var told := PackedStringArray()
	for id: String in Narrator.lines:
		if Narrator.heard.has(id) and (id.begins_with("chapitre/") or id == "revelation"):
			told.append(Narrator.lines[id]["texte"])
	if told.size():
		out.append("\nCE QU'IL A COMPRIS\n" + "\n".join(told))
	return "\n".join(out)


func new_game() -> void:
	QuestManager.reset_all()
	if FileAccess.file_exists(checkpoint_path):
		DirAccess.remove_absolute(checkpoint_path)
	if FileAccess.file_exists(combat_path):
		DirAccess.remove_absolute(combat_path)
	load_combat()
	MercenaryManager.clear_all()
	FortManager.clear_all()
	MissionManager.clear_all()
	Narrator.clear_all()
	DifficultyScaler.mercy = 0.0
	_recount(false)


# ---- point de reprise

func save_checkpoint(at: Vector3) -> void:
	var file := FileAccess.open(checkpoint_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify([at.x, at.y, at.z]))


func load_checkpoint(fallback: Vector3) -> Vector3:
	if not FileAccess.file_exists(checkpoint_path):
		return fallback
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(checkpoint_path))
	return Vector3(v[0], v[1], v[2]) if v is Array and (v as Array).size() == 3 else fallback
