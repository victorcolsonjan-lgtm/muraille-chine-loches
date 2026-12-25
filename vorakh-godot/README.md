# Vorakh (Godot 4.5 ou plus récent)

Une carte compacte de treize lieux, tous visitables, sans écran de chargement. Dix quêtes obligatoires, une facultative, deux fins.
Histoire et verrous : `BIBLE.md`. Matières, combat, mercenaires : `TECHNIQUE.md`.
Vaelen se joue à la troisième personne et monte un cheval à taille réelle (1,65 m au garrot).

## Lancer
1. Installer Godot 4.5+ (version standard) : https://godotengine.org/download
2. Dans Godot : **Importer**, choisir `project.godot`, laisser l'import se terminer.
3. **F5** lance la carte (`scenes/World.tscn`).

| Action | Clavier | Manette |
|---|---|---|
| Marcher, courir | ZQSD ou WASD, Maj | stick gauche, clic du stick |
| Sauter | Espace | A |
| Agir, monter, descendre | E | X |
| Coup léger, coup lourd | F, R | |
| Garde et parade, esquive | Q, C | |
| Regard de l'aigle | T | |
| Changer de qualité graphique | F9 | |
| Voir par ses yeux | V | clic du stick droit |
| Abandonner la quête | J | Select |

## Assembler dans l'éditeur
1. **Un seul monument** : ouvrir `scenes/interiors/Crypte.tscn`, puis **F6**. Les six scènes héritent de `InteriorBase.tscn` ; seule la propriété `monument_id` change.
2. **Poser un monument dans ton monde** : instancier sa scène, placer son origine au seuil, axe +Z vers l'extérieur. Dans l'inspecteur : vider `Exit Scene`, décocher `Own Environment` et `Spawn Player`. `scripts/world/World.gd` fait exactement cela.
3. **Autoload** : dans un autre projet, ajouter `scripts/quests/QuestManager.gd` sous le nom `QuestManager` (Projet > Paramètres > Chargement automatique).
4. **Changer un volume** : modifier le plan dans `scripts/interiors/plans/`. Tout passe par `b.wall`, `b.pillar`, `b.stairs`, `b.rib`… Les collisions et la navigation suivent.
5. **Changer une quête** : cliquer sur un fichier de `data/quests/` et l'éditer dans l'inspecteur.
   `tools/make_quests.gd` **réécrit** ces fichiers à partir de ses propres textes : ne le relancer que si c'est lui qu'on a modifié.
6. **Ajouter une ancre** : une ligne dans `anchors()` du plan, puis son identifiant dans `targets` d'une étape.

## Comment c'est rangé
- `scripts/quests/` : données et logique des quêtes. Ne connaît aucune scène. Sauvegarde : `user://quetes_secondaires.json`.
- `scripts/interiors/InteriorBuilder.gd` : générateur 3D. Visuel en `MultiMesh`, collisions en formes simples.
- `scripts/interiors/InteriorBase.gd` : assemble plan, navigation, ancres, ambiance.
- `scripts/interactables/InteractableAnchor.gd` : objets que l'on utilise.
- `scripts/player/` : joueur, Vaelen, cheval.
- `tools/make_horse.py`, `tools/make_vaelen.py` : fabriquent `models/*.glb` (inutile pour jouer).

## Les fiches

- `BIBLE.md` : histoire, actes, quêtes, fins.
- `COMBAT_MOBILE.md` : déplacement, esquive, coups, rangement des épées, commandes tactiles.
- `FORTERESSES.md` : garnisons, discrétion, alarmes, ajout d'un fort.
- `TECHNIQUE.md` : matières, difficulté, mercenaires, atelier Blender.

## Vérifier
```
godot --headless --fixed-fps 60 --path . res://tests/play.tscn -- logique
godot --headless --fixed-fps 60 --path . res://tests/play.tscn -- q05_crypt_roots 0
godot --headless --fixed-fps 60 --path . res://tests/play.tscn -- cheval
godot --headless --fixed-fps 60 --path . res://tests/play.tscn -- matieres
```
Autres essais : `combat`, `mercenaires`, `zones`, et chaque quête par son nom (`data/quests/`). Le chiffre est le choix final (0 ou 1) ; ajouter `prime` pour la jouer avec des mercenaires aux trousses.
