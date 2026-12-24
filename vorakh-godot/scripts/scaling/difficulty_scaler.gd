class_name DifficultyScaler
extends RefCounted
## Difficulté selon l'histoire. Une seule source : l'acte, le niveau de Convergence et les quêtes résolues.
## Aucune valeur n'est sauvegardée ; seule la clémence (chutes répétées) vit le temps d'une partie.

## Chaque chute adoucit la suite, jusqu'à -45 % de dégâts et +0,15 s de parade. Résoudre une quête remet à zéro.
static var mercy := 0.0


## act_index 1..5, player_level 1.., completed_quests 0..10, enemy_level : niveau du spectre.
static func stats(act_index: int, player_level: int, completed_quests: int, enemy_level: int) -> Dictionary:
	var act := clampi(act_index, 1, 5) - 1
	var quest_step := 0.02 * clampi(completed_quests, 0, 10)
	var gap := enemy_level - player_level
	return {
		"level": enemy_level,
		"hp_mult": (1.0 + act * 0.35) * (1.0 + (enemy_level - 1) * 0.12) * (1.0 + quest_step),
		"dmg_mult": (1.0 + act * 0.25) * (1.0 + 0.1 * clampi(gap, 0, 5)) * (1.0 - 0.45 * mercy),
		"posture": 60.0 + act * 14.0,
		"aggressiveness": minf(1.0, 0.45 + act * 0.12 + quest_step * 0.5) * (1.0 - 0.3 * mercy),
		"parry_window": maxf(0.16, 0.34 - act * 0.035) + 0.15 * mercy,
		"ai_tier": clampi(act + 1 + (1 if gap >= 3 else 0), 1, 5),
		"attackers": [1, 1, 2, 2, 3][act] if mercy < 0.7 else 1,
		"damage_taken": 1.0 if gap < 3 else 0.6,
	}


## Dégâts et vie de Vaelen : ils suivent le niveau, pour que monter compte vraiment.
static func player_power(level: int) -> float:
	return 1.0 + (level - 1) * 0.12


static func player_health(level: int) -> float:
	return 100.0 + (level - 1) * 8.0


## Un spectre de la région : jamais plus de deux niveaux sous le joueur, pour que les vieux lieux restent vivants.
static func enemy_level(region_level: int, player_level: int, bonus := 0) -> int:
	return maxi(region_level, player_level - 2) + bonus


## Couleur du niveau, relative au joueur. "skull" : trop fort pour l'instant.
static func threat(enemy: int, player_level: int) -> Dictionary:
	var gap := enemy - player_level
	if gap >= 3:
		return { "color": Color(1.0, 0.16, 0.12), "skull": true }
	if gap >= 1:
		return { "color": Color(1.0, 0.7, 0.2), "skull": false }
	if gap >= -1:
		return { "color": Color(0.5, 0.95, 0.5), "skull": false }
	return { "color": Color(0.66, 0.68, 0.7), "skull": false }


static func on_fall() -> void:
	mercy = minf(1.0, mercy + 0.25)


static func on_quest_resolved() -> void:
	mercy = 0.0
