# Vorakh : bible narrative et progression

*Fichier écrit par `tools/make_bible.py` à partir des textes du jeu.*

Un monstre a pris Élia, la fille de Vaelen. Neuf sceaux ferment la route de la Citadelle. Histoire et voix : `HISTOIRE.md`.

## Les cinq actes

| Acte | Titre | Niveau d'entrée | Ce qu'on y apprend |
|---|---|---|---|
| 1 | Retrouver Élia | 1 | Un monstre a pris les enfants de Vorakh, dont Élia, la fille de Vaelen. |
| 2 | Le traître | 3 | Quelqu'un de la ville a ouvert la porte au monstre. |
| 3 | Le secret du monstre | 5 | Les enfants sont vivants. Le monstre a besoin d'eux. |
| 4 | Une arme contre lui | 7 | Il faut une lame qui blesse le monstre, et une route vers lui. |
| 5 | La Citadelle | 9 | Élia est au bout du pont. |

## Progression bloquante

Un palier s'ouvre si **le niveau est atteint ET les quêtes requises sont résolues**. Sinon l'entité dit ce qui manque, qui voir et où. L'XP des quêtes obligatoires suffit toujours à passer le verrou suivant : combats et contrats ne font qu'aider.

| Acte / Palier | Quête requise | Niveau requis | XP / Gain | Verrou levé |
|---|---|---|---|---|
| 1 | aucune | 1 | **Les trois cloches** : 100 XP, Carillon de Givre | Tu te déplaces plus vite. La sacristie est ouverte. |
| 1 | Les trois cloches | 2 | **La tour de guet** : 150 XP, Lanterne bleue | Ta lumière devient bleue. Le monte-charge de la tour marche. |
| 2 | Les trois cloches, La tour de guet | 3 | **Le traître** : 200 XP, Sceau du Guet | La Cité des Neiges est ouverte. |
| 2 | Le traître | 4 | **La trace des enfants** : 250 XP, Pioche de Grum | Tu frappes plus fort. La Crypte, les Ruines et le Hameau sont ouverts. |
| 3 | La trace des enfants | 5 | **Le secret de la faille** : 300 XP, Éclat Cristallin | Tu résistes mieux aux spectres. |
| 3 | Le secret de la faille | 6 | **La route coupée** : 350 XP, Compas d'Altitude | Un pont solide rejoint les arches. La route des laves est ouverte. |
| 4 | La route coupée | 7 | **Une arme contre lui** : 400 XP, Gantelet de Cendre | Ta lame brûle les spectres. La route du port est ouverte. |
| 4 | Une arme contre lui | 8 | **Le bateau des enfants** : 450 XP, Boussole d'Éther | Le Grand Pont est ouvert. |
| 5 | Le bateau des enfants | 9 | **Le Grand Pont** : 500 XP, Jeton de passage | La Citadelle Céleste est ouverte. |
| 5 | Le Grand Pont | 10 | **Sauver Élia** : 550 XP, Œil du monstre | Il ne regardera plus personne. |

## Les dix fiches

### Q01 · Les trois cloches

**Sœur Béatrice**, au chœur de la Cathédrale de Givre, à l'est de la place. Acte 1, niveau 1, 100 XP.

> « Ta fille est vivante, Vaelen. Je l'ai vue passer. Le monstre l'emmène à la Citadelle. Sonne mes trois cloches : elles briseront un sceau. »

1. Sonne les cloches, du grave au clair.
2. Tourne le prisme vers la rosace.
3. Rapporte la partition à Béatrice.

- **Choix A**, Chanter pour les disparus : Toute la cathédrale chante avec toi.
- **Choix B**, Brûler la partition : Le silence revient.
- **Gains** : Carillon de Givre ; Lettre de Béatrice
- **Lien** : Sœur Béatrice a vu Élia vivante. Le monstre l'emmène à la Citadelle.

### Q02 · La tour de guet

**Eldrin l'Éclaireur**, au pied de la Tour-balise, au sud-ouest. Acte 1, niveau 2, 150 XP.

> « J'étais de garde, cette nuit-là. Quelqu'un a scié mon échafaudage pour m'empêcher de donner l'alerte. Regarde le bois, puis monte à la balise. »

1. Examine l'échafaudage.
2. Trouve la résine.
3. Monte à la balise.

