"""Récrit les textes des quêtes (tools/make_quests.gd) et le fichier des voix (data/narration.json).
python3 tools/voix/histoire.py ; puis tools/make_quests.gd, tools/voix/faire_voix.py, tools/make_bible.py"""
import json, re

# ---- quêtes : ouverture et fin dites à voix haute ; consignes de quelques mots
T = {
 "q01_cathedral_choir": ("J'ai avalé leurs visages pour qu'ils ne gèlent pas. J'ai gardé ta voix, aussi. Sonne les trois cloches, du grave au clair.",
    "Cette voix qui te suit depuis la neige, c'est la tienne. Je te la rends.",
    ["Sonne les cloches, du grave au clair", "Aligne le prisme", "Rends la partition"], ["Chanter avec les morts", "Brûler la partition"],
    "Béatrice a gardé la voix de Vaelen : le récit de l'ouverture, c'était lui. Son Église prie le Onzième, à condition qu'il reste mort."),
 "q02_beacon_oil": ("On a scié l'escalier derrière toi. Regarde le bois. Puis trouve la dernière résine.",
    "Tu es monté rallumer le feu. Moi, j'ai regardé.",
    ["Examine l'échafaudage", "Trouve la résine", "Décide au sommet"], ["Rallumer la balise", "Garder l'huile pour les fuyards"],
    "Vaelen n'a pas été oublié dehors par hasard : quelqu'un a scié l'escalier de la balise."),
 "q03_sentinel_oath": ("L'ordre était signé. J'ai obéi. Regarde mes statues, trouve leur blason, et dis-moi si j'ai eu tort.",
    "L'ordre portait une signature. Je l'ai découpée. Ne me demande pas pourquoi.",
    ["Examine les deux statues", "Trouve le blason", "Décide du serment"], ["Sceller le serment", "Briser le serment"],
    "Alaric a fermé la porte sur Vaelen. Il protège l'auteur de l'ordre, et Vaelen croit que c'est un lâche."),
 "q04_mine_echoes": ("En bas, ils creusent encore vers toi. Suis le rail, rapporte trois éclats. Et garde ta hache près de la main.",
    "Ta page est blanche, Vaelen. J'ai essayé de l'écrire. L'encre refuse.",
    ["Descends au puits", "Prends les trois éclats", "Décide de la galerie"], ["Leur dire que tu es sorti", "Sceller la galerie"],
    "Les mineurs creusaient pour sauver Vaelen. C'est leur galerie qui a ouvert la Brèche : la bonté a fait plus de dégâts que la peur."),
 "q05_crypt_roots": ("Il y a six piliers. Combien portent un nom ? Compte. Puis rends-leur du feu, loin de la glace.",
    "Tu te souviens, maintenant. La hache, la porte, le froid. Pardon.",
    ["Compte les piliers gravés", "Allume deux braseros", "Regarde la fresque"], ["Tout regarder", "Cacher la cinquième silhouette"],
    "Retournement : celui qui frappait à la porte avec une hache, c'était Vaelen. Il est mort là, et le Sceau tient sur lui."),
 "q06_ruins_surveyor": ("Quarante jambes, et pas une n'ose le vide. Rapporte mon astrolabe. Nous saurons ce que tu pèses.",
    "Le pont est solide, maintenant. C'est toi qui l'es moins.",
    ["Passe les hautes arches", "Prends l'astrolabe", "Décide des relevés"], ["Transmettre les relevés", "Effacer les relevés"],
    "La faille grandit à chaque pas de Vaelen, et à chaque fort libéré : les feux de la Garnison la tenaient vraiment."),
 "q07_cooled_heart": ("J'ai forgé ton remplaçant avant de te pleurer. Ferme la vanne, dans ma cité. Puis prends le cœur qui bat.",
    "Je l'avais fait à ta taille. Sans les remords.",
    ["Ferme la vanne", "Prends le cœur qui bat", "Décide du prototype"], ["Détruire le prototype", "Achever le prototype"],
    "La Garnison a voulu un veilleur qui obéisse sans se souvenir."),
 "q08_sky_anchors": ("Trois visages. Un part, un reste, un ment. Vérifie mes runes, tends l'ancre, et tiens mon journal.",
    "J'ai vu la faille s'ouvrir. Je n'ai prévenu personne. On ne prévient jamais, ici.",
    ["Vérifie les trois runes", "Tends l'ancre vers le sud", "Remplis le journal"], ["Écrire la vérité", "Écrire que tout va bien"],
    "Les Passeurs promettent aux familles un retour qu'ils savent impossible. Aria tenait leurs comptes."),
 "q09_bridge_toll": ("Un coup par mort. Il m'en manque un. Trouve la cloche fêlée. Puis paie, ou passe.",
    "Le registre dit : fermez, même si c'est moi. C'est ton écriture.",
    ["Traverse le pont", "Trouve la cloche fêlée", "Paie, ou passe"], ["Donner ton nom", "Passer sans rien dire"],
    "Second retournement : l'ordre de fermer la porte, c'est Vaelen qui l'a signé avant de monter à la balise."),
 "q10_inverted_lantern": ("Tu nous as tenus debout. Trouve l'ombre qui n'est plus à toi. Retourne la lanterne. Et regarde-nous.",
    "Voilà. Nous avons fini de regarder.",
    ["Trouve l'ombre libre", "Retourne la lanterne", "Réponds au regard"], ["Tenir la faille, pour toujours", "Souffler la lanterne", None],
    "L'Observateur est tout ce que la vallée a refusé de voir, la nuit où l'on a frappé."),
 "s01_weeping_automaton": ("Je gardais les enfants de la taverne. Ils sont partis. Rapporte ce qu'ils ont laissé.",
    None, ["Reprends trois souvenirs", "Rejoue la berceuse", "Réponds-lui"], ["« Ils ne reviendront pas. »", "« Ils dorment. »"], None),
}
P = "tools/make_quests.gd"; src = open(P).read(); cut = src.index("	return [") + 8
Q = json.loads(re.sub(r",(\s*[\]}])", r"\1", src[cut:].strip()))
for q in Q:
    a, z, steps, labels, link = T[q["id"]]
    q["synopsis"] = "« %s »" % a
    if z: q["states"]["resolved"] = "« %s »" % z
    if link: q["link"] = link
    for s, t in zip(q["steps"], steps): s["text"] = t
    for o, l in zip(q["steps"][-1]["options"], labels):
        if l: o["label"] = l
