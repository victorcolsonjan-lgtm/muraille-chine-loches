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
		q.giver = data["giver"]
		q.giver_kind = data["kind"]
		q.place = data["place"]
		q.act = data["act"]
		q.memory = data["memory"]
		q.xp_reward = data["xp"]
		q.required_level = data["level"]
		q.mandatory = data.get("mandatory", true)
		for r: String in data["needs"]:
			q.required_quests.append(StringName(r))
		for s: Dictionary in data["steps"]:
			var ids: Array = []
			for t: String in s["targets"]:
				ids.append(StringName(t))
			s["targets"] = ids
			for key in ["solution", "notes", "wrong"]:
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
			"id": "q01_cathedral_choir", "monument": "cathedrale", "trigger": "beatrice", "giver": "Sœur Béatrice", "kind": "tour",
			"place": "au chœur de la Cathédrale de Givre, à l'est de la place", "act": 1, "level": 1, "needs": [], "xp": 100, "memory": "la voix",
			"title": "Le chant brisé de la rosace",
			"synopsis": "« J'ai avalé leurs visages pour qu'ils ne gèlent pas. Quarante choristes, une seule gorge. Sonne les trois cloches, du plus grave au plus clair, et la glace rendra ce qu'elle m'a pris. »",
			"link": "Béatrice a gardé la voix de Vaelen : c'est pour cela qu'il ne parle jamais.",
			"steps": [
				{ "id": "cloches", "type": "sequence", "text": "Écouter les trois cloches gelées, de la plus grave à la plus claire", "hint": "Deux cloches encadrent le chœur. La plus claire est à la tribune, sous la rosace : l'escalier de la tour gauche y mène.", "fail": "La glace étouffe la note. Reprends par la cloche la plus grave, près du mur.", "targets": ["cloche_grave", "cloche_moyenne", "cloche_claire"] },
				{ "id": "prisme", "type": "align", "text": "Réaligner le prisme de givre sur l'autel", "hint": "Le prisme doit boire la lumière de la rosace : tourne-le vers la nef.", "targets": ["prisme_givre"], "labels": ["Le prisme regarde le chœur", "Le prisme regarde la cloche claire", "Le prisme regarde la rosace, au bout de la nef", "Le prisme regarde la porte de la sacristie"], "solution": { "prisme_givre": 2 } },
				{ "id": "partition", "type": "choice", "text": "Rapporter la partition brisée à Sœur Béatrice", "hint": "La glace de l'autel s'est fendue sur une partition. Béatrice l'attend.", "targets": ["beatrice"], "options": [
					{ "id": "chanter", "label": "Chanter la partition avec les morts", "result": "Quarante voix sortent d'une seule bouche. L'une d'elles est la tienne." },
					{ "id": "bruler_partition", "label": "Brûler la partition et les laisser dormir", "result": "Les visages se ferment un à un. Le dernier te sourit comme à un frère." } ] },
			],
			"states": { "before": "Sous la glace, quelque chose retient sa respiration.", "active": "« Écoute. Le grave porte, l'aigu pardonne. »", "resolved": "« Ta voix te va bien. Ne t'en sers pas pour mentir. »", "abandoned": "Les quarante visages se détournent ensemble." },
			"rewards": [
				{ "id": "carillon_givre", "type": "buff", "label": "Objet clé : Carillon de Givre", "text": "Tu te déplaces un peu plus vite. La sacristie s'ouvre." },
				{ "id": "lore_choeur", "type": "lore", "label": "Chronique du Chœur Muet", "text": "« Le onzième veilleur chantait faux. Nous lui avions gardé la place du milieu. »" },
			],
		},
		{
			"id": "q02_beacon_oil", "monument": "tour_balise", "trigger": "eldrin", "giver": "Eldrin l'Éclaireur", "kind": "porteur",
			"place": "au pied de la Tour-balise, au sud-ouest", "act": 1, "level": 2, "needs": ["q01_cathedral_choir"], "xp": 150, "memory": "la lumière",
			"title": "La dernière huile du guetteur",
			"synopsis": "« J'ai planté mes racines ici en attendant la relève. Regarde l'échafaudage avant d'y croire, puis trouve la résine qui ne ment pas. Il n'en reste qu'une. »",
			"link": "Eldrin a vu la balise s'éteindre la nuit de la Brèche. C'est Vaelen qui était monté la rallumer.",
			"steps": [
				{ "id": "echafaudage", "type": "collect", "text": "Inspecter les échafaudages de la tour-balise", "hint": "Le pied, le garde-corps et le bout du plancher, à droite de la tour.", "targets": ["poteau_pied", "poteau_corde", "poteau_bout"],
					"notes": { "poteau_pied": "Le bois est scié à moitié, de l'intérieur. Quelqu'un ne voulait pas qu'on descende.", "poteau_corde": "La corde est neuve. Le nœud est le tien.", "poteau_bout": "Des ongles dans le garde-corps. Et ton blason, gravé à l'envers." } },
				{ "id": "fiole", "type": "collect", "text": "Récupérer la fiole de résine intacte", "hint": "Trois fioles dans les étages. La bonne résine coule encore.", "targets": ["fiole_claire"], "notes": { "fiole_claire": "La résine glisse lentement contre le verre. Elle est vivante." },
					"wrong": { "fiole_fendue": "La fiole est fendue. Il ne reste qu'une croûte au fond.", "fiole_trouble": "La résine a gelé en étoile. Elle ne brûlera plus." } },
				{ "id": "balise", "type": "choice", "text": "Décider de la dernière huile, au sommet", "hint": "La vasque de la balise est sur la terrasse.", "targets": ["vasque"], "options": [
					{ "id": "allumer", "label": "Rallumer la balise", "result": "Le feu prend. Tout en bas, un à un, des volets s'ouvrent." },
					{ "id": "garder", "label": "Garder l'huile pour la retraite", "result": "La tour reste noire. Vingt lanternes vivront une nuit de plus." } ] },
			],
			"states": { "before": "Des lanternes se balancent sans vent.", "active": "« Ne monte pas par devoir. Monte pour voir. »", "resolved": "« Le monte-charge fonctionne. J'ai passé vingt ans à ne pas l'utiliser. »", "abandoned": "Une lanterne s'éteint sur ses branches." },
			"rewards": [
				{ "id": "lanternes_economes", "type": "cosmetic", "label": "Objet clé : Lanternes Économes", "text": "Ta lumière devient bleue, et le monte-charge de la tour se débloque." },
				{ "id": "lore_garde", "type": "lore", "label": "Journal de Garde Nord", "text": "« Il est monté seul. La flamme a tenu jusqu'à l'aube. Pas lui. »" },
			],
		},
		{
			"id": "q03_sentinel_oath", "monument": "porte_statues", "trigger": "alaric", "giver": "Capitaine Alaric", "kind": "horloge",
			"place": "devant la Porte des Sentinelles, au nord", "act": 2, "level": 3, "needs": ["q01_cathedral_choir", "q02_beacon_oil"], "xp": 200, "memory": "la parole",
			"title": "Le serment des sentinelles",
			"synopsis": "« J'ai donné ma tête à garder et on me l'a perdue. Le reste tient l'heure. Regarde ce que mes deux statues ont juré, trouve le blason qui leur manque, et décide pour moi. »",
			"link": "Alaric a fermé la porte sur Vaelen. L'ordre était juste. Il ne s'en remet pas.",
			"steps": [
				{ "id": "statues", "type": "collect", "text": "Examiner les deux statues de pierre", "hint": "Une statue de chaque côté de l'entrée.", "targets": ["statue_ouest", "statue_est"],
					"notes": { "statue_ouest": "Sur l'écu : trois crocs, et un creux de la taille d'une main. « Celui qui est resté dehors. »", "statue_est": "Le visage a été martelé. Dessous, on lit encore : « le Loup baisse les yeux »." } },
				{ "id": "blason", "type": "collect", "text": "Retrouver le blason manquant dans le corps de garde", "hint": "La tour de gauche. Les statues ont décrit l'animal.", "targets": ["blason_loup"], "notes": { "blason_loup": "Le Loup, les yeux baissés. Au dos, un prénom gratté : le tien." },
					"wrong": { "blason_ours": "Un ours, tête haute. Celui-là est entré le premier.", "blason_corbeau": "Un corbeau, bec ouvert. Il a crié, puis il est entré." } },
				{ "id": "serment", "type": "choice", "text": "Sceller ou briser le serment de la porte", "hint": "Le registre est ouvert devant la grande niche.", "targets": ["registre_serment"], "options": [
					{ "id": "sceller", "label": "Sceller le serment : la porte garde sa loi", "result": "La sentinelle abaisse son épée. La porte du nord s'ouvre, et te compte." },
					{ "id": "briser", "label": "Briser le serment : plus personne ne restera dehors", "result": "Le registre se fend. La porte du nord s'ouvre, et ne se refermera plus." } ] },
			],
			"states": { "before": "Trois lanternes brûlent là où devrait être un visage.", "active": "« Tic. Je t'écoute. Tac. »", "resolved": "« La cité est derrière la salle, au nord. Dis-leur que j'ai ouvert. »", "abandoned": "Le balancier ralentit. Il a l'habitude d'attendre." },
			"rewards": [
				{ "id": "sceau_guet", "type": "shortcut", "label": "Objet clé : Sceau du Guet", "text": "La porte nord s'ouvre sur la Cité des Neiges." },
				{ "id": "lore_portes", "type": "lore", "label": "Édit des Portes Fermées", "text": "« À minuit, on ferme. Quel que soit le nom de celui qui frappe. »" },
			],
		},
		{
			"id": "q04_mine_echoes", "monument": "mines", "trigger": "grum", "giver": "Grum des Profondeurs", "kind": "scribe",
			"place": "à l'entrée des mines, au fond de la Cité des Neiges", "act": 2, "level": 4, "needs": ["q03_sentinel_oath"], "xp": 250, "memory": "le souffle",
			"title": "L'écho sous les rails",
			"synopsis": "« J'écris le nom de ceux qui tapent encore en bas. Ma plume va plus vite que leurs coups, et ça m'inquiète. Suis le rail du bas jusqu'au puits. Rapporte trois éclats. Et garde ton épée sortie. »",
			"link": "Les mineurs creusaient pour rejoindre Vaelen, enfermé dehors. Ils ont ouvert la faille par en dessous.",
			"steps": [
				{ "id": "puits", "type": "collect", "text": "Suivre le rail inférieur jusqu'au puits central", "hint": "Le rail du bas passe sous la passerelle.", "targets": ["puits"], "notes": { "puits": "Au fond du puits, quelqu'un compte à voix basse. Il s'arrête quand tu te penches." } },
				{ "id": "eclats", "type": "collect", "text": "Récupérer les éclats résonnants près des wagonnets", "hint": "Trois wagonnets, trois éclats. Les Esprits des Mines rôdent.", "targets": ["eclat_a", "eclat_b", "eclat_c"],
					"notes": { "eclat_a": "L'éclat vibre : « …encore un mètre… »", "eclat_b": "L'éclat vibre : « …je l'entends qui frappe, de l'autre côté… »", "eclat_c": "L'éclat vibre : « …Vaelen, tiens bon, on arrive. »" } },
				{ "id": "galerie", "type": "choice", "text": "Libérer l'esprit mineur ou sceller la galerie", "hint": "La galerie effondrée, derrière le puits.", "targets": ["galerie"], "options": [
					{ "id": "liberer", "label": "Libérer l'esprit : dire que tu es sorti", "result": "Les coups s'arrêtent. Une pioche tombe, puis dix. Puis le silence, enfin." },
					{ "id": "sceller_galerie", "label": "Sceller la galerie : la faille passe avant", "result": "La pierre retombe. De l'autre côté, on tape une fois, pour dire merci." } ] },
			],
			"states": { "before": "Une plume gratte dans le noir.", "active": "« Trois éclats. Je tiens déjà la page. »", "resolved": "« Ta page est toujours blanche, Vaelen. J'ai essayé de l'écrire. L'encre refuse. »", "abandoned": "La plume reprend, plus vite." },
			"rewards": [
				{ "id": "pioche_resonnante", "type": "buff", "label": "Objet clé : Pioche Résonnante", "text": "Tes coups portent plus fort. La Crypte, les Ruines et le Hameau sont ouverts." },
				{ "id": "lore_veines", "type": "lore", "label": "Carte des Veines Oubliées", "text": "Toutes les galeries convergent vers un point : la porte fermée." },
			],
		},
		{
			"id": "q05_crypt_roots", "monument": "crypte", "trigger": "voyant", "giver": "Le Voyant aux Racines", "kind": "voyant",
			"place": "dans la Crypte aux Cristaux, à l'est de la place", "act": 3, "level": 5, "needs": ["q04_mine_echoes"], "xp": 300, "memory": "la mémoire",
			"title": "L'écho sous les racines",
			"synopsis": "« J'ai fermé mes yeux pour ne garder que celui du milieu. Il voit six piliers. Combien portent encore un nom ? Compte, puis rends-leur du feu sans réveiller la glace. »",
			"link": "Les quatre piliers gravés sont ceux du Sceau. Le Voyant sait qu'il en fallait un cinquième, vivant.",
			"steps": [
				{ "id": "compte", "type": "answer", "text": "Compter les piliers gravés de la crypte", "hint": "Les gravures luisent faiblement, à hauteur d'homme. Fais le tour avant de répondre à la stèle.", "targets": ["stele"], "options": [
					{ "id": "trois", "label": "Trois", "result": "La stèle reste sombre. Un pilier t'a échappé." },
					{ "id": "quatre", "label": "Quatre", "ok": true, "result": "« Quatre morts pour quatre piliers. Et toi, tu étais déjà en route. »" },
					{ "id": "six", "label": "Six", "result": "La stèle reste sombre. Deux d'entre eux n'ont jamais eu de nom." } ] },
				{ "id": "braseros", "type": "collect", "text": "Allumer deux braseros froids sans briser les cristaux", "hint": "Deux braseros sont assez loin de la glace. Les autres la feraient éclater.", "targets": ["brasero_sud", "brasero_nord"], "notes": { "brasero_sud": "La flamme monte, droite. La glace ne bronche pas.", "brasero_nord": "Quelque chose, derrière le mur, se remet à pousser." },
					"wrong": { "brasero_glace_o": "Le cristal voisin gémit. Trop près : tu retiens ta flamme.", "brasero_glace_e": "Une fissure court dans la glace. Trop près : tu retiens ta flamme." } },
				{ "id": "fresque", "type": "choice", "text": "Recevoir la mémoire de l'architecte", "hint": "Le mur du fond s'est ouvert.", "targets": ["fresque"], "options": [
					{ "id": "dire", "label": "Demander que tout soit dit", "result": "Cinq silhouettes sur la fresque. La cinquième porte ta lanterne." },
					{ "id": "taire", "label": "Garder la fresque dans l'ombre", "result": "Tu couvres la cinquième silhouette de ta main. Elle est froide, et à ta taille." } ] },
			],
			"states": { "before": "Des racines respirent sous les dalles.", "active": "« Ne compte pas avec tes yeux. Les tiens sont neufs. »", "resolved": "« Maintenant tu te souviens. Pardon. »", "abandoned": "Le grand œil se ferme à demi." },
			"rewards": [
				{ "id": "eclat_cristallin", "type": "buff", "label": "Objet clé : Éclat Cristallin", "text": "Tu résistes mieux aux spectres." },
				{ "id": "lore_pierres", "type": "lore", "label": "Liturgie des Pierres", "text": "« Il faut un vivant pour tenir le cinquième pilier. Ou quelqu'un qui croit l'être. »" },
			],
		},
		{
			"id": "q06_ruins_surveyor", "monument": "ruines", "trigger": "erudit", "giver": "L'Érudit Mille-Pattes", "kind": "erudit",
			"place": "aux Ruines du Précipice, au sud de la place", "act": 3, "level": 6, "needs": ["q05_crypt_roots"], "xp": 350, "memory": "la mesure",
			"title": "L'arpenteur du précipice",
			"synopsis": "« Quarante jambes, et pas une seule qui ose le vide. Passe les hautes arches, prends mon astrolabe au sommet du donjon. Ensuite nous parlerons de ce qu'il mesure. »",
			"link": "L'astrolabe montre que la faille grandit à chaque pas de Vaelen.",
			"steps": [
				{ "id": "arches", "type": "collect", "text": "Traverser les arches supérieures instables", "hint": "Le premier repère est sur la deuxième pile, le second sur le chemin de ronde. Ne t'arrête pas sur les planches.", "targets": ["repere_pile", "repere_ronde"],
					"notes": { "repere_pile": "« Ne regarde pas en bas. Il n'y a pas de bas. »", "repere_ronde": "Le repère est usé par une seule main, posée mille fois." } },
				{ "id": "astrolabe", "type": "collect", "text": "Récupérer l'astrolabe fêlé au sommet", "hint": "Au dernier étage du donjon.", "targets": ["astrolabe"], "notes": { "astrolabe": "L'aiguille ne montre pas le nord. Elle te montre, toi." } },
				{ "id": "releves", "type": "choice", "text": "Transmettre les relevés ou les effacer", "hint": "L'Érudit attend sur l'esplanade.", "targets": ["erudit"], "options": [
					{ "id": "transmettre", "label": "Transmettre les relevés", "result": "« La faille s'ouvre d'un pas à chacun de tes pas. J'aurais préféré me tromper. »" },
					{ "id": "effacer", "label": "Effacer les relevés", "result": "La craie part sous ta paume. L'Érudit n'a rien vu. Il a tout noté." } ] },
			],
			"states": { "before": "Des pages tournent, quelque part au bord du vide.", "active": "« Marche. C'est l'immobilité qui tombe. »", "resolved": "« Le pont est solide, maintenant. C'est toi qui l'es moins. »", "abandoned": "Quarante jambes se replient en silence." },
			"rewards": [
				{ "id": "compas_altitude", "type": "shortcut", "label": "Objet clé : Compas d'Altitude", "text": "Un pont solide rejoint la première pile. La route des laves est ouverte." },
				{ "id": "lore_arches", "type": "lore", "label": "Plans des Arches Hautes", "text": "Dans la marge : « Le onzième pèse moins lourd qu'un homme. »" },
			],
		},
		{
			"id": "q07_cooled_heart", "monument": "forteresse", "trigger": "ignis", "giver": "Ignis, Maître de la Forge", "kind": "souverain",
			"place": "dans la Forge du Volcan, à l'ouest de la place", "act": 4, "level": 7, "needs": ["q06_ruins_surveyor"], "xp": 400, "memory": "la chaleur",
			"title": "Le cœur refroidi de la forge",
			"synopsis": "« J'étais roi. Ma couronne a coulé dans mes yeux, et j'ai vu plus clair. Au-dessus du pont de lave, dans ma cité, une vanne secondaire. Ferme-la. Puis passe le canal et prends le noyau qui bat encore. »",
			"link": "Le prototype devait remplacer Vaelen dans le Sceau. Il bat au rythme de son cœur disparu.",
			"steps": [
				{ "id": "vanne", "type": "align", "text": "Fermer la vanne secondaire au-dessus du pont de lave", "hint": "Elle est dans la Cité des Laves, sur la porte du pont. Aiguille en bas : fermée.", "targets": ["vanne_secondaire"], "labels": ["Aiguille en haut : ouverte", "Aiguille à droite : à demi ouverte", "Aiguille en bas : fermée", "Aiguille à gauche : à demi ouverte"], "solution": { "vanne_secondaire": 2 },
					"wrong": { "vanne_ouest": "La vanne principale. La toucher noierait la halle.", "vanne_est": "La vanne de décharge. La pression la tient ouverte." } },
				{ "id": "noyau", "type": "collect", "text": "Extraire le noyau de scorie encore tiède", "hint": "La chaussée est sortie de la lave. Trois noyaux au fond de la halle : cherche celui qui bat.", "targets": ["noyau_tiede"], "notes": { "noyau_tiede": "Il bat. Lentement. Tu cherches ton pouls pour comparer, et tu ne le trouves pas." },
					"wrong": { "noyau_froid": "Froid, terne, mort.", "noyau_brulant": "Trop chaud : la scorie se fend quand tu approches." } },
				{ "id": "prototype", "type": "choice", "text": "Décider du sort du prototype", "hint": "Le cœur gelé est au centre du foyer.", "targets": ["prototype"], "options": [
					{ "id": "detruire", "label": "Détruire le prototype : pas de second Vaelen", "result": "Le noyau se tait dans ta main. La forge reprend son souffle, et toi le tien." },
					{ "id": "achever", "label": "Achever le prototype : la vallée d'abord", "result": "Un cœur de métal se met à battre. Quelqu'un prendra ta place, si tu la quittes." } ] },
			],
			"states": { "before": "De l'or tiède goutte sur les dalles.", "active": "« La cité est à l'ouest de la porte des Sentinelles. Suis la cendre. »", "resolved": "« Ne me remercie pas. J'ai fabriqué ton remplaçant avant de te pleurer. »", "abandoned": "La couronne coule un peu plus bas." },
			"rewards": [
				{ "id": "gantelet_cendre", "type": "buff", "label": "Objet clé : Gantelet de Cendre", "text": "Ta lame brûle les spectres. Le passage vers l'Île du Port est ouvert." },
				{ "id": "lore_fonderies", "type": "lore", "label": "Registre des Fonderies", "text": "« Modèle n° 11. Taille : la sienne. Poids : corriger. »" },
			],
		},
		{
			"id": "q08_sky_anchors", "monument": "port", "trigger": "aria", "giver": "Aria la Navigatrice", "kind": "tisserande",
			"place": "sur l'Île du Port, au-delà de la Cathédrale", "act": 4, "level": 8, "needs": ["q07_cooled_heart"], "xp": 450, "memory": "la direction",
			"title": "Les chaînes d'Aeryn",
			"synopsis": "« Trois visages : celui qui part, celui qui reste, celui qui ment. Je tisse les chaînes de l'île avec les trois. Vérifie mes runes, tends l'ancre du quai, et tiens mon journal. Ma main tremble. »",
			"link": "L'île dérive vers la faille. Aria savait, et n'a prévenu personne.",
			"steps": [
				{ "id": "runes", "type": "collect", "text": "Vérifier les runes anti-gravité sur les terrasses", "hint": "Trois runes bleues : au bord nord, près de l'église, au-dessus des quais.", "targets": ["rune_nord", "rune_eglise", "rune_quai"],
					"notes": { "rune_nord": "La rune tient. Elle porte une île et le poids de ceux qui dorment dessus.", "rune_eglise": "La rune faiblit chaque fois que tu respires.", "rune_quai": "La rune est réparée au fil de soie. Trois sortes de nœuds." } },
				{ "id": "ancre", "type": "align", "text": "Stabiliser l'ancre du quai des dirigeables", "hint": "La chaîne doit tirer vers la citadelle, au sud : aiguille en bas.", "targets": ["ancre"], "labels": ["La chaîne tire au nord", "La chaîne tire à l'est", "La chaîne tire au sud, vers la citadelle", "La chaîne tire à l'ouest"], "solution": { "ancre": 2 } },
				{ "id": "journal", "type": "choice", "text": "Noter la dérive céleste dans le journal de bord", "hint": "Le journal est ouvert sur le quai.", "targets": ["journal"], "options": [
					{ "id": "noter", "label": "Noter la vraie dérive", "result": "« Onze brasses vers la faille. Que chacun le sache. » Deux des trois visages pleurent." },
					{ "id": "omettre", "label": "Écrire que l'île tient bon", "result": "« Rien à signaler. » Le troisième visage sourit." } ] },
			],
			"states": { "before": "Des pattes de laiton tricotent dans la brume.", "active": "« Bleu : ça tient. Violet : cours. »", "resolved": "« Le pont part du quai sud. On ne le prend qu'une fois. »", "abandoned": "Les trois visages regardent trois directions." },
			"rewards": [
				{ "id": "boussole_ether", "type": "shortcut", "label": "Objet clé : Boussole d'Éther", "text": "La barbacane nord du Grand Pont s'ouvre." },
				{ "id": "lore_iles", "type": "lore", "label": "Traité des Îles Liées", "text": "« Une île ne tombe pas. Elle est tirée. »" },
			],
		},
		{
			"id": "q09_bridge_toll", "monument": "grand_pont", "trigger": "penitent", "giver": "Le Pénitent au Clocher", "kind": "penitent",
			"place": "à l'entrée du Grand Pont, au sud de l'Île du Port", "act": 5, "level": 9, "needs": ["q08_sky_anchors"], "xp": 500, "memory": "le prix",
			"title": "Le péage du Grand Pont",
			"synopsis": "« ...ong. Je sonne un coup par mort. Il m'en manque un, et ma cloche est fausse. Passe au milieu du pont. Trouve la fêlée sur le pilier sud. Puis paie, ou passe. ...ong. »",
			"link": "Le mort qui manque à son compte, c'est Vaelen.",
			"steps": [
				{ "id": "traversee", "type": "collect", "text": "Traverser la section centrale du pont", "hint": "Les Spectres du Ciel tiennent le milieu du pont. Cours, ou frappe.", "targets": ["borne_centrale"], "notes": { "borne_centrale": "Sur la borne, dix noms. Le onzième emplacement est poli par le doute." } },
				{ "id": "cloche", "type": "collect", "text": "Trouver la cloche fêlée sur le pilier sud", "hint": "Trois cloches. Fais-les parler : la fêlée sonne court et faux.", "targets": ["cloche_felee"], "notes": { "cloche_felee": "Un son sec, comme un nom qu'on ravale." },
					"wrong": { "cloche_juste_a": "La note est longue et pleine. Ce n'est pas elle.", "cloche_juste_b": "La note est pure. Ce n'est pas elle." } },
				{ "id": "tribut", "type": "choice", "text": "Payer le tribut symbolique ou passer outre", "hint": "Le tronc du péage est devant la barbacane sud.", "targets": ["tronc_peage"], "options": [
					{ "id": "payer", "label": "Donner ton nom : le onzième mort", "result": "Loin derrière toi, une cloche sonne juste pour la première fois." },
					{ "id": "passer", "label": "Passer sans rien dire", "result": "La barbacane s'ouvre quand même. Derrière toi, le compte recommence." } ] },
			],
			"states": { "before": "Un glas, au loin, bute toujours sur le même coup.", "active": "« ...ong. »", "resolved": "« Traverse. Je sonnerai pour toi, quoi que tu décides. »", "abandoned": "La cloche se tait, et c'est pire." },
			"rewards": [
				{ "id": "jeton_traversee", "type": "shortcut", "label": "Objet clé : Jeton de Traversée", "text": "La Citadelle Céleste est ouverte." },
				{ "id": "lore_passeurs", "type": "lore", "label": "Charte des Passeurs", "text": "« On paie avec ce qu'on ne peut pas reprendre. »" },
			],
		},
		{
			"id": "q10_inverted_lantern", "monument": "citadelle_celeste", "trigger": "observateur", "giver": "L'Observateur aux Yeux Multiples", "kind": "observateur",
			"place": "sous la rosace de la Citadelle Céleste, au bout du Grand Pont", "act": 5, "level": 10, "needs": ["q09_bridge_toll"], "xp": 550, "memory": "le regard",
			"title": "La lanterne à l'envers",
			"synopsis": "« TU NOUS AS TENUS DEBOUT. NOUS T'AVONS REGARDÉ LE FAIRE. TROUVE L'OMBRE QUI N'EST PLUS À TOI. RETOURNE LA LANTERNE. ENSUITE, REGARDE-NOUS. »",
			"link": "L'Observateur est ce que la vallée a mis dans la faille pour ne pas la voir : son propre regard.",
			"steps": [
				{ "id": "ombre", "type": "collect", "text": "Observer l'ombre qui ne suit pas", "hint": "Trois silhouettes sur le sol. Deux fuient la grande lumière. La troisième marche vers elle.", "targets": ["ombre_libre"], "notes": { "ombre_libre": "L'ombre marche vers la lumière. Elle a ta taille. Elle ne t'attend plus." },
					"wrong": { "ombre_sage_a": "Cette ombre fuit la lumière, comme toutes les ombres.", "ombre_sage_b": "Elle fuit la lumière, elle aussi. Elle a peur, c'est tout." } },
				{ "id": "lanterne", "type": "align", "text": "Inverser la lanterne de laiton", "hint": "Le haut est en bas, ici. Fais comme la nef.", "targets": ["lanterne_laiton"], "labels": ["La flamme monte", "La flamme penche vers toi", "La flamme brûle vers le bas", "La flamme penche vers la faille"], "solution": { "lanterne_laiton": 2 } },
				{ "id": "regard", "type": "choice", "text": "Accepter ou refuser le regard de l'entité", "hint": "Tous les yeux sont ouverts. Ils t'attendent.", "targets": ["observateur"], "options": [
					{ "id": "accepter", "label": "Accepter le regard : tenir la faille, pour toujours", "result": "Mille paupières se ferment sur toi, doucement, comme on borde un enfant." },
					{ "id": "refuser", "label": "Refuser le regard : souffler la lanterne", "result": "La flamme hésite. Tu lui dis merci. Elle s'en va." } ] },
			],
			"states": { "before": "Quelque chose te regarde, avec patience.", "active": "« NOUS VOYONS. »", "resolved": "Les yeux sont clos.", "abandoned": "« NOUS POUVONS ATTENDRE. TOI, NON. »" },
			"rewards": [
				{ "id": "oeil_laiton", "type": "cosmetic", "label": "Objet clé : Œil de Laiton", "text": "Il ne voit rien. Il se souvient." },
				{ "id": "lore_ailleurs", "type": "lore", "label": "Fragment d'Ailleurs", "text": "« Ce n'est pas la mort qui a ouvert la faille. C'est le refus de la dire. »" },
			],
		},
		{
			"id": "s01_weeping_automaton", "monument": "hameau", "trigger": "pleureur", "giver": "L'Automate Pleureur", "kind": "automate",
			"place": "au Hameau des Exécuteurs, à l'est de la Porte des Sentinelles", "act": 3, "level": 5, "needs": ["q04_mine_echoes"], "xp": 120, "memory": "", "mandatory": false,
			"title": "Les larmes de l'automate",
			"synopsis": "« Je gardais les enfants de la taverne. Trois visages, pour qu'aucun ne pleure seul. Ils sont partis. Ce qui bouge encore là-dedans n'est pas eux. Rapporte ce qu'ils ont laissé. »",
			"link": "Facultative. La taverne hantée n'est jamais nécessaire pour avancer.",
			"steps": [
				{ "id": "jouets", "type": "collect", "text": "Reprendre trois souvenirs dans la taverne hantée", "hint": "Un dans la grande salle, un à la cave, un à l'étage. Les spectres y sont mauvais.", "targets": ["jouet_salle", "jouet_cave", "jouet_etage"],
					"notes": { "jouet_salle": "Un cheval de bois, la crinière usée par une petite main.", "jouet_cave": "Une poupée avec trois visages. Elle lui ressemble.", "jouet_etage": "Un dessin : dix bonshommes, et un onzième, dehors, dans la neige." } },
				{ "id": "boite", "type": "sequence", "text": "Rejouer la berceuse sur les trois gongs", "hint": "Petit, moyen, grand : la berceuse descend.", "fail": "Fausse note. Recommence par le plus petit.", "targets": ["gong_petit", "gong_moyen", "gong_grand"] },
				{ "id": "adieu", "type": "choice", "text": "Répondre à l'automate", "hint": "Il attend près du puits.", "targets": ["pleureur"], "options": [
					{ "id": "verite", "label": "Lui dire qu'ils ne reviendront pas", "result": "Les trois visages cessent de pleurer, l'un après l'autre." },
					{ "id": "mensonge", "label": "Lui dire qu'ils dorment", "result": "« Alors je vais marcher sans bruit. »" } ] },
			],
			"states": { "before": "Un cliquetis, puis un sanglot.", "active": "« Ils aimaient la berceuse du petit au grand. »", "resolved": "« Merci. J'ai remonté mon ressort pour la première fois depuis longtemps. »", "abandoned": "L'huile coule, sans bruit." },
			"rewards": [
				{ "id": "ressort_automate", "type": "buff", "label": "Ressort de l'automate", "text": "Tu récupères ta santé plus vite." },
				{ "id": "lore_dessin", "type": "lore", "label": "Le dessin des onze", "text": "Les enfants savaient. Les enfants savent toujours." },
			],
		},
	]
