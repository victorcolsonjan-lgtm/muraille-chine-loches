class_name MercenaryData
extends Resource
## Fiche d'un mercenaire : silhouette, forces, faiblesses, butin. Les six fiches sont dans roster().

enum Archetype { SHADOW, VANGUARD, CROSSBOW, BERSERKER, DUELIST, ALCHEMIST }

@export var id: StringName
@export var display_name: String
@export var short_name: String
@export var archetype: Archetype
@export_range(1, 5) var tier: int = 1
@export var level: int = 1

@export_group("Combat")
@export var health: float = 100.0
@export var speed: float = 3.5
@export var damage: float = 20.0
@export var sight: float = 14.0
@export var posture_scale: float = 1.0
## Distance tenue autour du joueur, portée et ouverture des coups (cosinus).
@export var ring: float = 3.4
@export var reach: float = 2.1
@export var arc: float = 0.35
@export var windup: float = 0.6
@export var combo: int = 1
@export_range(0.0, 1.0) var heavy_rate: float = 0.2
## Chance d'esquiver un coup léger, de garder, de feinter.
@export_range(0.0, 1.0) var dodge_rate: float = 0.0
@export_range(0.0, 1.0) var guard_rate: float = 0.0
@export_range(0.0, 1.0) var feint_rate: float = 0.0
@export var recovery: float = 0.7
@export var clips: Array[StringName] = [&"leger1", &"leger2", &"leger3"]

@export_group("Faiblesses")
## Multiplicateurs de posture subie.
@export var weak_to_heavy: float = 1.0
@export var weak_to_parry: float = 1.0
@export_multiline var strengths: String
@export_multiline var weaknesses: String

@export_group("Butin")
@export var trophy: String
@export var trophy_effect: String
@export var xp: int = 25


static func roster() -> Array[MercenaryData]:
	var out: Array[MercenaryData] = []
	for d: Dictionary in [
		{ "id": &"ecorcheur", "display_name": "L'Écorcheur de l'Ombre", "short_name": "Écorcheur", "archetype": Archetype.SHADOW,
			"health": 82.0, "speed": 4.9, "damage": 19.0, "posture_scale": 0.62, "windup": 0.5, "combo": 2, "heavy_rate": 0.1, "dodge_rate": 0.45,
			"strengths": "Se voile, frappe dans le dos, esquive les coups légers.", "weaknesses": "Posture très fragile : une parade suffit presque.",
			"trophy": "Cape de l'Ombre", "trophy_effect": "Tes esquives protègent plus longtemps." },
		{ "id": &"avantgarde", "display_name": "L'Avant-Garde de Fer", "short_name": "Avant-Garde", "archetype": Archetype.VANGUARD,
			"health": 165.0, "speed": 2.8, "damage": 29.0, "posture_scale": 1.7, "windup": 0.8, "combo": 0, "heavy_rate": 0.4, "guard_rate": 0.85, "recovery": 1.0, "reach": 2.4,
			"weak_to_heavy": 1.9, "weak_to_parry": 1.7, "strengths": "Son bouclier arrête tous les coups légers de face.", "weaknesses": "Coup lourd, parade parfaite, ou dos découvert.",
			"trophy": "Rivet du Bouclier", "trophy_effect": "Bloquer use moins ta garde." },
		{ "id": &"arbaletrier", "display_name": "L'Arbalétrier du Corbeau", "short_name": "Arbalétrier", "archetype": Archetype.CROSSBOW,
			"health": 88.0, "speed": 3.7, "damage": 22.0, "sight": 20.0, "posture_scale": 0.8, "ring": 9.5, "windup": 1.0, "combo": 0, "heavy_rate": 0.0,
			"strengths": "Tire de loin, sème des pièges, recule sans cesse.", "weaknesses": "Perdu au corps à corps ; un carreau paré lui revient.",
			"trophy": "Œil du Corbeau", "trophy_effect": "Le Regard de l'aigle porte plus loin." },
		{ "id": &"massacreur", "display_name": "Le Massacreur aux Chaînes", "short_name": "Massacreur", "archetype": Archetype.BERSERKER,
			"health": 135.0, "speed": 3.8, "damage": 21.0, "posture_scale": 1.1, "windup": 0.58, "combo": 3, "heavy_rate": 0.25, "recovery": 1.6, "reach": 2.8, "arc": -0.2,
			"strengths": "Enchaîne trois à quatre coups larges, de face comme de côté.", "weaknesses": "Longuement essoufflé après sa série : frappe à ce moment-là.",
			"trophy": "Maillon Sanglant", "trophy_effect": "Tes coups font plus mal." },
		{ "id": &"duelliste", "display_name": "Le Duelliste Maudit", "short_name": "Duelliste", "archetype": Archetype.DUELIST,
			"health": 100.0, "speed": 4.2, "damage": 20.0, "posture_scale": 0.95, "windup": 0.5, "combo": 1, "heavy_rate": 0.1, "feint_rate": 0.4, "reach": 2.5, "weak_to_heavy": 1.4,
			"strengths": "Feinte, et contre dès le troisième coup léger de suite.", "weaknesses": "Varie : coup lourd ou attente. Il ne sait pas contrer le poids.",
			"trophy": "Masque Fendu", "trophy_effect": "Ta fenêtre de parade s'allonge." },
		{ "id": &"alchimiste", "display_name": "L'Alchimiste des Cendres", "short_name": "Alchimiste", "archetype": Archetype.ALCHEMIST,
			"health": 90.0, "speed": 3.3, "damage": 18.0, "sight": 17.0, "posture_scale": 0.75, "ring": 7.0, "windup": 0.62, "combo": 0, "heavy_rate": 0.0,
			"strengths": "Bombes de cendre : dégâts, fumée, pas ralentis.", "weaknesses": "Faible de près. Sors du cercle avant l'éclat.",
			"trophy": "Fiole Tiède", "trophy_effect": "Tu récupères plus vite." },
	]:
		var m := MercenaryData.new()
		for key: String in d:
			m.set(key, d[key])
		out.append(m)
	return out


func at(rank: int, lvl: int) -> MercenaryData:
	var m := duplicate() as MercenaryData
	m.tier = clampi(rank, 1, 5)
	m.level = lvl
	m.xp = 15 + 10 * m.tier
	return m
