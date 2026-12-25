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
	{ "id": 1, "title": "Retrouver Élia", "quests": [&"q01_cathedral_choir", &"q02_beacon_oil"], "level": 1, "requires": [],
		"curse": "Un monstre a pris les enfants de Vorakh, dont Élia, la fille de Vaelen." },
	{ "id": 2, "title": "Le traître", "quests": [&"q03_sentinel_oath", &"q04_mine_echoes"], "level": 3, "requires": [&"q01_cathedral_choir", &"q02_beacon_oil"],
		"curse": "Quelqu'un de la ville a ouvert la porte au monstre." },
	{ "id": 3, "title": "Le secret du monstre", "quests": [&"q05_crypt_roots", &"q06_ruins_surveyor"], "level": 5, "requires": [&"q03_sentinel_oath", &"q04_mine_echoes"],
		"curse": "Les enfants sont vivants. Le monstre a besoin d'eux." },
	{ "id": 4, "title": "Une arme contre lui", "quests": [&"q07_cooled_heart", &"q08_sky_anchors"], "level": 7, "requires": [&"q05_crypt_roots", &"q06_ruins_surveyor"],
		"curse": "Il faut une lame qui blesse le monstre, et une route vers lui." },
	{ "id": 5, "title": "La Citadelle", "quests": [&"q09_bridge_toll", &"q10_inverted_lantern"], "level": 9, "requires": [&"q07_cooled_heart", &"q08_sky_anchors"],
		"curse": "Élia est au bout du pont." },
]
## Choix de clémence : ils nuancent l'épilogue, jamais la progression.
const MERCY: Array[StringName] = [&"chanter", &"allumer", &"briser", &"liberer", &"transmettre", &"dire", &"detruire", &"noter", &"payer", &"refuser", &"partager"]
const EPILOGUE := {
	&"chanter": "Béatrice rouvre la cathédrale. On y chante de nouveau.",
	&"bruler_partition": "La cathédrale est calme. Béatrice y accueille les familles.",
	&"allumer": "La balise d'Eldrin brûle chaque nuit.",
	&"garder": "Vingt familles ont passé l'hiver au chaud.",
	&"sceller": "Alaric vit seul, avec ce qu'il a fait.",
	&"briser": "Alaric répare la ville, pierre par pierre.",
	&"liberer": "Les mineurs reposent en paix.",
	&"sceller_galerie": "La galerie est fermée. Grum y pose des fleurs.",
	&"dire": "Le Voyant raconte l'histoire des gardiens aux enfants.",
	&"taire": "Le Voyant garde le secret des gardiens.",
	&"transmettre": "Tout le monde connaît le chemin des arches.",
	&"effacer": "Seul l'Érudit connaît encore le chemin.",
	&"detruire": "Ignis ne forge plus que des outils.",
	&"achever": "Le soldat de métal garde la porte de la ville.",
	&"noter": "Aria a tout avoué. Les familles lui ont pardonné.",
	&"omettre": "Aria n'a rien dit. Chaque jour, elle ramène quelqu'un chez lui.",
	&"payer": "Le Grand Pont est libre pour tous.",
	&"passer": "Le Pénitent attend toujours son dû.",
}
const ENDINGS := {
	&"accepter": { "title": "Le Gardien", "text": "Élia et les enfants sont libres. La faille se ferme, et Vaelen reste de l'autre côté.\nChaque soir, sa fille allume une lanterne pour lui." },
	&"partager": { "title": "Tous ensemble", "text": "Tous ceux que Vaelen a aidés sont venus. Ensemble, ils ferment la faille.\nIl prend sa fille par la main, et ils rentrent à la maison." },
	&"refuser": { "title": "Père et fille", "text": "Vaelen brise la lanterne et emporte sa fille. Les enfants sont libres, mais la faille reste ouverte.\nDemain, il faudra encore se battre." },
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


const GO := {
	&"q01_cathedral_choir": "Va voir Sœur Béatrice", &"q02_beacon_oil": "Va voir Eldrin", &"q03_sentinel_oath": "Va voir Alaric", &"q04_mine_echoes": "Va voir Grum", &"q05_crypt_roots": "Va voir le Voyant",
	&"q06_ruins_surveyor": "Va voir l'Érudit", &"q07_cooled_heart": "Va voir Ignis", &"q08_sky_anchors": "Va voir Aria", &"q09_bridge_toll": "Va voir le Pénitent", &"q10_inverted_lantern": "Trouve le monstre",
}


func objective() -> String:
	var q := next_quest()
	if q == &"":
		return "Libère les derniers forts" if freed_forts() < 13 else ""
	var data := QuestManager.quests[q]
	if QuestManager.state_of(q) == QuestData.State.ACTIVE:
		return QuestManager.progress_text(q)
	return GO.get(q, "Va voir %s" % data.giver)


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
	return "Tous les forts sont libres. Plus personne n'obéit au monstre." if n >= 9 else ("La moitié des forts sont libres." if n >= 4 else "Beaucoup de soldats obéissent encore au monstre.")


func freed_forts() -> int:
	return get_tree().get_nodes_in_group(&"forts").filter(func(f: Fort) -> bool: return f.state == Fort.State.LIBERE).size()


## Neuf sceaux ferment la route de la Citadelle : un par quête, avant la dernière.
func seals_broken() -> int:
	return mini(main_quests().filter(is_done).size(), 9)


## Le carnet : le but, l'histoire jusqu'ici en une phrase par quête, puis ce que l'écran de jeu ne montre pas.
func journal() -> String:
	var out := PackedStringArray(["TON BUT", "Sauver Élia, ta fille, prisonnière à la Citadelle." if ending() == &"" else ENDINGS[ending()]["text"], "Sceaux brisés : %d sur 9" % seals_broken()])
	var q := next_quest()
	if q != &"":
		var d := QuestManager.quests[q]
		out.append("\nMAINTENANT\n" + objective())
		out.append(String(QuestManager.current_step(q).get("hint", "")) if QuestManager.state_of(q) == QuestData.State.ACTIVE else d.place.left(1).to_upper() + d.place.substr(1) + ".")
	var story := PackedStringArray()
	var things := PackedStringArray()
	var read := PackedStringArray()
	for id in QuestManager.quests:
		if is_done(id):
			story.append(QuestManager.quests[id].campaign_link)
			for r: Dictionary in QuestManager.quests[id].rewards:
				(read if r["type"] == "lore" else things).append("%s : %s" % [String(r["label"]).trim_prefix("Objet clé : "), r["text"]])
	for part: Array in [["L'HISTOIRE JUSQU'ICI", story], ["TES OBJETS", things], ["CE QUE TU AS LU", read]]:
		if (part[1] as PackedStringArray).size():
			out.append("\n%s\n%s" % [part[0], "\n".join(part[1])])
	out.append("\nNiveau %d, %d XP. Forts libérés : %d." % [_level, _xp, freed_forts()])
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
