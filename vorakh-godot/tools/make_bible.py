"""Écrit BIBLE.md à partir des vrais textes du jeu (tools/make_quests.gd, scripts/campaign/Campaign.gd). python3 tools/make_bible.py"""
import json, re
s = open("tools/make_quests.gd").read(); s = s[s.index("	return [") + 8:]
Q = json.loads(re.sub(r",(\s*[\]}])", r"\1", s.strip()))
c = open("scripts/campaign/Campaign.gd").read()
A = [dict(id=int(m[0]), titre=m[1], q=re.findall(r'"(\w+)"', m[2]), niv=int(m[3]), mal=m[4]) for m in re.findall(r'\{ "id": (\d), "title": "([^"]+)", "quests": \[([^\]]*)\], "level": (\d+).*?"curse": "([^"]+)"', c, re.S)]
fins = re.findall(r'&"(accepter|refuser)": \{ "title": "([^"]+)", "text": "([^"]+)"', c)
clem = re.findall(r'&"(\w+)"', c[c.index("const MERCY"):c.index("const EPILOGUE")])
epi = dict(re.findall(r'&"(\w+)": "([^"]+)"', c[c.index("const EPILOGUE"):c.index("const ENDINGS")]))
q = {x["id"]: x for x in Q}; acte = {i: a for a in A for i in a["q"]}
o = ["# Vorakh : bible narrative et progression", "", "*Fichier écrit par `tools/make_bible.py` à partir des textes du jeu.*", "",
     "Dix veilleurs ont tenu la vallée la nuit de la Brèche. Le onzième, Vaelen, a tenu la porte, et il en est mort. Personne n'ose le lui dire. Chaque entité lui rend un souvenir ; chaque souvenir ouvre un peu plus la faille. La dernière quête finit le jeu.", "",
     "## Les cinq actes", "", "| Acte | Titre | Niveau d'entrée | Ce que la malédiction fait |", "|---|---|---|---|"]
o += [f"| {a['id']} | {a['titre']} | {a['niv']} | {a['mal']} |" for a in A]
o += ["", "## Progression bloquante", "", "Un palier s'ouvre si **le niveau est atteint ET les quêtes requises sont résolues**. Sinon l'entité dit ce qui manque, qui voir et où. L'XP des quêtes obligatoires suffit toujours à passer le verrou suivant : combats et contrats ne font qu'aider.", "",
      "| Acte / Palier | Quête requise | Niveau requis | XP / Gain | Verrou levé |", "|---|---|---|---|---|"]
for x in Q:
    if x.get("mandatory", True):
        g = x["rewards"][0]
        o.append(f"| {x['act']} | {', '.join(q[n]['title'] for n in x['needs']) or 'aucune'} | {x['level']} | **{x['title']}** : {x['xp']} XP, {g['label'].split(' : ')[-1]} | {g['text']} |")
o += ["", "## Les dix fiches", ""]
for x in Q:
    if not x.get("mandatory", True): o += ["## Quête facultative", ""]
    o += [f"### {x['id'][:3].upper()} · {x['title']}", "", f"**{x['giver']}**, {x['place']}. Acte {x['act']}, niveau {x['level']}, {x['xp']} XP." + (f" Souvenir rendu : {x['memory']}." if x["memory"] else ""), "", f"> {x['synopsis']}", ""]
    o += [f"{i}. {e['text']}." for i, e in enumerate(x["steps"], 1)]
    f = x["steps"][-1]["options"]
    o += ["", f"- **Choix A**, {f[0]['label']} : {f[0]['result']}", f"- **Choix B**, {f[1]['label']} : {f[1]['result']}", f"- **Gains** : " + " ; ".join(r["label"].replace("Objet clé : ", "") for r in x["rewards"]), f"- **Lien** : {x['link']}", ""]
o += ["## Fins", ""] + [f"- **{t}** ({i}) : " + d.replace("\\n", " ") for i, t, d in fins]
o += ["", f"Les choix nuancent l'épilogue, jamais la progression. Choix de clémence : {', '.join(clem)}.", "", "| Choix | Ce que l'épilogue en dit |", "|---|---|"] + [f"| {k} | {v} |" for k, v in epi.items()]
J = {"actes": [{"id": a["id"], "niveau": a["niv"], "quetes": a["q"]} for a in A], "quetes": [{"id": x["id"], "acte": x["act"], "niveau": x["level"], "requiert": x["needs"], "xp": x["xp"], "obligatoire": x.get("mandatory", True), "cle": x["rewards"][0]["id"]} for x in Q]}
o += ["", "## Données (JSON)", "", "```json", "{", '  "actes": [', ",\n".join("    " + json.dumps(a) for a in J["actes"]), "  ],", '  "quetes": [', ",\n".join("    " + json.dumps(a) for a in J["quetes"]), "  ]", "}", "```", "",
      "## Le verrou, en GDScript", "", "Le code complet est dans `scripts/campaign/Campaign.gd`.", "", "```gdscript", re.search(r"func can_advance_act.*?\n\n\n", c, re.S)[0].strip(), "", re.search(r"func complete_quest.*?\n\n\n", c, re.S)[0].strip(), "", "# signaux : level_up(level), act_unlocked(act), convergence_changed(percent), game_finished(ending)", "```", ""]
open("BIBLE.md", "w").write("\n".join(o)); print(len(A), "actes", len(Q), "quêtes")