by = {q["id"]: q for q in Q}
by["q03_sentinel_oath"]["rewards"][1]["text"] = "« À minuit, on ferme. Quel que soit le nom de celui qui frappe. » Le bas de la page a été découpé."
by["q09_bridge_toll"]["rewards"][1]["text"] = "« Fermez. Même si c'est moi. » Signé : Vaelen, onzième veilleur."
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
for i, t in {"chapitre/2": "On m'a rendu ma voix. Elle ne me dit que des choses que je savais.",
             "chapitre/3": "Ils creusaient pour me rejoindre. C'est par là que le froid est entré.",
             "chapitre/4": "C'est moi qui frappais. Je suis mort à la porte. Et je marche encore.",
             "chapitre/5": "Chaque fort que j'ouvre libère des vivants. Et la faille avance d'un pas.",
             "revelation": "Onze ans que je cherche un nom. C'était le mien.",
             "fin/accepter": "Vaelen soutient le regard. La faille se ferme, et lui avec. La vallée vit. Elle ne saura jamais ce qui la garde.",
             "fin/partager": "Vaelen tend la lanterne. Une main la prend. Puis une autre. Ce n'est plus un serment. C'est un tour de garde.",
             "fin/refuser": "Vaelen souffle la lanterne, et s'assied enfin dans la neige. Au matin, la porte est ouverte. Personne ne sait ce qui entrera."}.items(): add(i, "", R, t)
for f, (entree, cap, voix, mot) in {
    "tour_balise": ("Une lampe éteinte, et quelqu'un qui la garde encore.", "Maelis", "femme_grave", "J'ai gardé l'escalier. Par le mauvais bout."),
    "cathedrale": ("Ici, on prie le Onzième. À condition qu'il soit mort.", "Osric", "homme_use", "Quarante pas. Je n'ai jamais osé le suivant."),
    "porte_statues": ("On a martelé les visages. Pas les serments.", "Haldor", "homme_dur", "J'avais juré. À qui, déjà ?"),
    "cite_neige": ("Chaque soir, on raye un nom. Et la neige recule d'un pas.", "Sigrun", "femme_dure", "Le vent s'est tu. Enfin."),
    "mines": ("Trois coups sur la roche. Quelqu'un répond encore.", "Vorn", "colosse", "Tape trois coups. Qu'ils sachent."),
    "crypte": ("Toutes les tombes ont un nom. Sauf une.", "Aldric", "homme_use", "La tombe sans nom. Je la gardais pour toi."),
    "hameau": ("On cache des vivants, ici. C'est tout ce qu'on leur reproche.", "Kaspar", "colosse", "Je signais. Je n'ai jamais lu."),
    "ruines": ("Le vide est plus large à l'intérieur.", "L'Arpenteur Noir", "creux", "Ici finit la carte."),
    "forteresse": ("On forge toute la nuit. Pour ne pas entendre frapper.", "Brannoc", "colosse", "Je t'ai pris pour une ombre. Je n'avais pas tort."),
    "cite_lave": ("La cendre tombe. On fait payer ceux qui la respirent.", "Ysolde", "femme_dure", "Qui va compter les braises ?"),
    "port": ("Il ne vient plus aucun navire. Ils montent la garde devant la brume.", "Rourke", "homme_dur", "Un navire. Je vois un navire."),
    "grand_pont": ("On paie pour passer. Personne ne dit pour aller où.", "Le Péager", "homme_use", "Le compte est bon. C'est ce qui me fait peur."),
    "citadelle_celeste": ("Un trône vide, et toute une cour à genoux.", "Le Chambellan", "creux", "Majesté. Il n'y a personne.")}.items():
    add(f"fort/{f}/entree", "", R, entree); add(f"fort/{f}/capitaine", cap, voix, mot)