- **Choix A**, Rallumer la balise : Toute la vallée voit la lumière. Les gens reprennent espoir.
- **Choix B**, Donner l'huile aux familles : La tour reste noire, mais vingt familles auront chaud.
- **Gains** : Lanterne bleue ; Journal d'Eldrin
- **Lien** : Quelqu'un a ouvert la porte au monstre. Eldrin l'a vu : c'est le capitaine Alaric.

### Q03 · Le traître

**Capitaine Alaric**, devant la Porte des Sentinelles, au nord. Acte 2, niveau 3, 200 XP.

> « Oui, c'est moi. Le monstre allait tuer toute la ville. Il voulait les enfants, alors j'ai ouvert la porte. Trouve mon blason, et juge-moi. »

1. Examine les deux statues.
2. Trouve le blason du loup.
3. Juge Alaric.

- **Choix A**, Ne pas lui pardonner : Alaric baisse la tête et t'ouvre la porte.
- **Choix B**, Lui pardonner : Alaric pleure, et t'ouvre la porte.
- **Gains** : Sceau du Guet ; Marché d'Alaric
- **Lien** : Alaric, l'ami de Vaelen, a livré les enfants pour sauver la ville.

### Q04 · La trace des enfants

**Grum des Profondeurs**, à l'entrée des mines, au fond de la Cité des Neiges. Acte 2, niveau 4, 250 XP.

> « Les soldats ont fait passer les enfants par mes galeries. Mes mineurs les ont suivis, et la roche est tombée. Rapporte trois cristaux : ils gardent leurs voix. »

1. Descends au puits.
2. Prends les trois cristaux.
3. Va à la galerie effondrée.

- **Choix A**, Libérer l'âme des mineurs : Les pioches se taisent. Ils sont en paix.
- **Choix B**, Fermer la galerie : Plus personne ne se perdra ici.
- **Gains** : Pioche de Grum ; Carnet d'un mineur
- **Lien** : Les enfants sont vivants. Le monstre a besoin d'eux.

### Q05 · Le secret de la faille

**Le Voyant aux Racines**, dans la Crypte aux Cristaux, à l'est de la place. Acte 3, niveau 5, 300 XP.

> « La faille s'est déjà ouverte, autrefois. Des gardiens l'ont fermée. Compte les piliers qui portent un nom, et je te dirai comment. »

1. Compte les piliers gravés.
2. Allume deux braseros.
3. Regarde la fresque.

- **Choix A**, Regarder jusqu'au bout : Le dernier gardien était un père, lui aussi.
- **Choix B**, Détourner les yeux : Tu as déjà compris.
- **Gains** : Éclat Cristallin ; Prière des gardiens
- **Lien** : La lumière des enfants garde la faille ouverte. Pour les libérer, quelqu'un doit prendre leur place.

### Q06 · La route coupée

**L'Érudit Mille-Pattes**, aux Ruines du Précipice, au sud de la place. Acte 3, niveau 6, 350 XP.

> « La route de la Citadelle s'est effondrée. Passe par les hautes arches et rapporte mon astrolabe. Je te trouverai un autre chemin. »

1. Passe les hautes arches.
2. Prends l'astrolabe.
3. Retourne voir l'Érudit.

- **Choix A**, Donner la carte à tous : Les familles pourront fuir par ce chemin.
- **Choix B**, Garder la carte secrète : Les soldats ne la trouveront pas.
- **Gains** : Compas d'Altitude ; Carte de l'Érudit
- **Lien** : Il reste un seul chemin vers la Citadelle : le Grand Pont.

### Q07 · Une arme contre lui

**Ignis, Maître de la Forge**, dans la Forge du Volcan, à l'ouest de la place. Acte 4, niveau 7, 400 XP.

> « Aucune lame ne blesse ce monstre. Mais je peux changer la tienne. Ferme la vanne de lave, puis prends le cœur qui bat encore. »

1. Ferme la vanne de la Cité des Laves.
2. Prends le cœur qui bat.
3. Décide du soldat de métal.

- **Choix A**, Détruire le soldat du monstre : Il ne servira jamais le monstre.
- **Choix B**, Le finir, pour nous : Un soldat de métal se lève. Il est de ton côté.
- **Gains** : Gantelet de Cendre ; Commande du monstre
- **Lien** : Ignis a forgé une lame de feu. Elle peut blesser le monstre.

