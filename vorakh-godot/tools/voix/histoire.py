"""Récrit les textes des quêtes (tools/make_quests.gd) et le fichier des voix (data/narration.json).
python3 tools/voix/histoire.py ; puis tools/make_quests.gd, tools/voix/faire_voix.py, tools/make_bible.py"""
import json, re

# ---- quêtes. L'histoire tient en une phrase : un monstre a pris Élia, la fille de Vaelen ; neuf sceaux ferment la route de la Citadelle.
# d = dit au début, f = dit à la fin, lien = résumé du carnet, e = (consigne, où chercher), n = ce qu'on trouve, w = fausse piste, o = choix (étiquette, suite), g = gains
T = {
 "q01_cathedral_choir": dict(t="Les trois cloches",
  d="Ta fille est vivante, Vaelen. Je l'ai vue passer. Le monstre l'emmène à la Citadelle. Sonne mes trois cloches : elles briseront un sceau.",
  f="Le sceau est brisé. Ta fille pleurait, mais elle t'appelait. Elle sait que tu viendras.",
  avant="« Vaelen ? Approche. J'ai vu ta fille. »", actif="« Les cloches. De la plus grave à la plus claire. »", laisse="« Reviens vite. Élia t'attend. »",
  lien="Sœur Béatrice a vu Élia vivante. Le monstre l'emmène à la Citadelle.",
  e=[("Sonne les cloches, du grave au clair", "Deux cloches sont près du chœur. La plus claire est à la tribune : prends l'escalier de la tour gauche."), ("Tourne le prisme vers la rosace", "Le prisme est au chœur. La rosace est au bout de la nef."), ("Rapporte la partition à Béatrice", "Béatrice t'attend au chœur.")],
  rate="Mauvais ordre. Recommence par la plus grave.",
  o=[("Chanter pour les disparus", "Toute la cathédrale chante avec toi."), ("Brûler la partition", "Le silence revient.")],
  g=[("Carillon de Givre", "Tu te déplaces plus vite. La sacristie est ouverte."), ("Lettre de Béatrice", "« J'ai caché douze enfants dans la crypte. Je n'ai pas pu cacher Élia. »")]),
 "q02_beacon_oil": dict(t="La tour de guet",
  d="J'étais de garde, cette nuit-là. Quelqu'un a scié mon échafaudage pour m'empêcher de donner l'alerte. Regarde le bois, puis monte à la balise.",
  f="J'ai vu qui a ouvert la porte au monstre. C'est un homme de chez nous : le capitaine Alaric.",
  avant="« J'étais là, la nuit où ils ont pris les enfants. »", actif="« Regarde l'échafaudage. Puis monte. »", laisse="« Je reste ici, si tu changes d'avis. »",
  lien="Quelqu'un a ouvert la porte au monstre. Eldrin l'a vu : c'est le capitaine Alaric.",
  e=[("Examine l'échafaudage", "Le pied, le garde-corps et le bout du plancher, à droite de la tour."), ("Trouve la résine", "Trois fioles dans les étages. Prends celle qui coule encore."), ("Monte à la balise", "La vasque est sur la terrasse, tout en haut.")],
  n={"poteau_pied": "Le bois a été scié.", "poteau_corde": "La corde a été coupée au couteau.", "poteau_bout": "Un bouton d'uniforme. Celui d'un capitaine.", "fiole_claire": "Bonne résine. Elle brûlera."},
  w={"fiole_fendue": "Fiole fendue. Elle est vide.", "fiole_trouble": "Résine gelée. Elle ne brûlera pas."},
  o=[("Rallumer la balise", "Toute la vallée voit la lumière. Les gens reprennent espoir."), ("Donner l'huile aux familles", "La tour reste noire, mais vingt familles auront chaud.")],
  g=[("Lanterne bleue", "Ta lumière devient bleue. Le monte-charge de la tour marche."), ("Journal d'Eldrin", "« Minuit. Le ciel s'est ouvert. Alaric descend vers la porte. Pourquoi l'ouvre-t-il ? »")]),
 "q03_sentinel_oath": dict(t="Le traître",
  d="Oui, c'est moi. Le monstre allait tuer toute la ville. Il voulait les enfants, alors j'ai ouvert la porte. Trouve mon blason, et juge-moi.",
  f="La porte du nord est ouverte. Va voir Grum, dans les mines. Les enfants sont passés par là.",
  avant="« Je savais que tu viendrais, Vaelen. »", actif="« Mon blason est celui du loup. »", laisse="« Tu reviendras. Tu veux savoir pourquoi. »",
  lien="Alaric, l'ami de Vaelen, a livré les enfants pour sauver la ville.",
  e=[("Examine les deux statues", "Une de chaque côté de l'entrée."), ("Trouve le blason du loup", "Il est dans la tour de gauche."), ("Juge Alaric", "Le registre est ouvert devant la grande niche.")],
  n={"statue_ouest": "Un loup est gravé sur le bouclier.", "statue_est": "Le visage d'Alaric. Quelqu'un l'a frappé au marteau.", "blason_loup": "Le loup. C'est le blason d'Alaric."},
  w={"blason_ours": "Un ours. Ce n'est pas le bon.", "blason_corbeau": "Un corbeau. Ce n'est pas le bon."},
  o=[("Ne pas lui pardonner", "Alaric baisse la tête et t'ouvre la porte."), ("Lui pardonner", "Alaric pleure, et t'ouvre la porte.")],
  g=[("Sceau du Guet", "La Cité des Neiges est ouverte."), ("Marché d'Alaric", "« Les enfants contre la ville. J'ai signé. Que Vaelen me pardonne un jour. »")]),
 "q04_mine_echoes": dict(t="La trace des enfants",
  d="Les soldats ont fait passer les enfants par mes galeries. Mes mineurs les ont suivis, et la roche est tombée. Rapporte trois cristaux : ils gardent leurs voix.",
  f="Tu as entendu ? Le monstre ne tue pas les enfants. Il a besoin d'eux. Demande au Voyant pourquoi.",
  avant="« Tu cherches les enfants ? Moi aussi, je les ai cherchés. »", actif="« Trois cristaux, dans les wagonnets. »", laisse="« Mes mineurs attendront. Ils ont l'habitude. »",
  lien="Les enfants sont vivants. Le monstre a besoin d'eux.",
  e=[("Descends au puits", "Suis le rail du bas, sous la passerelle."), ("Prends les trois cristaux", "Un dans chaque wagonnet. Attention aux spectres."), ("Va à la galerie effondrée", "Elle est derrière le puits.")],
  n={"puits": "Des petites traces de pas. Les enfants sont passés ici.", "eclat_a": "« Les enfants sont vivants… »", "eclat_b": "« Il les emmène à la Citadelle… »", "eclat_c": "« N'aie pas peur, Élia… »"},
  o=[("Libérer l'âme des mineurs", "Les pioches se taisent. Ils sont en paix."), ("Fermer la galerie", "Plus personne ne se perdra ici.")],
  g=[("Pioche de Grum", "Tu frappes plus fort. La Crypte, les Ruines et le Hameau sont ouverts."), ("Carnet d'un mineur", "« La petite Élia chante pour calmer les autres. Elle dit que son père arrive. »")]),
 "q05_crypt_roots": dict(t="Le secret de la faille",
  d="La faille s'est déjà ouverte, autrefois. Des gardiens l'ont fermée. Compte les piliers qui portent un nom, et je te dirai comment.",
  f="Le monstre se sert de la lumière des enfants pour garder la faille ouverte. Pour la fermer, un gardien doit prendre leur place.",
  avant="« Je sais pourquoi il a pris ta fille. »", actif="« Compte les piliers gravés. »", laisse="« La vérité ne bougera pas. Reviens. »",
  lien="La lumière des enfants garde la faille ouverte. Pour les libérer, quelqu'un doit prendre leur place.",
  e=[("Compte les piliers gravés", "Fais le tour des piliers, puis réponds à la stèle."), ("Allume deux braseros", "Choisis ceux qui sont loin de la glace."), ("Regarde la fresque", "Le mur du fond s'est ouvert.")],
  n={"brasero_sud": "Le feu prend.", "brasero_nord": "Le mur du fond s'ouvre."},
  w={"brasero_glace_o": "Trop près de la glace.", "brasero_glace_e": "Trop près de la glace."},
  rep={"trois": "Non. Il en manque un.", "quatre": "Quatre gardiens. Et une place vide.", "six": "Non. Deux piliers n'ont pas de nom."},
  o=[("Regarder jusqu'au bout", "Le dernier gardien était un père, lui aussi."), ("Détourner les yeux", "Tu as déjà compris.")],
  g=[("Éclat Cristallin", "Tu résistes mieux aux spectres."), ("Prière des gardiens", "« Un seul peut fermer la faille, s'il reste. Plusieurs peuvent la fermer, et rentrer. »")]),
 "q06_ruins_surveyor": dict(t="La route coupée",
  d="La route de la Citadelle s'est effondrée. Passe par les hautes arches et rapporte mon astrolabe. Je te trouverai un autre chemin.",
  f="Il reste un chemin : le Grand Pont, après le port. Mais il te faut une arme contre le monstre. Va voir Ignis.",
  avant="« Tu vas à la Citadelle ? La route n'existe plus. »", actif="« L'astrolabe est en haut du donjon. »", laisse="« Sans moi, tu tourneras en rond. »",
  lien="Il reste un seul chemin vers la Citadelle : le Grand Pont.",
  e=[("Passe les hautes arches", "Un repère sur la deuxième pile, un autre sur le chemin de ronde. Ne t'arrête pas sur les planches."), ("Prends l'astrolabe", "Au dernier étage du donjon."), ("Retourne voir l'Érudit", "Il attend sur l'esplanade.")],
  n={"repere_pile": "Premier repère trouvé.", "repere_ronde": "Second repère trouvé.", "astrolabe": "Tu as l'astrolabe."},
  o=[("Donner la carte à tous", "Les familles pourront fuir par ce chemin."), ("Garder la carte secrète", "Les soldats ne la trouveront pas.")],
  g=[("Compas d'Altitude", "Un pont solide rejoint les arches. La route des laves est ouverte."), ("Carte de l'Érudit", "« Du port au Grand Pont, du Grand Pont à la Citadelle. Il n'y a pas d'autre route. »")]),
 "q07_cooled_heart": dict(t="Une arme contre lui",
  d="Aucune lame ne blesse ce monstre. Mais je peux changer la tienne. Ferme la vanne de lave, puis prends le cœur qui bat encore.",
  f="Voilà. Ta lame brûle, maintenant. Même lui, il la sentira.",
  avant="« Avec cette lame, tu ne lui feras rien. »", actif="« La vanne est dans la Cité des Laves. »", laisse="« Mon feu reste allumé. »",
  lien="Ignis a forgé une lame de feu. Elle peut blesser le monstre.",
  e=[("Ferme la vanne de la Cité des Laves", "Dans la Cité des Laves, sur la porte du pont. Aiguille en bas."), ("Prends le cœur qui bat", "Trois noyaux au fond de la halle. Un seul bat."), ("Décide du soldat de métal", "Il est au centre du foyer.")],
  n={"noyau_tiede": "Celui-ci bat encore."}, w={"vanne_ouest": "Ce n'est pas la bonne vanne.", "vanne_est": "Ce n'est pas la bonne vanne.", "noyau_froid": "Celui-ci est mort.", "noyau_brulant": "Celui-ci est trop chaud."},
  o=[("Détruire le soldat du monstre", "Il ne servira jamais le monstre."), ("Le finir, pour nous", "Un soldat de métal se lève. Il est de ton côté.")],
  g=[("Gantelet de Cendre", "Ta lame brûle les spectres. La route du port est ouverte."), ("Commande du monstre", "« Forge-moi des soldats qui n'ont pas peur. » Ignis a répondu non, et a perdu un œil.")]),
 "q08_sky_anchors": dict(t="Le bateau des enfants",
  d="Je connais la route du Grand Pont. Mais les chaînes de l'île vont lâcher. Vérifie mes trois runes, et tends l'ancre vers le sud.",
  f="La route du pont est libre. C'est mon bateau qui a emmené les enfants. J'avais peur. Ramène-les, je t'en prie.",
  avant="« Je sais où mène ce pont. »", actif="« Trois runes bleues. Puis l'ancre, vers le sud. »", laisse="« Je comprends que tu m'en veuilles. »",
  lien="Aria a transporté les enfants, de force. Elle ouvre la route du pont.",
  e=[("Vérifie les trois runes", "Au bord nord, près de l'église et au-dessus des quais."), ("Tends l'ancre vers le sud", "Aiguille en bas."), ("Remplis le journal d'Aria", "Il est ouvert sur le quai.")],
  n={"rune_nord": "La rune tient.", "rune_eglise": "La rune tient encore.", "rune_quai": "La rune est réparée."},
  o=[("Écrire toute la vérité", "Aria signe sous tes mots."), ("Cacher sa faute", "Aria te remercie à voix basse.")],
  g=[("Boussole d'Éther", "Le Grand Pont est ouvert."), ("Liste des passagers", "« Trente enfants. Lise, Tom, Anna, Élia. Que quelqu'un vienne les chercher. »")]),
 "q09_bridge_toll": dict(t="Le Grand Pont",
  d="La Citadelle est au bout de ce pont. Les spectres le gardent. Traverse, trouve la cloche fêlée, et la porte s'ouvrira.",
  f="C'était le dernier sceau. Le soir, j'entends chanter ta fille. Elle est tout en haut. Va.",
  avant="« Tu es le père de la petite qui chante ? »", actif="« Traverse. Trouve la cloche fêlée. »", laisse="« Elle chante encore. Ne tarde pas. »",
  lien="Le dernier sceau est brisé. Élia est en haut de la Citadelle.",
  e=[("Traverse le pont", "Les spectres tiennent le milieu. Cours, ou frappe."), ("Trouve la cloche fêlée", "Sonne les trois cloches. La fêlée sonne faux."), ("Ouvre la porte de la Citadelle", "Le péage est devant la porte sud.")],
  n={"borne_centrale": "Tu as passé le milieu du pont.", "cloche_felee": "Elle sonne faux. C'est elle."}, w={"cloche_juste_a": "Elle sonne juste. Ce n'est pas elle.", "cloche_juste_b": "Elle sonne juste. Ce n'est pas elle."},
  o=[("Payer pour les suivants", "Après toi, tout le monde passera."), ("Passer sans payer", "La porte s'ouvre quand même.")],
  g=[("Jeton de passage", "La Citadelle Céleste est ouverte."), ("Chanson d'Élia", "« Papa a des cornes sur son casque. Papa n'a peur de personne. Papa vient me chercher. »")]),
 "q10_inverted_lantern": dict(t="Sauver Élia",
  d="Tu veux ta fille, chevalier ? Elle est dans ma lanterne. Trouve son ombre, retourne la lanterne, et viens me parler du prix.",
  f="Alors c'est ton choix. Reprends ton enfant.",
  avant="« Je t'attendais, père. »", actif="« Trouve son ombre. »", laisse="« Tu abandonnes déjà ta fille ? »",
  lien="Élia est libre.",
  e=[("Trouve l'ombre d'Élia", "Trois ombres au sol. Celle d'Élia marche vers la lumière."), ("Retourne la lanterne", "La flamme doit brûler vers le bas."), ("Affronte le monstre", "Il attend sous la rosace.")],
  n={"ombre_libre": "C'est elle. C'est Élia."}, w={"ombre_sage_a": "Ce n'est pas elle.", "ombre_sage_b": "Ce n'est pas elle."},
  o=[("Prendre la place d'Élia", "« Papa ? » Élia sort de la lumière. Tu y entres."), ("Briser la lanterne et fuir avec elle", "La lanterne éclate. Tu serres ta fille contre toi."), ("Fermer la faille tous ensemble", "Isaure, Corvin, Odran : ils sont tous venus.")],
  g=[("Œil du monstre", "Il ne regardera plus personne."), ("Mot d'Élia", "« Je savais que tu viendrais. »")]),
 "s01_weeping_automaton": dict(t="Les jouets perdus",
  d="Je gardais les enfants du village. Le monstre les a pris. Rapporte leurs trois jouets, et joue leur berceuse.",
  f="Merci. Ramène-les, chevalier. Je laisse la lumière allumée.",
  avant="Il pleure. Ses mains tiennent une petite chaussure.", actif="« Trois jouets. Et leur berceuse. »", laisse="Il se remet à pleurer.",
  lien="L'automate attend le retour des enfants du village.",
  e=[("Rapporte trois jouets", "Un dans la grande salle, un à la cave, un à l'étage."), ("Joue la berceuse", "Petit gong, moyen, puis grand."), ("Réponds à l'automate", "Il attend près du puits.")],
  rate="Fausse note. Recommence par le plus petit.",
  n={"jouet_salle": "Un cheval de bois.", "jouet_cave": "Une poupée.", "jouet_etage": "Un dessin : une petite fille, et un chevalier à cornes."},
  o=[("« Je vais les ramener. »", "Il cesse de pleurer."), ("« Ils dorment. »", "« Alors je ne ferai pas de bruit. »")],
  g=[("Ressort de l'automate", "Tu guéris plus vite."), ("Dessin d'Élia", "« Mon papa et moi. »")]),
}
P = "tools/make_quests.gd"; src = open(P).read(); cut = src.index("	return [") + 8
Q = json.loads(re.sub(r",(\s*[\]}])", r"\1", src[cut:].strip()))
by = {q["id"]: q for q in Q}
fin = by["q10_inverted_lantern"]["steps"][-1]["options"]
if len(fin) == 2: fin.append({"id": "partager", "label": "", "needs": "partage", "result": ""}) # la fin des alliés
for q in Q:
    t = T[q["id"]]
    q.update(title=t["t"], synopsis="« %s »" % t["d"], link=t["lien"], memory="")
    q["states"] = {"before": t["avant"], "active": t["actif"], "resolved": "« %s »" % t["f"], "abandoned": t["laisse"]}
    for s, (texte, ou) in zip(q["steps"], t["e"]):
        s["text"], s["hint"] = texte, ou
        for k in s.get("notes", {}): s["notes"][k] = t["n"][k]
        for k in s.get("wrong", {}): s["wrong"][k] = t["w"][k]
        if s.get("fail"): s["fail"] = t["rate"]
        if s["type"] == "answer":
            for o in s["options"]: o["result"] = t["rep"][o["id"]]
    assert len(q["steps"][-1]["options"]) == len(t["o"]) and len(q["rewards"]) == 2, q["id"]
    for o, (l, r) in zip(q["steps"][-1]["options"], t["o"]): o["label"], o["result"] = l, r
    for r, (l, x), av in zip(q["rewards"], t["g"], ("Objet clé : ", "")): r["label"], r["text"] = av + l, x