for i, t in {"alarme/brasier": "Les feux montent. Ce soir, ils vont rayer un nom.", "alarme/cloche": "La cloche. Toute la vallée compte les coups.",
             "alerte/1": "Trop tard pour les ombres.", "alerte/2": "Ils ferment les portes. C'est tout ce qu'ils savent faire.",
             "libre/1": "Un feu de moins. Un clou de moins dans la faille.", "libre/2": "Les prisonniers sont dehors. Il fait plus froid.", "libre/3": "Personne ne rayera de nom, ce soir."}.items(): add(i, "", R, t)
# déclencheurs : quand / cible (* = toutes) -> une ligne au choix ; une_fois par partie ; silence mini depuis la dernière voix ; priorité haute coupe basse
D = [dict(quand="quete_debut", lignes=["{cible}/debut"], priorite=3), dict(quand="quete_fin", lignes=["{cible}/fin"], priorite=3),
     dict(quand="quete_fin", cible="q09_bridge_toll", lignes=["revelation"], une_fois=True, priorite=3),
     dict(quand="chapitre", lignes=["chapitre/{cible}"], une_fois=True, priorite=3), dict(quand="fin", lignes=["fin/{cible}"], priorite=4),
     dict(quand="fort_entree", lignes=["fort/{cible}/entree"], une_fois=True, priorite=1),
     dict(quand="fort_alerte", lignes=["alerte/1", "alerte/2"], silence_s=90, priorite=1),
     dict(quand="fort_alarme", lignes=["alarme/{alarme}"], silence_s=45, priorite=2),
     dict(quand="capitaine_tombe", lignes=["fort/{cible}/capitaine"], une_fois=True, priorite=2),
     dict(quand="fort_libre", lignes=["libre/1", "libre/2", "libre/3"], silence_s=1, priorite=1)]
# ouverture : a = seconde du début de la phrase, posée par faire_voix.py ; apres = silence qui suit
O = [("À minuit, on ferme la porte.", 1.6, "grave"), ("C'est la loi de Vorakh. Elle n'a jamais souffert d'exception.", 2.0, "sans émotion"),
     ("La nuit de la Brèche, onze veilleurs sont sortis. Dix sont rentrés.", 1.9, "lent"), ("Dehors, quelqu'un a frappé. Longtemps.", 2.2, "plus bas"),
     ("D'abord avec le poing. Ensuite, avec une hache.", 2.6, "retenu"), ("Au matin, on a compté les vivants. Personne n'a compté les coups.", 2.2, "amer"),
     ("Depuis, la Garnison tient les forts. Chaque soir, elle allume ses feux, et raye un nom.", 1.6, "froid"),
     ("Et lui, il marche. Onze ans qu'il marche. L'épée, c'est son serment. La hache, il ne sait plus.", 2.0, "presque tendre"),
     ("On lui doit une chose. Le nom de celui qui a donné l'ordre.", 2.0, "dur"), ("Cette nuit, il est devant la porte.", 2.4, "murmuré"), ("Frappe.", 2.5, "murmuré")]
try: old = json.load(open("data/narration.json"))
except Exception: old = {}
json.dump({"version": 1, "ouverture": {"audio": "ouverture", "phrases": [dict(texte=t, apres=a, jeu=j) for t, a, j in O], "plans": old.get("ouverture", {}).get("plans", [])}, "declencheurs": D, "lignes": L},
          open("data/narration.json", "w"), ensure_ascii=False, indent=1)
print(len(Q), "quêtes", len(L), "lignes", sum(len(l["texte"].split()) for l in L.values()), "mots, ouverture", sum(len(o[0].split()) for o in O))
