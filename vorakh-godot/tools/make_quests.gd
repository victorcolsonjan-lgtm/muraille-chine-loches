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
			"id": "q01_cathedral_choir",
			"monument": "cathedrale",
			"trigger": "beatrice",
			"giver": "Sœur Béatrice",
			"kind": "tour",
			"place": "au chœur de la Cathédrale de Givre, à l'est de la place",
			"act": 1,
			"level": 1,
			"needs": [],
			"xp": 100,
			"memory": "",
			"title": "Les trois cloches",
			"synopsis": "« Ta fille est vivante, Vaelen. Je l'ai vue passer. Le monstre l'emmène à la Citadelle. Sonne mes trois cloches : elles briseront un sceau. »",
			"link": "Sœur Béatrice a vu Élia vivante. Le monstre l'emmène à la Citadelle.",
			"steps": [
				{
					"id": "cloches",
					"type": "sequence",
					"text": "Sonne les cloches, du grave au clair",
					"hint": "Deux cloches sont près du chœur. La plus claire est à la tribune : prends l'escalier de la tour gauche.",
					"fail": "Mauvais ordre. Recommence par la plus grave.",
					"targets": ["cloche_grave", "cloche_moyenne", "cloche_claire"] },
				{
					"id": "prisme",
					"type": "align",
					"text": "Tourne le prisme vers la rosace",
					"hint": "Le prisme est au chœur. La rosace est au bout de la nef.",
					"targets": ["prisme_givre"],
					"labels": ["Le prisme regarde le chœur", "Le prisme regarde la cloche claire", "Le prisme regarde la rosace, au bout de la nef", "Le prisme regarde la porte de la sacristie"],
					"solution": {"prisme_givre": 2} },
				{
					"id": "partition",
					"type": "choice",
					"text": "Rapporte la partition à Béatrice",
					"hint": "Béatrice t'attend au chœur.",
					"targets": ["beatrice"],
					"options": [
						{"id": "chanter", "label": "Chanter pour les disparus", "result": "Toute la cathédrale chante avec toi."},
						{"id": "bruler_partition", "label": "Brûler la partition", "result": "Le silence revient."} ] } ],
			"states": {
				"before": "« Vaelen ? Approche. J'ai vu ta fille. »",
				"active": "« Les cloches. De la plus grave à la plus claire. »",
				"resolved": "« Le sceau est brisé. Ta fille pleurait, mais elle t'appelait. Elle sait que tu viendras. »",
				"abandoned": "« Reviens vite. Élia t'attend. »" },
			"rewards": [
				{"id": "carillon_givre", "type": "buff", "label": "Objet clé : Carillon de Givre", "text": "Tu te déplaces plus vite. La sacristie est ouverte."},
				{"id": "lore_choeur", "type": "lore", "label": "Lettre de Béatrice", "text": "« J'ai caché douze enfants dans la crypte. Je n'ai pas pu cacher Élia. »"} ] },
		{
			"id": "q02_beacon_oil",
			"monument": "tour_balise",
			"trigger": "eldrin",
			"giver": "Eldrin l'Éclaireur",
			"kind": "porteur",
			"place": "au pied de la Tour-balise, au sud-ouest",
			"act": 1,
			"level": 2,
			"needs": ["q01_cathedral_choir"],
			"xp": 150,
			"memory": "",
			"title": "La tour de guet",
			"synopsis": "« J'étais de garde, cette nuit-là. Quelqu'un a scié mon échafaudage pour m'empêcher de donner l'alerte. Regarde le bois, puis monte à la balise. »",
			"link": "Quelqu'un a ouvert la porte au monstre. Eldrin l'a vu : c'est le capitaine Alaric.",
			"steps": [
				{
					"id": "echafaudage",
					"type": "collect",
					"text": "Examine l'échafaudage",
					"hint": "Le pied, le garde-corps et le bout du plancher, à droite de la tour.",
					"targets": ["poteau_pied", "poteau_corde", "poteau_bout"],
					"notes": {"poteau_pied": "Le bois a été scié.", "poteau_corde": "La corde a été coupée au couteau.", "poteau_bout": "Un bouton d'uniforme. Celui d'un capitaine."} },
				{
					"id": "fiole",
					"type": "collect",
					"text": "Trouve la résine",
					"hint": "Trois fioles dans les étages. Prends celle qui coule encore.",
					"targets": ["fiole_claire"],
					"notes": {"fiole_claire": "Bonne résine. Elle brûlera."},
					"wrong": {"fiole_fendue": "Fiole fendue. Elle est vide.", "fiole_trouble": "Résine gelée. Elle ne brûlera pas."} },
				{
					"id": "balise",
					"type": "choice",
					"text": "Monte à la balise",
					"hint": "La vasque est sur la terrasse, tout en haut.",
					"targets": ["vasque"],
					"options": [
						{"id": "allumer", "label": "Rallumer la balise", "result": "Toute la vallée voit la lumière. Les gens reprennent espoir."},
						{"id": "garder", "label": "Donner l'huile aux familles", "result": "La tour reste noire, mais vingt familles auront chaud."} ] } ],
			"states": {
				"before": "« J'étais là, la nuit où ils ont pris les enfants. »",
				"active": "« Regarde l'échafaudage. Puis monte. »",
				"resolved": "« J'ai vu qui a ouvert la porte au monstre. C'est un homme de chez nous : le capitaine Alaric. »",
				"abandoned": "« Je reste ici, si tu changes d'avis. »" },
			"rewards": [
				{"id": "lanternes_economes", "type": "cosmetic", "label": "Objet clé : Lanterne bleue", "text": "Ta lumière devient bleue. Le monte-charge de la tour marche."},
				{"id": "lore_garde", "type": "lore", "label": "Journal d'Eldrin", "text": "« Minuit. Le ciel s'est ouvert. Alaric descend vers la porte. Pourquoi l'ouvre-t-il ? »"} ] },
		{
			"id": "q03_sentinel_oath",
			"monument": "porte_statues",
			"trigger": "alaric",
			"giver": "Capitaine Alaric",
			"kind": "horloge",
			"place": "devant la Porte des Sentinelles, au nord",
			"act": 2,
			"level": 3,
			"needs": ["q01_cathedral_choir", "q02_beacon_oil"],
			"xp": 200,
			"memory": "",
			"title": "Le traître",
			"synopsis": "« Oui, c'est moi. Le monstre allait tuer toute la ville. Il voulait les enfants, alors j'ai ouvert la porte. Trouve mon blason, et juge-moi. »",
			"link": "Alaric, l'ami de Vaelen, a livré les enfants pour sauver la ville.",
			"steps": [
				{
					"id": "statues",
					"type": "collect",
					"text": "Examine les deux statues",
					"hint": "Une de chaque côté de l'entrée.",
					"targets": ["statue_ouest", "statue_est"],
					"notes": {"statue_ouest": "Un loup est gravé sur le bouclier.", "statue_est": "Le visage d'Alaric. Quelqu'un l'a frappé au marteau."} },
				{
					"id": "blason",
					"type": "collect",
					"text": "Trouve le blason du loup",
					"hint": "Il est dans la tour de gauche.",
					"targets": ["blason_loup"],
					"notes": {"blason_loup": "Le loup. C'est le blason d'Alaric."},
					"wrong": {"blason_ours": "Un ours. Ce n'est pas le bon.", "blason_corbeau": "Un corbeau. Ce n'est pas le bon."} },
				{
					"id": "serment",
					"type": "choice",
					"text": "Juge Alaric",
					"hint": "Le registre est ouvert devant la grande niche.",
					"targets": ["registre_serment"],
					"options": [
						{"id": "sceller", "label": "Ne pas lui pardonner", "result": "Alaric baisse la tête et t'ouvre la porte."},
						{"id": "briser", "label": "Lui pardonner", "result": "Alaric pleure, et t'ouvre la porte."} ] } ],
			"states": {
				"before": "« Je savais que tu viendrais, Vaelen. »",
				"active": "« Mon blason est celui du loup. »",
				"resolved": "« La porte du nord est ouverte. Va voir Grum, dans les mines. Les enfants sont passés par là. »",
				"abandoned": "« Tu reviendras. Tu veux savoir pourquoi. »" },
			"rewards": [
				{"id": "sceau_guet", "type": "shortcut", "label": "Objet clé : Sceau du Guet", "text": "La Cité des Neiges est ouverte."},
				{"id": "lore_portes", "type": "lore", "label": "Marché d'Alaric", "text": "« Les enfants contre la ville. J'ai signé. Que Vaelen me pardonne un jour. »"} ] },
		{
			"id": "q04_mine_echoes",
			"monument": "mines",
			"trigger": "grum",
			"giver": "Grum des Profondeurs",
			"kind": "scribe",
			"place": "à l'entrée des mines, au fond de la Cité des Neiges",
			"act": 2,
			"level": 4,
			"needs": ["q03_sentinel_oath"],
			"xp": 250,
			"memory": "",
			"title": "La trace des enfants",
			"synopsis": "« Les soldats ont fait passer les enfants par mes galeries. Mes mineurs les ont suivis, et la roche est tombée. Rapporte trois cristaux : ils gardent leurs voix. »",
			"link": "Les enfants sont vivants. Le monstre a besoin d'eux.",
			"steps": [
				{"id": "puits", "type": "collect", "text": "Descends au puits", "hint": "Suis le rail du bas, sous la passerelle.", "targets": ["puits"], "notes": {"puits": "Des petites traces de pas. Les enfants sont passés ici."}},
				{
					"id": "eclats",
					"type": "collect",
					"text": "Prends les trois cristaux",
					"hint": "Un dans chaque wagonnet. Attention aux spectres.",
					"targets": ["eclat_a", "eclat_b", "eclat_c"],
					"notes": {"eclat_a": "« Les enfants sont vivants… »", "eclat_b": "« Il les emmène à la Citadelle… »", "eclat_c": "« N'aie pas peur, Élia… »"} },
				{
					"id": "galerie",
					"type": "choice",
					"text": "Va à la galerie effondrée",
					"hint": "Elle est derrière le puits.",
					"targets": ["galerie"],
					"options": [
						{"id": "liberer", "label": "Libérer l'âme des mineurs", "result": "Les pioches se taisent. Ils sont en paix."},
						{"id": "sceller_galerie", "label": "Fermer la galerie", "result": "Plus personne ne se perdra ici."} ] } ],
			"states": {
				"before": "« Tu cherches les enfants ? Moi aussi, je les ai cherchés. »",
				"active": "« Trois cristaux, dans les wagonnets. »",
				"resolved": "« Tu as entendu ? Le monstre ne tue pas les enfants. Il a besoin d'eux. Demande au Voyant pourquoi. »",
				"abandoned": "« Mes mineurs attendront. Ils ont l'habitude. »" },
			"rewards": [
				{"id": "pioche_resonnante", "type": "buff", "label": "Objet clé : Pioche de Grum", "text": "Tu frappes plus fort. La Crypte, les Ruines et le Hameau sont ouverts."},
				{"id": "lore_veines", "type": "lore", "label": "Carnet d'un mineur", "text": "« La petite Élia chante pour calmer les autres. Elle dit que son père arrive. »"} ] },
		{
			"id": "q05_crypt_roots",
			"monument": "crypte",
			"trigger": "voyant",
			"giver": "Le Voyant aux Racines",
			"kind": "voyant",
			"place": "dans la Crypte aux Cristaux, à l'est de la place",
			"act": 3,
			"level": 5,
			"needs": ["q04_mine_echoes"],
			"xp": 300,
			"memory": "",
			"title": "Le secret de la faille",
			"synopsis": "« La faille s'est déjà ouverte, autrefois. Des gardiens l'ont fermée. Compte les piliers qui portent un nom, et je te dirai comment. »",
			"link": "La lumière des enfants garde la faille ouverte. Pour les libérer, quelqu'un doit prendre leur place.",
			"steps": [
				{
					"id": "compte",
					"type": "answer",
					"text": "Compte les piliers gravés",
					"hint": "Fais le tour des piliers, puis réponds à la stèle.",
					"targets": ["stele"],
					"options": [
						{"id": "trois", "label": "Trois", "result": "Non. Il en manque un."},
						{"id": "quatre", "label": "Quatre", "ok": true, "result": "Quatre gardiens. Et une place vide."},
						{"id": "six", "label": "Six", "result": "Non. Deux piliers n'ont pas de nom."} ] },
				{
					"id": "braseros",
					"type": "collect",
					"text": "Allume deux braseros",
					"hint": "Choisis ceux qui sont loin de la glace.",
					"targets": ["brasero_sud", "brasero_nord"],
					"notes": {"brasero_sud": "Le feu prend.", "brasero_nord": "Le mur du fond s'ouvre."},
					"wrong": {"brasero_glace_o": "Trop près de la glace.", "brasero_glace_e": "Trop près de la glace."} },
				{
					"id": "fresque",
					"type": "choice",
					"text": "Regarde la fresque",
					"hint": "Le mur du fond s'est ouvert.",
					"targets": ["fresque"],
					"options": [
						{"id": "dire", "label": "Regarder jusqu'au bout", "result": "Le dernier gardien était un père, lui aussi."},
						{"id": "taire", "label": "Détourner les yeux", "result": "Tu as déjà compris."} ] } ],
			"states": {
				"before": "« Je sais pourquoi il a pris ta fille. »",
				"active": "« Compte les piliers gravés. »",
				"resolved": "« Le monstre se sert de la lumière des enfants pour garder la faille ouverte. Pour la fermer, un gardien doit prendre leur place. »",
				"abandoned": "« La vérité ne bougera pas. Reviens. »" },
			"rewards": [
				{"id": "eclat_cristallin", "type": "buff", "label": "Objet clé : Éclat Cristallin", "text": "Tu résistes mieux aux spectres."},
				{"id": "lore_pierres", "type": "lore", "label": "Prière des gardiens", "text": "« Un seul peut fermer la faille, s'il reste. Plusieurs peuvent la fermer, et rentrer. »"} ] },
		{
			"id": "q06_ruins_surveyor",
			"monument": "ruines",
			"trigger": "erudit",
			"giver": "L'Érudit Mille-Pattes",
			"kind": "erudit",
			"place": "aux Ruines du Précipice, au sud de la place",
			"act": 3,
			"level": 6,
			"needs": ["q05_crypt_roots"],
			"xp": 350,
			"memory": "",
			"title": "La route coupée",
			"synopsis": "« La route de la Citadelle s'est effondrée. Passe par les hautes arches et rapporte mon astrolabe. Je te trouverai un autre chemin. »",
			"link": "Il reste un seul chemin vers la Citadelle : le Grand Pont.",
			"steps": [
				{
					"id": "arches",
					"type": "collect",
					"text": "Passe les hautes arches",
					"hint": "Un repère sur la deuxième pile, un autre sur le chemin de ronde. Ne t'arrête pas sur les planches.",
					"targets": ["repere_pile", "repere_ronde"],
					"notes": {"repere_pile": "Premier repère trouvé.", "repere_ronde": "Second repère trouvé."} },
				{"id": "astrolabe", "type": "collect", "text": "Prends l'astrolabe", "hint": "Au dernier étage du donjon.", "targets": ["astrolabe"], "notes": {"astrolabe": "Tu as l'astrolabe."}},
				{
					"id": "releves",
					"type": "choice",
					"text": "Retourne voir l'Érudit",
					"hint": "Il attend sur l'esplanade.",
					"targets": ["erudit"],
					"options": [
						{"id": "transmettre", "label": "Donner la carte à tous", "result": "Les familles pourront fuir par ce chemin."},
						{"id": "effacer", "label": "Garder la carte secrète", "result": "Les soldats ne la trouveront pas."} ] } ],
			"states": {
				"before": "« Tu vas à la Citadelle ? La route n'existe plus. »",
				"active": "« L'astrolabe est en haut du donjon. »",
				"resolved": "« Il reste un chemin : le Grand Pont, après le port. Mais il te faut une arme contre le monstre. Va voir Ignis. »",
				"abandoned": "« Sans moi, tu tourneras en rond. »" },
			"rewards": [
				{"id": "compas_altitude", "type": "shortcut", "label": "Objet clé : Compas d'Altitude", "text": "Un pont solide rejoint les arches. La route des laves est ouverte."},
				{"id": "lore_arches", "type": "lore", "label": "Carte de l'Érudit", "text": "« Du port au Grand Pont, du Grand Pont à la Citadelle. Il n'y a pas d'autre route. »"} ] },
		{
			"id": "q07_cooled_heart",
			"monument": "forteresse",
			"trigger": "ignis",
			"giver": "Ignis, Maître de la Forge",
			"kind": "souverain",
			"place": "dans la Forge du Volcan, à l'ouest de la place",
			"act": 4,
			"level": 7,
			"needs": ["q06_ruins_surveyor"],
			"xp": 400,
			"memory": "",
			"title": "Une arme contre lui",
			"synopsis": "« Aucune lame ne blesse ce monstre. Mais je peux changer la tienne. Ferme la vanne de lave, puis prends le cœur qui bat encore. »",
			"link": "Ignis a forgé une lame de feu. Elle peut blesser le monstre.",
			"steps": [
				{
					"id": "vanne",
					"type": "align",
					"text": "Ferme la vanne de la Cité des Laves",
					"hint": "Dans la Cité des Laves, sur la porte du pont. Aiguille en bas.",
					"targets": ["vanne_secondaire"],
					"labels": ["Aiguille en haut : ouverte", "Aiguille à droite : à demi ouverte", "Aiguille en bas : fermée", "Aiguille à gauche : à demi ouverte"],
					"solution": {"vanne_secondaire": 2},
					"wrong": {"vanne_ouest": "Ce n'est pas la bonne vanne.", "vanne_est": "Ce n'est pas la bonne vanne."} },
				{
					"id": "noyau",
					"type": "collect",
					"text": "Prends le cœur qui bat",
					"hint": "Trois noyaux au fond de la halle. Un seul bat.",
					"targets": ["noyau_tiede"],
					"notes": {"noyau_tiede": "Celui-ci bat encore."},
					"wrong": {"noyau_froid": "Celui-ci est mort.", "noyau_brulant": "Celui-ci est trop chaud."} },
				{
					"id": "prototype",
					"type": "choice",
					"text": "Décide du soldat de métal",
					"hint": "Il est au centre du foyer.",
					"targets": ["prototype"],
					"options": [
						{"id": "detruire", "label": "Détruire le soldat du monstre", "result": "Il ne servira jamais le monstre."},
						{"id": "achever", "label": "Le finir, pour nous", "result": "Un soldat de métal se lève. Il est de ton côté."} ] } ],
			"states": {"before": "« Avec cette lame, tu ne lui feras rien. »", "active": "« La vanne est dans la Cité des Laves. »", "resolved": "« Voilà. Ta lame brûle, maintenant. Même lui, il la sentira. »", "abandoned": "« Mon feu reste allumé. »"},
			"rewards": [
				{"id": "gantelet_cendre", "type": "buff", "label": "Objet clé : Gantelet de Cendre", "text": "Ta lame brûle les spectres. La route du port est ouverte."},
				{"id": "lore_fonderies", "type": "lore", "label": "Commande du monstre", "text": "« Forge-moi des soldats qui n'ont pas peur. » Ignis a répondu non, et a perdu un œil."} ] },
		{
			"id": "q08_sky_anchors",
			"monument": "port",
			"trigger": "aria",
			"giver": "Aria la Navigatrice",
			"kind": "tisserande",
			"place": "sur l'Île du Port, au-delà de la Cathédrale",
			"act": 4,
			"level": 8,
			"needs": ["q07_cooled_heart"],
			"xp": 450,
			"memory": "",
			"title": "Le bateau des enfants",
			"synopsis": "« Je connais la route du Grand Pont. Mais les chaînes de l'île vont lâcher. Vérifie mes trois runes, et tends l'ancre vers le sud. »",
			"link": "Aria a transporté les enfants, de force. Elle ouvre la route du pont.",
			"steps": [
				{
					"id": "runes",
					"type": "collect",
					"text": "Vérifie les trois runes",
					"hint": "Au bord nord, près de l'église et au-dessus des quais.",
					"targets": ["rune_nord", "rune_eglise", "rune_quai"],
					"notes": {"rune_nord": "La rune tient.", "rune_eglise": "La rune tient encore.", "rune_quai": "La rune est réparée."} },
				{
					"id": "ancre",
					"type": "align",
					"text": "Tends l'ancre vers le sud",
					"hint": "Aiguille en bas.",
					"targets": ["ancre"],
					"labels": ["La chaîne tire au nord", "La chaîne tire à l'est", "La chaîne tire au sud, vers la citadelle", "La chaîne tire à l'ouest"],
					"solution": {"ancre": 2} },
				{
					"id": "journal",
					"type": "choice",
					"text": "Remplis le journal d'Aria",
					"hint": "Il est ouvert sur le quai.",
					"targets": ["journal"],
					"options": [
						{"id": "noter", "label": "Écrire toute la vérité", "result": "Aria signe sous tes mots."},
						{"id": "omettre", "label": "Cacher sa faute", "result": "Aria te remercie à voix basse."} ] } ],
			"states": {
				"before": "« Je sais où mène ce pont. »",
				"active": "« Trois runes bleues. Puis l'ancre, vers le sud. »",
				"resolved": "« La route du pont est libre. C'est mon bateau qui a emmené les enfants. J'avais peur. Ramène-les, je t'en prie. »",
				"abandoned": "« Je comprends que tu m'en veuilles. »" },
			"rewards": [
				{"id": "boussole_ether", "type": "shortcut", "label": "Objet clé : Boussole d'Éther", "text": "Le Grand Pont est ouvert."},
				{"id": "lore_iles", "type": "lore", "label": "Liste des passagers", "text": "« Trente enfants. Lise, Tom, Anna, Élia. Que quelqu'un vienne les chercher. »"} ] },
		{
			"id": "q09_bridge_toll",
			"monument": "grand_pont",
			"trigger": "penitent",
			"giver": "Le Pénitent au Clocher",
			"kind": "penitent",
			"place": "à l'entrée du Grand Pont, au sud de l'Île du Port",
			"act": 5,
			"level": 9,
			"needs": ["q08_sky_anchors"],
			"xp": 500,
			"memory": "",
			"title": "Le Grand Pont",
			"synopsis": "« La Citadelle est au bout de ce pont. Les spectres le gardent. Traverse, trouve la cloche fêlée, et la porte s'ouvrira. »",
			"link": "Le dernier sceau est brisé. Élia est en haut de la Citadelle.",
			"steps": [
				{"id": "traversee", "type": "collect", "text": "Traverse le pont", "hint": "Les spectres tiennent le milieu. Cours, ou frappe.", "targets": ["borne_centrale"], "notes": {"borne_centrale": "Tu as passé le milieu du pont."}},
				{
					"id": "cloche",
					"type": "collect",
					"text": "Trouve la cloche fêlée",
					"hint": "Sonne les trois cloches. La fêlée sonne faux.",
					"targets": ["cloche_felee"],
					"notes": {"cloche_felee": "Elle sonne faux. C'est elle."},
					"wrong": {"cloche_juste_a": "Elle sonne juste. Ce n'est pas elle.", "cloche_juste_b": "Elle sonne juste. Ce n'est pas elle."} },
				{
					"id": "tribut",
					"type": "choice",
					"text": "Ouvre la porte de la Citadelle",
					"hint": "Le péage est devant la porte sud.",
					"targets": ["tronc_peage"],
					"options": [
						{"id": "payer", "label": "Payer pour les suivants", "result": "Après toi, tout le monde passera."},
						{"id": "passer", "label": "Passer sans payer", "result": "La porte s'ouvre quand même."} ] } ],
			"states": {
				"before": "« Tu es le père de la petite qui chante ? »",
				"active": "« Traverse. Trouve la cloche fêlée. »",
				"resolved": "« C'était le dernier sceau. Le soir, j'entends chanter ta fille. Elle est tout en haut. Va. »",
				"abandoned": "« Elle chante encore. Ne tarde pas. »" },
			"rewards": [
				{"id": "jeton_traversee", "type": "shortcut", "label": "Objet clé : Jeton de passage", "text": "La Citadelle Céleste est ouverte."},
				{"id": "lore_passeurs", "type": "lore", "label": "Chanson d'Élia", "text": "« Papa a des cornes sur son casque. Papa n'a peur de personne. Papa vient me chercher. »"} ] },
		{
			"id": "q10_inverted_lantern",
			"monument": "citadelle_celeste",
			"trigger": "observateur",
			"giver": "L'Observateur aux Yeux Multiples",
			"kind": "observateur",
			"place": "sous la rosace de la Citadelle Céleste, au bout du Grand Pont",
			"act": 5,
			"level": 10,
			"needs": ["q09_bridge_toll"],
			"xp": 550,
			"memory": "",
			"title": "Sauver Élia",
			"synopsis": "« Tu veux ta fille, chevalier ? Elle est dans ma lanterne. Trouve son ombre, retourne la lanterne, et viens me parler du prix. »",
			"link": "Élia est libre.",
			"steps": [
				{
					"id": "ombre",
					"type": "collect",
					"text": "Trouve l'ombre d'Élia",
					"hint": "Trois ombres au sol. Celle d'Élia marche vers la lumière.",
					"targets": ["ombre_libre"],
					"notes": {"ombre_libre": "C'est elle. C'est Élia."},
					"wrong": {"ombre_sage_a": "Ce n'est pas elle.", "ombre_sage_b": "Ce n'est pas elle."} },
				{
					"id": "lanterne",
					"type": "align",
					"text": "Retourne la lanterne",
					"hint": "La flamme doit brûler vers le bas.",
					"targets": ["lanterne_laiton"],
					"labels": ["La flamme monte", "La flamme penche vers toi", "La flamme brûle vers le bas", "La flamme penche vers la faille"],
					"solution": {"lanterne_laiton": 2} },
				{
					"id": "regard",
					"type": "choice",
					"text": "Affronte le monstre",
					"hint": "Il attend sous la rosace.",
					"targets": ["observateur"],
					"options": [
						{"id": "accepter", "label": "Prendre la place d'Élia", "result": "« Papa ? » Élia sort de la lumière. Tu y entres."},
						{"id": "refuser", "label": "Briser la lanterne et fuir avec elle", "result": "La lanterne éclate. Tu serres ta fille contre toi."},
						{"id": "partager", "label": "Fermer la faille tous ensemble", "needs": "partage", "result": "Isaure, Corvin, Odran : ils sont tous venus."} ] } ],
			"states": {"before": "« Je t'attendais, père. »", "active": "« Trouve son ombre. »", "resolved": "« Alors c'est ton choix. Reprends ton enfant. »", "abandoned": "« Tu abandonnes déjà ta fille ? »"},
			"rewards": [
				{"id": "oeil_laiton", "type": "cosmetic", "label": "Objet clé : Œil du monstre", "text": "Il ne regardera plus personne."},
				{"id": "lore_ailleurs", "type": "lore", "label": "Mot d'Élia", "text": "« Je savais que tu viendrais. »"} ] },
		{
			"id": "s01_weeping_automaton",
			"monument": "hameau",
			"trigger": "pleureur",
			"giver": "L'Automate Pleureur",
			"kind": "automate",
			"place": "au Hameau des Exécuteurs, à l'est de la Porte des Sentinelles",
			"act": 3,
			"level": 5,
			"needs": ["q04_mine_echoes"],
			"xp": 120,
			"memory": "",
			"mandatory": false,
			"title": "Les jouets perdus",
			"synopsis": "« Je gardais les enfants du village. Le monstre les a pris. Rapporte leurs trois jouets, et joue leur berceuse. »",
			"link": "L'automate attend le retour des enfants du village.",
			"steps": [
				{
					"id": "jouets",
					"type": "collect",
					"text": "Rapporte trois jouets",
					"hint": "Un dans la grande salle, un à la cave, un à l'étage.",
					"targets": ["jouet_salle", "jouet_cave", "jouet_etage"],
					"notes": {"jouet_salle": "Un cheval de bois.", "jouet_cave": "Une poupée.", "jouet_etage": "Un dessin : une petite fille, et un chevalier à cornes."} },
				{"id": "boite", "type": "sequence", "text": "Joue la berceuse", "hint": "Petit gong, moyen, puis grand.", "fail": "Fausse note. Recommence par le plus petit.", "targets": ["gong_petit", "gong_moyen", "gong_grand"]},
				{
					"id": "adieu",
					"type": "choice",
					"text": "Réponds à l'automate",
					"hint": "Il attend près du puits.",
					"targets": ["pleureur"],
					"options": [
						{"id": "verite", "label": "« Je vais les ramener. »", "result": "Il cesse de pleurer."},
						{"id": "mensonge", "label": "« Ils dorment. »", "result": "« Alors je ne ferai pas de bruit. »"} ] } ],
			"states": {"before": "Il pleure. Ses mains tiennent une petite chaussure.", "active": "« Trois jouets. Et leur berceuse. »", "resolved": "« Merci. Ramène-les, chevalier. Je laisse la lumière allumée. »", "abandoned": "Il se remet à pleurer."},
			"rewards": [
				{"id": "ressort_automate", "type": "buff", "label": "Objet clé : Ressort de l'automate", "text": "Tu guéris plus vite."},
				{"id": "lore_dessin", "type": "lore", "label": "Dessin d'Élia", "text": "« Mon papa et moi. »"} ] } ]