def dump(o, d=2):
    t = "\t" * d
    if isinstance(o, dict) and d < 6 and len(json.dumps(o, ensure_ascii=False)) > 260:
        return "{\n" + ",\n".join(f"{t}\t{json.dumps(k)}: {dump(v, d + 1)}" for k, v in o.items()) + f" }}"
    if isinstance(o, list) and o and isinstance(o[0], dict):
        return "[\n" + ",\n".join(f"{t}\t{dump(v, d + 1)}" for v in o) + " ]"
    return json.dumps(o, ensure_ascii=False)
open(P, "w").write(src[:cut] + dump(Q, 1) + "\n")

# ---- voix
L = {}
def add(i, qui, voix, texte, **k): L[i] = dict(qui=qui, voix=voix, texte=texte, **k)
V = {"q01_cathedral_choir": "beatrice", "q02_beacon_oil": "eldrin", "q03_sentinel_oath": "alaric", "q04_mine_echoes": "grum", "q05_crypt_roots": "voyant", "q06_ruins_surveyor": "erudit", "q07_cooled_heart": "ignis", "q08_sky_anchors": "aria", "q09_bridge_toll": "penitent", "q10_inverted_lantern": "observateur", "s01_weeping_automaton": "automate"}
for q in Q:
    add(q["id"] + "/debut", q["giver"], V[q["id"]], q["synopsis"].strip("« »"))
    add(q["id"] + "/fin", q["giver"], V[q["id"]], q["states"]["resolved"].strip("« »"))
