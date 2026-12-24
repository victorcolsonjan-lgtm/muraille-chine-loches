extends SceneTree
## Réécrit data/quests/*.tres à partir des textes ci-dessous.
## godot --headless --path . -s tools/make_quests.gd


func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://data/quests")
	for data in quests():
		var q := QuestData.new()
		q.id = StringName(data["id"])
		q.title = data["title"]
		q.monument_id = StringName(data["monument"])
		q.synopsis = data["synopsis"]
		q.campaign_link = data["link"]
		q.trigger_anchor = StringName(data["trigger"])
		q.states = data["states"]
		for s: Dictionary in data["steps"]:
			var ids: Array = []
			for t: String in s["targets"]:
				ids.append(StringName(t))
			s["targets"] = ids
			for key in ["solution", "notes"]:
				if s.has(key):
					var fixed := {}
					for k: String in s[key]:
						fixed[StringName(k)] = s[key][k]
					s[key] = fixed
			q.steps.append(s)
		for r: Dictionary in data["rewards"]:
			q.rewards.append(r)
		for error in q.validate():
			push_error(error)
		var err := ResourceSaver.save(q, "res://data/quests/%s.tres" % data["id"])
		print(data["id"], " : ", error_string(err))
	quit()


func quests() -> Array[Dictionary]:
	return [
		{
			"id": "chant_rosace", "monument": "cathedrale", "trigger": "journal_chantre",
			"title": "Le chant brisé de la rosace",
			"synopsis": "Le dernier chantre a déchiré sa partition pour que le froid ne l'apprenne pas. Trois fragments dorment encore dans la cathédrale.",
			"link": "Le chœur chantait pour endormir le Colosse des Glaces. Rien ici n'est nécessaire pour l'affronter.",
			"steps": [
				{ "id": "fragments", "type": "collect", "text": "Retrouver les fragments de la partition", "hint": "Deux fragments longent les bas-côtés. Le troisième est sous la rosace : l'escalier de la tour gauche y mène.", "targets": ["partition_nord", "partition_sud", "partition_tribune"],
					"notes": { "partition_nord": "« L'aube d'abord, toujours l'aube : elle réveille le verre. »", "partition_sud": "« Puis la neige qui tombe. Puis le sang de ceux qui veillent. »", "partition_tribune": "« Et la nuit en dernier, tenue jusqu'au silence. »" } },
				{ "id": "carillon", "type": "sequence", "text": "Sonner les cloches dans l'ordre du chant", "hint": "L'aube, la neige, le sang, la nuit. Chaque cloche porte sa couleur.", "fail": "La rosace se ternit. Le chant reprend à l'aube.", "targets": ["cloche_aube", "cloche_neige", "cloche_sang", "cloche_nuit"] },
				{ "id": "mesure", "type": "choice", "text": "Chanter la dernière mesure au lutrin", "hint": "Le lutrin t'attend sous la coupole.", "targets": ["lutrin_choeur"], "options": [
					{ "id": "chanter", "label": "Laisser les voix remplir la nef", "result": "Quarante voix montent de la pierre. Elles savaient qu'on viendrait." },
					{ "id": "silence", "label": "Rendre le chœur au silence", "result": "La dernière note s'éteint d'elle-même. Ils peuvent dormir." } ] },
			],
			"states": { "before": "Le froid a couvert quelque chose ici. Le journal du chantre est resté ouvert près du chœur.", "active": "La rosace répond à chaque note juste.", "resolved": "La cathédrale respire. La porte de la sacristie est ouverte.", "abandoned": "La rosace s'éteint. Le journal restera ouvert." },
			"rewards": [
				{ "id": "souffle_choeur", "type": "buff", "label": "Souffle du chœur", "text": "Tu te déplaces un peu plus vite." },
				{ "id": "sacristie", "type": "shortcut", "label": "Porte de la sacristie", "text": "Une sortie directe s'ouvre près du chœur." },
			],
		},
		{
			"id": "huile_guetteur", "monument": "tour_balise", "trigger": "carnet_guetteur",
			"title": "La dernière huile du guetteur",
			"synopsis": "« Je garde trois jarres pour la nuit où ils reviendront. » Le brasier du sommet n'a jamais été rallumé.",
			"link": "Le rapport raconte la chute de l'avant-poste. La campagne ne vérifie jamais ce que tu en fais.",
			"steps": [
				{ "id": "jarres", "type": "collect", "text": "Réunir les jarres d'huile", "hint": "Une jarre sur l'échafaudage, une dans la chambre, une dans la réserve.", "targets": ["huile_echafaudage", "huile_chambre", "huile_reserve"],
					"notes": { "huile_echafaudage": "La jarre est marquée d'une croix. Dessous, une liste de noms.", "huile_chambre": "Le lit est fait. Personne n'y a dormi la dernière nuit.", "huile_reserve": "Les vannes portent des repères gravés : bas à droite, milieu en bas, haut à gauche." } },
				{ "id": "circuit", "type": "align", "text": "Régler les trois vannes du circuit", "hint": "Vanne basse à droite, vanne du milieu en bas, vanne haute à gauche.", "targets": ["vanne_basse", "vanne_milieu", "vanne_haute"], "labels": ["Aiguille en haut", "Aiguille à droite", "Aiguille en bas", "Aiguille à gauche"], "solution": { "vanne_basse": 1, "vanne_milieu": 2, "vanne_haute": 3 } },
				{ "id": "rapport", "type": "choice", "text": "Décider du rapport, au sommet", "hint": "Le rapport est sur la terrasse, à côté du feu.", "targets": ["rapport"], "options": [
					{ "id": "transmettre", "label": "Garder le rapport : la vérité doit se savoir", "result": "L'ordre venait du Souverain : laisser l'avant-poste mourir pour gagner une nuit." },
					{ "id": "bruler", "label": "Brûler le rapport : les familles ont assez souffert", "result": "Le papier se tord. En bas, on dira qu'ils ont tenu jusqu'au bout." } ] },
			],
			"states": { "before": "La tour est froide. Un carnet traîne au corps de garde.", "active": "L'huile sent encore la résine.", "resolved": "Le feu brûle. Le monte-charge extérieur mène au sommet.", "abandoned": "Le vent referme le carnet." },
			"rewards": [
				{ "id": "lanterne_guetteur", "type": "cosmetic", "label": "Lanterne du guetteur", "text": "Ta lumière devient bleue." },
				{ "id": "monte_charge", "type": "shortcut", "label": "Monte-charge", "text": "Le plateau dehors, à droite de la tour, rejoint la terrasse." },
				{ "id": "lore_rapport", "type": "lore", "label": "Rapport de l'avant-poste", "text": "« Ordre reçu. Nous ne sonnerons pas l'alarme. »", "only_if": "transmettre" },
			],
		},
		{
			"id": "serment_sentinelles", "monument": "porte_statues", "trigger": "capitaine",
			"title": "Le serment des sentinelles",
			"synopsis": "« Quatre clans ont juré de tenir cette porte. Un seul a payé. Trouve les plaques, et tu sauras lequel. »",
			"link": "Le clan du Loup est celui de Vaelen. Cela éclaire son passé sans changer la campagne.",
			"steps": [
				{ "id": "plaques", "type": "collect", "text": "Lire les plaques du serment", "hint": "Une plaque dans la cour, une au corps de garde, une près du treuil.", "targets": ["plaque_cour", "plaque_garde", "plaque_treuil"],
					"notes": { "plaque_cour": "« Le Loup regarde vers le bas : il pleure les siens. L'Ours tourne le dos, à gauche. »", "plaque_garde": "« Le Corbeau garde les yeux à droite, vers la route. »", "plaque_treuil": "« Le Cerf aussi baisse la tête. »" } },
				{ "id": "blasons", "type": "align", "text": "Orienter les quatre blasons", "hint": "Le Loup et le Cerf vers le bas, le Corbeau à droite, l'Ours à gauche.", "targets": ["blason_loup", "blason_corbeau", "blason_cerf", "blason_ours"], "labels": ["Le blason regarde vers le haut", "Le blason regarde à droite", "Le blason regarde vers le bas", "Le blason regarde à gauche"], "solution": { "blason_loup": 2, "blason_corbeau": 1, "blason_cerf": 2, "blason_ours": 3 } },
				{ "id": "dette", "type": "choice", "text": "Régler la dette au registre", "hint": "Le registre est ouvert devant la grande niche.", "targets": ["registre_dettes"], "options": [
					{ "id": "effacer", "label": "Effacer la dette du clan du Loup", "result": "L'encre pâlit. La grande sentinelle relève son épée d'un pouce." },
					{ "id": "assumer", "label": "Signer, et prendre la dette à ton nom", "result": "Ta signature sèche aussitôt. Quelqu'un, quelque part, est libre." } ] },
			],
			"states": { "before": "Les statues semblent attendre un nom.", "active": "Les blasons grincent sur leurs axes.", "resolved": "Les feux de la grande niche ne s'éteindront plus.", "abandoned": "La sentinelle hoche la tête. Elle a l'habitude." },
			"rewards": [
				{ "id": "embleme_loup", "type": "cosmetic", "label": "Emblème du Loup", "text": "Un blason à porter sur la cape." },
				{ "id": "lore_serment", "type": "lore", "label": "Le serment des quatre clans", "text": "Trois clans sont partis la première nuit. Le Loup est resté." },
			],
		},
		{
			"id": "echo_racines", "monument": "crypte", "trigger": "archeologue",
			"title": "L'écho sous les racines",
			"synopsis": "« Ces cristaux répètent ce qu'ils ont entendu. Rapporte-moi cinq éclats, et la crypte nous parlera. »",
			"link": "La fresque montre les quatre piliers vivants avant leur chute. C'est un éclairage, jamais une condition.",
			"steps": [
				{ "id": "eclats", "type": "collect", "text": "Rassembler les éclats résonnants", "hint": "Trois éclats dans la salle basse, deux sur la terrasse du fond.", "targets": ["eclat_1", "eclat_2", "eclat_3", "eclat_4", "eclat_5"],
					"notes": { "eclat_1": "L'éclat murmure : « le Vide… »", "eclat_2": "L'éclat murmure : « …a bu l'eau… »", "eclat_3": "L'éclat murmure : « …l'eau a usé la pierre… »", "eclat_4": "L'éclat murmure : « …la pierre a gardé les racines. »", "eclat_5": "L'éclat vibre avec les quatre grands cristaux du fond." } },
				{ "id": "chant", "type": "sequence", "text": "Faire chanter les grands cristaux dans l'ordre", "hint": "Le Vide, l'eau, la pierre, les racines.", "fail": "L'écho se brouille. Reprends au Vide.", "targets": ["cristal_vide", "cristal_eau", "cristal_pierre", "cristal_racine"] },
				{ "id": "fresque", "type": "choice", "text": "Lire la fresque derrière le mur", "hint": "Le mur du fond s'est ouvert.", "targets": ["fresque"], "options": [
					{ "id": "reveler", "label": "Tout raconter à l'archéologue", "result": "« Alors les gardiens n'étaient pas des monstres. Il faudra l'écrire. »" },
					{ "id": "taire", "label": "Garder ce secret pour toi", "result": "Tu souffles la lumière. Certaines choses ont mérité l'oubli." } ] },
			],
			"states": { "before": "Les cristaux se taisent quand tu approches.", "active": "Les cristaux répètent tes pas.", "resolved": "La chambre des racines reste ouverte.", "abandoned": "L'archéologue range ses carnets et t'attend." },
			"rewards": [
				{ "id": "chambre_racines", "type": "shortcut", "label": "Chambre des racines", "text": "La salle cachée reste accessible." },
				{ "id": "lore_piliers", "type": "lore", "label": "Les quatre piliers vivants", "text": "Ils n'ont pas été vaincus. Ils ont été abandonnés.", "only_if": "reveler" },
			],
		},
		{
			"id": "arpenteur_precipice", "monument": "ruines", "trigger": "sacoche",
			"title": "L'arpenteur du précipice",
			"synopsis": "La sacoche contient un croquis inachevé : un passage sûr au-dessus du vide. Il manque trois plans.",
			"link": "Le tracé longe la Cicatrice. La route de la campagne passe ailleurs.",
			"steps": [
				{ "id": "plans", "type": "collect", "text": "Récupérer les plans de l'arpenteur", "hint": "Un plan sur une pile au-dessus du vide, un sur le chemin de ronde, un en haut du donjon. Ne t'arrête pas sur les planches.", "targets": ["plan_pile", "plan_ronde", "plan_donjon"],
					"notes": { "plan_pile": "« Borne ouest : viser à droite, vers le donjon. »", "plan_ronde": "« Borne est : viser à gauche. »", "plan_donjon": "« Borne nord : viser en bas, vers l'esplanade. »" } },
				{ "id": "bornes", "type": "align", "text": "Orienter les trois bornes de visée", "hint": "Borne ouest à droite, borne est à gauche, borne nord en bas.", "targets": ["borne_ouest", "borne_est", "borne_nord"], "labels": ["La visée pointe en haut", "La visée pointe à droite", "La visée pointe en bas", "La visée pointe à gauche"], "solution": { "borne_ouest": 1, "borne_est": 3, "borne_nord": 2 } },
				{ "id": "trace", "type": "choice", "text": "Achever le tracé en haut du donjon", "hint": "La table de l'arpenteur est au dernier étage du donjon.", "targets": ["table_arpenteur"], "options": [
					{ "id": "signer", "label": "Signer du nom de l'arpenteur", "result": "« Tracé achevé par Ysolde Marn, arpenteuse. » Le nom restera." },
					{ "id": "partager", "label": "Laisser la carte ouverte à tous", "result": "Pas de nom. Juste une ligne claire au-dessus du vide." } ] },
			],
			"states": { "before": "Le vent tourne les pages d'une sacoche oubliée.", "active": "Les planches ne tiennent qu'un instant.", "resolved": "Un pont solide mène à la première pile.", "abandoned": "Le vent reprend la sacoche." },
			"rewards": [
				{ "id": "pont_sur", "type": "shortcut", "label": "Pont de l'arpenteuse", "text": "Un passage sûr rejoint la première pile." },
				{ "id": "carte_arpenteuse", "type": "lore", "label": "Carte de l'arpenteuse", "text": "Au dos, une phrase : « Je n'ai jamais eu peur du vide, seulement de m'arrêter. »" },
			],
		},
		{
			"id": "coeur_forge", "monument": "forteresse", "trigger": "apprentie",
			"title": "Le cœur refroidi de la forge",
			"synopsis": "« Mon maître a gelé le cœur pour arrêter les machines. Il est resté de l'autre côté. Aide-moi à baisser la lave. »",
			"link": "Le prototype devait remplacer un pilier. L'histoire principale continue avec ou sans lui.",
			"steps": [
				{ "id": "vannes", "type": "align", "text": "Régler les vannes pour baisser la lave", "hint": "L'apprentie répète : ouest en bas, canal à droite, est en bas.", "targets": ["vanne_ouest", "vanne_canal", "vanne_est"], "labels": ["Aiguille en haut", "Aiguille à droite", "Aiguille en bas", "Aiguille à gauche"], "solution": { "vanne_ouest": 2, "vanne_canal": 1, "vanne_est": 2 } },
				{ "id": "pieces", "type": "collect", "text": "Traverser et réunir les pièces du prototype", "hint": "La chaussée est sortie de la lave. Les pièces sont de l'autre côté.", "targets": ["piece_soufflet", "piece_noyau", "piece_moule"],
					"notes": { "piece_soufflet": "La valve est encore tiède.", "piece_noyau": "Le noyau bat lentement, comme un cœur.", "piece_moule": "Au fond du moule, deux mains gravées : celle du maître et celle de l'apprentie." } },
				{ "id": "coeur", "type": "choice", "text": "Décider du sort du cœur", "hint": "Le cœur gelé est au centre du foyer.", "targets": ["coeur_forge"], "options": [
					{ "id": "rallumer", "label": "Rallumer la forge pour l'apprentie", "result": "Le feu revient. Elle pleure et travaille en même temps." },
					{ "id": "prototype", "label": "Emporter le prototype", "result": "Le noyau s'accorde à ta main. La forge, elle, ne battra plus." } ] },
			],
			"states": { "before": "La forge est froide au milieu de la lave.", "active": "La lave gronde sous la halle.", "resolved": "La chaussée restera hors de la lave.", "abandoned": "L'apprentie s'assoit près du canal. Elle attendra." },
			"rewards": [
				{ "id": "chaussee_forge", "type": "shortcut", "label": "Chaussée de la forge", "text": "Le canal reste franchissable." },
				{ "id": "lame_reforgee", "type": "cosmetic", "label": "Lame reforgée", "text": "Un tranchant de braise pour ton épée.", "only_if": "rallumer" },
				{ "id": "noyau_froid", "type": "cosmetic", "label": "Noyau froid", "text": "Un éclat bleu serti dans la garde de ton épée.", "only_if": "prototype" },
			],
		},
	]
