class_name QuestData
extends Resource
## Une quête, décrite uniquement par des données. Aucune référence aux meshes.
##
## Chaque étape (steps) est un dictionnaire :
##   { "id", "type", "text", "hint", "targets": [ids d'ancres] } plus, selon le type :
##   collect  : toutes les cibles, dans n'importe quel ordre
##   sequence : les cibles dans l'ordre exact du tableau ; une erreur remet à zéro
##   align    : "labels" (positions possibles) et "solution" { id_ancre: position }
##   choice   : "options" [ { "id", "label", "result" } ] sur la cible unique
##   answer   : comme choice, mais une seule option porte "ok": true ; les autres montrent "fail"
## Toute étape accepte "wrong" : { id_ancre: texte }, des leurres qui réagissent sans faire avancer.

enum State { NOT_STARTED, ACTIVE, RESOLVED, ABANDONED }

@export var id: StringName
@export var title: String = ""
@export var monument_id: StringName
## Personnage qui confie la quête, son corps (models/etres) et le lieu où le trouver.
@export var giver := ""
@export var giver_kind := ""
@export var place := ""
## Verrou d'entrée : niveau de Convergence et quêtes déjà résolues.
@export var act := 0
@export var required_level := 1
@export var required_quests: Array[StringName] = []
@export var xp_reward := 0
## Faux pour une quête facultative : elle ne compte ni dans la jauge ni dans la fin.
@export var mandatory := true
## Ce que le donneur a gardé de Vaelen et qu'il lui rend.
@export var memory := ""
@export_multiline var synopsis: String = ""
## Lien avec l'histoire principale.
@export_multiline var campaign_link: String = ""
## Ancre qui déclenche la quête.
@export var trigger_anchor: StringName
@export var steps: Array[Dictionary] = []
## Texte montré dans le monde pour chaque état : clés "before", "active", "resolved", "abandoned".
@export var states: Dictionary = {}
## Récompenses : { "id", "type": lore|shortcut|cosmetic|buff, "label", "text", "only_if": id de choix (facultatif) }
@export var rewards: Array[Dictionary] = []


func step_at(index: int) -> Dictionary:
	return steps[index] if index >= 0 and index < steps.size() else {}


## Renvoie la liste des erreurs de saisie ; vide si la quête est bien formée.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id == &"" or monument_id == &"" or trigger_anchor == &"":
		errors.append("id, monument_id et trigger_anchor sont obligatoires")
	if steps.is_empty():
		errors.append("%s : aucune étape" % id)
	for step in steps:
		var targets: Array = step.get("targets", [])
		if targets.is_empty():
			errors.append("%s/%s : aucune cible" % [id, step.get("id", "?")])
		match String(step.get("type", "")):
			"collect", "sequence":
				pass
			"align":
				for t in targets:
					if not (step.get("solution", {}) as Dictionary).has(t):
						errors.append("%s/%s : pas de solution pour %s" % [id, step["id"], t])
			"choice", "answer":
				var options: Array = step.get("options", [])
				if options.size() < 2:
					errors.append("%s/%s : il faut deux options" % [id, step["id"]])
				if step["type"] == "answer" and options.filter(func(o: Dictionary) -> bool: return o.get("ok", false)).size() != 1:
					errors.append("%s/%s : il faut une seule bonne réponse" % [id, step["id"]])
			_:
				errors.append("%s/%s : type inconnu" % [id, step.get("id", "?")])
	return errors