R = "recit"
# après chaque quête, Vaelen dit où il va et pourquoi : on sait toujours quoi faire ensuite
for i, t in {"suite/depart": "Sœur Béatrice a vu ma fille. Je vais à la cathédrale.",
             "suite/q01_cathedral_choir": "Eldrin était de garde, cette nuit-là. Je vais à la tour de guet.",
             "suite/q02_beacon_oil": "Alaric. Mon meilleur ami. Je vais à la grande porte, lui parler.",
             "suite/q03_sentinel_oath": "Les enfants sont passés par les mines. Je vais voir Grum.",
             "suite/q04_mine_echoes": "Pourquoi ce monstre a-t-il besoin d'Élia ? Le Voyant le sait. Je vais à la crypte.",
             "suite/q05_crypt_roots": "Si quelqu'un doit prendre la place d'Élia, ce sera moi. Je vais aux ruines, chercher la route.",
             "suite/q06_ruins_surveyor": "Il me faut une arme contre le monstre. Je vais à la forge, voir Ignis.",
             "suite/q07_cooled_heart": "Ma lame est prête. Je vais au port. Aria connaît la route du pont.",
             "suite/q08_sky_anchors": "Il ne reste qu'un pont entre ma fille et moi. J'y vais.",
             "suite/q09_bridge_toll": "Tous les sceaux sont brisés. Je monte à la Citadelle. J'arrive, Élia.",
             "fin/accepter": "Élia et les enfants sont libres. La faille se ferme, et Vaelen reste de l'autre côté. Chaque soir, sa fille allume une lanterne pour lui.",
             "fin/partager": "Tous ceux que Vaelen a aidés sont venus. Ensemble, ils ferment la faille. Il prend sa fille par la main, et ils rentrent à la maison.",
             "fin/refuser": "Vaelen brise la lanterne et emporte sa fille. Les enfants sont libres, mais la faille reste ouverte. Demain, il faudra encore se battre."}.items(): add(i, "", R, t)
