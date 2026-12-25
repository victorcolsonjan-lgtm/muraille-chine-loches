extends Node
## Autoload MissionManager : missions vivantes (filature, écoute, escorte), choix et alliances.
## Seuls les choix sont sauvegardés ; la confiance des trois camps s'en déduit, elle ne peut pas se désynchroniser.
## Rien ici ne ferme l'histoire : ces missions l'enrichissent et ouvrent une troisième fin.

signal mission_changed(m: Mission)
signal mission_ended(m: Mission, choice: Dictionary)
signal line_spoken(who: String, text: String, heard: bool)
signal alliance_formed(camp: String)

const SHEET := "res://data/missions.json"

var save_path := "user://missions.json"
var enabled := true
var sheet: Dictionary = {}
var rules: Dictionary = {}
var choices: Dictionary = {} ## mission ou mission/question -> id du choix
var clues: Array = [] ## "mission/indice"
var active: Mission


func _ready() -> void:
	sheet = JSON.parse_string(FileAccess.get_file_as_string(SHEET))
	rules = sheet["reglages"]
	load_game()


func done(id: String) -> bool:
	return choices.has(id)


func offered(id: String) -> bool:
	var d: Dictionary = sheet["missions"][id]
	return enabled and not done(id) and Campaign.act() >= int(d["acte"]) and (d["apres"] == "" or done(d["apres"])) and Campaign.ending() == &""


func missions() -> Array[Mission]:
	var out: Array[Mission] = []
	out.assign(get_tree().get_nodes_in_group(&"missions"))
	return out


## Où aller : la mission en cours, sinon le donneur qui attend.
func mark() -> Vector3:
	if active:
		return active.goal()
	for m in missions():
		if offered(m.id):
			return m.giver_position()
	return Vector3.INF


# ---------------- alliances

func _option(key: String) -> Dictionary:
	var id := key.get_slice("/", 0)
	var d: Dictionary = sheet["missions"][id]
	var options: Array = d["decision"]["options"]
	if key.contains("/"):
		options = d["etapes"][int(key.get_slice("/", 1))]["question"]["options"]
	for o: Dictionary in options:
		if o["id"] == choices.get(key, ""):
			return o
	return {}


func trust(camp: String) -> int:
	var out := 0
	for key: String in choices:
		out += int((_option(key).get("camps", {}) as Dictionary).get(camp, 0))
	return out


func allied(camp: String) -> bool:
	return trust(camp) >= int(sheet["seuil_alliance"])


## Camp dont Vaelen est le plus proche, "" si aucun ne le suit.
func closest() -> String:
	var best := ""
	for camp: String in sheet["camps"]:
		if allied(camp) and (best == "" or trust(camp) > trust(best)):
			best = camp
	return best


## La troisième fin demande des vivants qui veulent veiller : les Passeurs, et un homme prêt à être relevé ou une vérité dite.
func can_share() -> bool:
	return trust("passeurs") >= 3 and (choices.get("m3_sergent", "") == "releve" or choices.get("m2_marche", "") == "verite")


func record(key: String, option: Dictionary) -> void:
	var before := (sheet["camps"] as Dictionary).keys().filter(allied)
	choices[key] = option["id"]
	save_game()
	for camp: String in sheet["camps"]:
		if allied(camp) and not camp in before:
			alliance_formed.emit(camp)


func epilogue() -> PackedStringArray:
	var out := PackedStringArray()
	match choices.get("m1_messager", ""):
		"prevenir": out.append("Les familles du Hameau sont saines et sauves.")
		"marchander": out.append("Les soldats ont eu la liste. Certaines familles ne sont pas revenues.")
		"laisser_filer": out.append("Corvin a retrouvé Lise.")
		"ruban": out.append("Corvin a retrouvé Lise. Elle porte de nouveau son ruban.")
	match choices.get("m2_marche", ""):
		"route_mines": out.append("Les familles ont fui par les mines, avec Isaure.")
		"rester": out.append("Les familles vivent sous la garde des soldats.")
		"verite": out.append("Isaure s'est battue à la Citadelle.")
	match choices.get("m3_sergent", ""):
		"releve": out.append("Odran et ses hommes n'obéissent plus au monstre.")
		"denoncer": out.append("Odran a été jugé. Son frère Teos lui rend visite.")
		"seuil": out.append("Odran a quitté l'armée. Le Hameau n'a pas brûlé.")
	match closest():
		"passeurs": out.append("Les Passeurs sont restés tes amis.")
		"garnison": out.append("Les soldats te saluent quand tu passes.")
		"seuil": out.append("Les spectres ont trouvé la paix.")
	return out


# ---------------- discrétion sociale

## Dans une foule, au pas, l'arme au fourreau : on ne voit plus Vaelen, on voit des gens.
func blended(p: Player) -> bool:
	return active != null and active.in_crowd(p.global_position) and composed(p)


func composed(p: Player) -> bool:
	return p.horse == null and not p.crouched and p.velocity.slide(Vector3.UP).length() < 5.2 and not p.combat.engaged() and p._knight._drawn <= 0.0


## Part de méfiance qui reste chez celui qui regarde. Dans une ville, un passant calme n'est pas une cible.
func suspicion_factor(watcher: Ghost, p: Player) -> float:
	var out := 1.0
	if watcher is FortGuard:
		if allied("garnison"):
			out *= 0.7
		if active and active.contains(p.global_position) and composed(p):
			out *= 0.08
	elif not watcher is MissionWalker and allied("seuil"):
		out *= 0.7
	return out


# ---------------- sauvegarde

func save_game() -> void:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({ "version": 1, "choix": choices, "indices": clues }))


func load_game() -> void:
	choices = {}
	clues = []
	if not FileAccess.file_exists(save_path):
		return
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not v is Dictionary:
		return
	if v.get("choix") is Dictionary:
		for key: String in v["choix"]:
			var parts := key.split("/")
			if not sheet["missions"].has(parts[0]) or parts.size() > 1 and not (parts[1].is_valid_int() and int(parts[1]) < sheet["missions"][parts[0]]["etapes"].size() and sheet["missions"][parts[0]]["etapes"][int(parts[1])].has("question")):
				continue
			choices[key] = str(v["choix"][key])
			if _option(key).is_empty():
				choices.erase(key)
	if v.get("indices") is Array:
		clues = v["indices"].filter(func(c: Variant) -> bool: return c is String)


func clear_all() -> void:
	if active:
		active.abort()
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	load_game()