### Q08 · Le bateau des enfants

**Aria la Navigatrice**, sur l'Île du Port, au-delà de la Cathédrale. Acte 4, niveau 8, 450 XP.

> « Je connais la route du Grand Pont. Mais les chaînes de l'île vont lâcher. Vérifie mes trois runes, et tends l'ancre vers le sud. »

1. Vérifie les trois runes.
2. Tends l'ancre vers le sud.
3. Remplis le journal d'Aria.

- **Choix A**, Écrire toute la vérité : Aria signe sous tes mots.
- **Choix B**, Cacher sa faute : Aria te remercie à voix basse.
- **Gains** : Boussole d'Éther ; Liste des passagers
- **Lien** : Aria a transporté les enfants, de force. Elle ouvre la route du pont.

### Q09 · Le Grand Pont

**Le Pénitent au Clocher**, à l'entrée du Grand Pont, au sud de l'Île du Port. Acte 5, niveau 9, 500 XP.

> « La Citadelle est au bout de ce pont. Les spectres le gardent. Traverse, trouve la cloche fêlée, et la porte s'ouvrira. »

1. Traverse le pont.
2. Trouve la cloche fêlée.
3. Ouvre la porte de la Citadelle.

- **Choix A**, Payer pour les suivants : Après toi, tout le monde passera.
- **Choix B**, Passer sans payer : La porte s'ouvre quand même.
- **Gains** : Jeton de passage ; Chanson d'Élia
- **Lien** : Le dernier sceau est brisé. Élia est en haut de la Citadelle.

### Q10 · Sauver Élia

**L'Observateur aux Yeux Multiples**, sous la rosace de la Citadelle Céleste, au bout du Grand Pont. Acte 5, niveau 10, 550 XP.

> « Tu veux ta fille, chevalier ? Elle est dans ma lanterne. Trouve son ombre, retourne la lanterne, et viens me parler du prix. »

1. Trouve l'ombre d'Élia.
2. Retourne la lanterne.
3. Affronte le monstre.

- **Choix A**, Prendre la place d'Élia : « Papa ? » Élia sort de la lumière. Tu y entres.
- **Choix B**, Briser la lanterne et fuir avec elle : La lanterne éclate. Tu serres ta fille contre toi.
- **Gains** : Œil du monstre ; Mot d'Élia
- **Lien** : Élia est libre.

## Quête facultative

### S01 · Les jouets perdus

**L'Automate Pleureur**, au Hameau des Exécuteurs, à l'est de la Porte des Sentinelles. Acte 3, niveau 5, 120 XP.

> « Je gardais les enfants du village. Le monstre les a pris. Rapporte leurs trois jouets, et joue leur berceuse. »

1. Rapporte trois jouets.
2. Joue la berceuse.
3. Réponds à l'automate.

- **Choix A**, « Je vais les ramener. » : Il cesse de pleurer.
- **Choix B**, « Ils dorment. » : « Alors je ne ferai pas de bruit. »
- **Gains** : Ressort de l'automate ; Dessin d'Élia
- **Lien** : L'automate attend le retour des enfants du village.

## Fins

- **Le Gardien** (accepter) : Élia et les enfants sont libres. La faille se ferme, et Vaelen reste de l'autre côté. Chaque soir, sa fille allume une lanterne pour lui.
- **Tous ensemble** (partager) : Tous ceux que Vaelen a aidés sont venus. Ensemble, ils ferment la faille. Il prend sa fille par la main, et ils rentrent à la maison.
- **Père et fille** (refuser) : Vaelen brise la lanterne et emporte sa fille. Les enfants sont libres, mais la faille reste ouverte. Demain, il faudra encore se battre.

Les choix nuancent l'épilogue, jamais la progression. Choix de clémence : chanter, allumer, briser, liberer, transmettre, dire, detruire, noter, payer, refuser, partager.