for f, (entree, cap, voix, mot) in {
    "tour_balise": ("La tour de guet. Les soldats l'ont prise la même nuit.", "Maelis", "femme_grave", "J'ai vu le monstre arriver. Je n'ai rien dit."),
    "cathedrale": ("Des soldats dans la cathédrale. Et Sœur Béatrice est à l'intérieur.", "Osric", "homme_use", "Pardon. J'avais trop peur de lui."),
    "porte_statues": ("C'est par cette porte que le monstre est entré.", "Haldor", "homme_dur", "On m'a donné un ordre. Et je l'ai suivi."),
    "cite_neige": ("Les soldats tiennent la ville. Personne ne peut sortir.", "Sigrun", "femme_dure", "La ville est à toi. Protège-la mieux que moi."),
    "mines": ("Ils ont enchaîné les mineurs. Je peux les libérer.", "Vorn", "colosse", "Les clés. Prends les clés."),
    "crypte": ("Les morts se relèvent, ici. Avançons sans bruit.", "Aldric", "homme_use", "Enfin. Je vais pouvoir dormir."),
    "hameau": ("Des familles se cachent ici. Les soldats les cherchent.", "Kaspar", "colosse", "Merci de m'avoir arrêté."),
    "ruines": ("La vieille route passait par ici. Il ne reste que des ruines.", "L'Arpenteur Noir", "creux", "Le chemin est à toi."),
    "forteresse": ("Jour et nuit, ils forgent des armes pour le monstre.", "Brannoc", "colosse", "Éteins ma forge."),
    "cite_lave": ("Ils font travailler les habitants de force, au bord de la lave.", "Ysolde", "femme_dure", "Il m'avait promis le pouvoir."),
    "port": ("C'est d'ici que le bateau des enfants est parti.", "Rourke", "homme_dur", "Le bateau est parti vers la Citadelle."),
    "grand_pont": ("Le dernier pont avant la Citadelle.", "Le Péager", "homme_use", "Passe. Cette fois, c'est gratuit."),
    "citadelle_celeste": ("Voilà la Citadelle. Ma fille est à l'intérieur.", "Le Chambellan", "creux", "Il est tout en haut. Sous la grande rosace.")}.items():
    add(f"fort/{f}/entree", "", R, entree); add(f"fort/{f}/capitaine", cap, voix, mot)
