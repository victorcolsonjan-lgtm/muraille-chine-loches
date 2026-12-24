extends Node
## Autoload. Histoire en cinq actes : XP, niveau de Convergence, verrous, objectif, fin.
##
## Rien de tout cela n'est sauvegardé à part : l'XP, le niveau, l'acte et la jauge se recalculent
## à partir des quêtes résolues. La progression ne peut donc ni se désynchroniser ni se bloquer.

signal xp_gained(amount: int, total: int)
signal level_up(level: int)
signal act_unlocked(act: int)
signal convergence_changed(percent: int)
signal game_finished(ending: StringName)

const ACTS: Array[Dictionary] = [
	{ "id": 1, "title": "La neige qui se souvient", "quests": [&"q01_cathedral_choir", &"q02_beacon_oil"], "level": 1, "requires": [],
		"curse": "La faille n'est qu'un trait violet au-dessus des toits. Vaelen ne sent plus le froid." },
	{ "id": 2, "title": "Ceux qui ont fermé la porte", "quests": [&"q03_sentinel_oath", &"q04_mine_echoes"], "level": 3, "requires": [&"q01_cathedral_choir", &"q02_beacon_oil"],
		"curse": "Les morts de la vallée se relèvent. Ils reconnaissent Vaelen avant qu'il ne les voie." },
	{ "id": 3, "title": "Ce que la pierre a gardé", "quests": [&"q05_crypt_roots", &"q06_ruins_surveyor"], "level": 5, "requires": [&"q03_sentinel_oath", &"q04_mine_echoes"],
		"curse": "L'ombre de Vaelen prend du retard. La faille s'ouvre comme un œil." },
	{ "id": 4, "title": "La chaleur empruntée", "quests": [&"q07_cooled_heart", &"q08_sky_anchors"], "level": 7, "requires": [&"q05_crypt_roots", &"q06_ruins_surveyor"],
		"curse": "La cendre tombe vers le haut. Les vivants commencent à oublier son nom." },
	{ "id": 5, "title": "Le regard", "quests": [&"q09_bridge_toll", &"q10_inverted_lantern"], "level": 9, "requires": [&"q07_cooled_heart", &"q08_sky_anchors"],
		"curse": "Il ne reste qu'une lanterne entre la vallée et le Vide, et c'est lui qui la porte." },
]
const PROLOGUE := "La nuit de la Brèche, dix veilleurs ont tenu la vallée. Le onzième, Vaelen, a tenu la porte.\nAu matin il marchait encore, une lanterne à la main. Personne n'a osé lui dire pourquoi."
## Choix de clémence : ils nuancent l'épilogue, jamais la progression.
const MERCY: Array[StringName] = [&"chanter", &"allumer", &"briser", &"liberer", &"transmettre", &"dire", &"detruire", &"noter", &"payer", &"refuser"]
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
	&"accepter": { "title": "Le Veilleur", "text": "Vaelen soutient le regard. Mille yeux se ferment, et la faille avec eux.\nIl reste une lanterne allumée sur le pont, et quelqu'un pour la tenir.\nLa vallée vit. Elle ne saura jamais ce qui la garde." },
	&"refuser": { "title": "L'Aube", "text": "Vaelen baisse la lanterne et la souffle.\nCe qui marchait depuis la nuit de la Brèche s'assied enfin dans la neige.\nAu matin, dix veilleurs creusent une tombe, et le soleil se lève sans violet." },
}

var checkpoint_path := "user://reprise.json"
var _level := 1
var _xp := 0
var _act := 1


func _ready() -> void:
	QuestManager.gate = block_reason
	QuestManager.quest_resolved.connect(func(_id: StringName, _choice: StringName) -> void: _recount(true))
	_recount(false)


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
			return "Il manque un souvenir : « %s ».\nTrouve %s, %s." % [data.title, data.giver, data.place]
	if _level < level_needed:
		return "Niveau de Convergence %d requis (tu es au niveau %d)." % [level_needed, _level]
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
	return "Trouver %s, %s" % [data.giver, data.place]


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
	_level = 1
	while _xp >= xp_for_level(_level + 1):
		_level += 1
	_act = 1
	while can_advance_act(_act + 1):
		_act += 1
	if not announce or _xp == before:
		convergence_changed.emit(convergence())
		return
	xp_gained.emit(_xp - before, _xp)
	for n in range(old_level + 1, _level + 1):
		level_up.emit(n)
	convergence_changed.emit(convergence())
	for n in range(old_act + 1, _act + 1):
		act_unlocked.emit(n)
	if ending() != &"" and before < _xp and next_quest() == &"":
		game_finished.emit(ending())


func epilogue() -> String:
	var lines := PackedStringArray([ENDINGS[ending()]["text"], ""])
	for q in main_quests():
		if EPILOGUE.has(QuestManager.choice_of(q)):
			lines.append(EPILOGUE[QuestManager.choice_of(q)])
	var n := mercies()
	lines.append("")
	lines.append("Les veilleurs se sont pardonnés." if n >= 7 else ("Les veilleurs ne se parlent plus, mais ils se souviennent." if n >= 4 else "Les veilleurs sont partis, chacun de son côté, sans se retourner."))
	return "\n".join(lines)


func new_game() -> void:
	QuestManager.reset_all()
	if FileAccess.file_exists(checkpoint_path):
		DirAccess.remove_absolute(checkpoint_path)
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