| Choix | Ce que l'épilogue en dit |
|---|---|
| chanter | Béatrice rouvre la cathédrale. On y chante de nouveau. |
| bruler_partition | La cathédrale est calme. Béatrice y accueille les familles. |
| allumer | La balise d'Eldrin brûle chaque nuit. |
| garder | Vingt familles ont passé l'hiver au chaud. |
| sceller | Alaric vit seul, avec ce qu'il a fait. |
| briser | Alaric répare la ville, pierre par pierre. |
| liberer | Les mineurs reposent en paix. |
| sceller_galerie | La galerie est fermée. Grum y pose des fleurs. |
| dire | Le Voyant raconte l'histoire des gardiens aux enfants. |
| taire | Le Voyant garde le secret des gardiens. |
| transmettre | Tout le monde connaît le chemin des arches. |
| effacer | Seul l'Érudit connaît encore le chemin. |
| detruire | Ignis ne forge plus que des outils. |
| achever | Le soldat de métal garde la porte de la ville. |
| noter | Aria a tout avoué. Les familles lui ont pardonné. |
| omettre | Aria n'a rien dit. Chaque jour, elle ramène quelqu'un chez lui. |
| payer | Le Grand Pont est libre pour tous. |
| passer | Le Pénitent attend toujours son dû. |

## Données (JSON)

```json
{
  "actes": [
    {"id": 1, "niveau": 1, "quetes": ["q01_cathedral_choir", "q02_beacon_oil"]},
    {"id": 2, "niveau": 3, "quetes": ["q03_sentinel_oath", "q04_mine_echoes"]},
    {"id": 3, "niveau": 5, "quetes": ["q05_crypt_roots", "q06_ruins_surveyor"]},
    {"id": 4, "niveau": 7, "quetes": ["q07_cooled_heart", "q08_sky_anchors"]},
    {"id": 5, "niveau": 9, "quetes": ["q09_bridge_toll", "q10_inverted_lantern"]}
  ],
  "quetes": [
    {"id": "q01_cathedral_choir", "acte": 1, "niveau": 1, "requiert": [], "xp": 100, "obligatoire": true, "cle": "carillon_givre"},
    {"id": "q02_beacon_oil", "acte": 1, "niveau": 2, "requiert": ["q01_cathedral_choir"], "xp": 150, "obligatoire": true, "cle": "lanternes_economes"},
    {"id": "q03_sentinel_oath", "acte": 2, "niveau": 3, "requiert": ["q01_cathedral_choir", "q02_beacon_oil"], "xp": 200, "obligatoire": true, "cle": "sceau_guet"},
    {"id": "q04_mine_echoes", "acte": 2, "niveau": 4, "requiert": ["q03_sentinel_oath"], "xp": 250, "obligatoire": true, "cle": "pioche_resonnante"},
    {"id": "q05_crypt_roots", "acte": 3, "niveau": 5, "requiert": ["q04_mine_echoes"], "xp": 300, "obligatoire": true, "cle": "eclat_cristallin"},
    {"id": "q06_ruins_surveyor", "acte": 3, "niveau": 6, "requiert": ["q05_crypt_roots"], "xp": 350, "obligatoire": true, "cle": "compas_altitude"},
    {"id": "q07_cooled_heart", "acte": 4, "niveau": 7, "requiert": ["q06_ruins_surveyor"], "xp": 400, "obligatoire": true, "cle": "gantelet_cendre"},
    {"id": "q08_sky_anchors", "acte": 4, "niveau": 8, "requiert": ["q07_cooled_heart"], "xp": 450, "obligatoire": true, "cle": "boussole_ether"},
    {"id": "q09_bridge_toll", "acte": 5, "niveau": 9, "requiert": ["q08_sky_anchors"], "xp": 500, "obligatoire": true, "cle": "jeton_traversee"},
    {"id": "q10_inverted_lantern", "acte": 5, "niveau": 10, "requiert": ["q09_bridge_toll"], "xp": 550, "obligatoire": true, "cle": "oeil_laiton"},
    {"id": "s01_weeping_automaton", "acte": 3, "niveau": 5, "requiert": ["q04_mine_echoes"], "xp": 120, "obligatoire": false, "cle": "ressort_automate"}
  ]
}
```

## Le verrou, en GDScript

Le code complet est dans `scripts/campaign/Campaign.gd`.

```gdscript
func can_advance_act(target := 0) -> bool:
	var n := target if target > 0 else _act + 1
	if n > ACTS.size():
		return false
	var a := ACTS[n - 1]
	return _level >= int(a["level"]) and (a["requires"] as Array).all(is_done)

func complete_quest(quest_id: StringName, option := 0) -> bool:
	return QuestManager.force_resolve(quest_id, option)

# signaux : level_up(level), act_unlocked(act), convergence_changed(percent), game_finished(ending)
```