for i, t in {"alarme/brasier": "Le brasier ! Des renforts arrivent.", "alarme/cloche": "La cloche ! Des renforts arrivent.",
             "libre/1": "Ce fort n'obéit plus au monstre.", "libre/2": "Les prisonniers sont libres.", "libre/3": "Un fort de moins entre Élia et moi."}.items(): add(i, "", R, t)
# déclencheurs : quand / cible (* = toutes) -> une ligne au choix ; une_fois par partie ; silence mini depuis la dernière voix ; priorité haute coupe basse
D = [dict(quand="quete_debut", lignes=["{cible}/debut"], priorite=3), dict(quand="quete_fin", lignes=["{cible}/fin"], priorite=3),
     dict(quand="quete_fin", lignes=["suite/{cible}"], priorite=3), dict(quand="depart", lignes=["suite/{cible}"], priorite=3),
     dict(quand="fin", lignes=["fin/{cible}"], priorite=4),
     dict(quand="fort_entree", lignes=["fort/{cible}/entree"], une_fois=True, priorite=1),
     dict(quand="fort_alarme", lignes=["alarme/{alarme}"], silence_s=45, priorite=2),
     dict(quand="capitaine_tombe", lignes=["fort/{cible}/capitaine"], une_fois=True, priorite=2),
     dict(quand="fort_libre", lignes=["libre/1", "libre/2", "libre/3"], silence_s=1, priorite=1)]
# ouverture : a = seconde du début de la phrase, posée par faire_voix.py ; apres = silence qui suit
O = [("Je m'appelle Vaelen. Je suis chevalier de Vorakh. Et j'ai une fille : Élia.", 1.6, "calme"), ("Une nuit, le ciel s'est déchiré au-dessus de la ville.", 1.4, "grave"),
     ("Un monstre en est sorti. On l'appelle l'Observateur.", 1.4, "plus bas"), ("Il a frappé à notre porte. Et quelqu'un lui a ouvert.", 2.6, "retenu"),
     ("Il a pris les enfants. Il a pris Élia.", 2.2, "brisé"), ("Depuis, la faille est toujours ouverte, et les morts marchent dans nos rues.", 1.4, "lent"),
     ("Les soldats ont peur de lui. Ils tiennent les forts à sa place.", 1.4, "froid"), ("Moi, j'ai repris mon épée. Et ma hache.", 1.8, "dur"),
     ("Ma fille est vivante, dans la Citadelle, au bout du monde. Neuf sceaux ferment la route.", 1.4, "ferme"), ("Je les briserai tous.", 1.6, "ferme"), ("Tiens bon, Élia. J'arrive.", 2.0, "murmuré")]
try: old = json.load(open("data/narration.json"))
except Exception: old = {}
json.dump({"version": 1, "ouverture": {"audio": "ouverture", "phrases": [dict(texte=t, apres=a, jeu=j) for t, a, j in O], "plans": old.get("ouverture", {}).get("plans", [])}, "declencheurs": D, "lignes": L},
          open("data/narration.json", "w"), ensure_ascii=False, indent=1)
print(len(Q), "quêtes", len(L), "lignes", sum(len(l["texte"].split()) for l in L.values()), "mots, ouverture", sum(len(o[0].split()) for o in O))
