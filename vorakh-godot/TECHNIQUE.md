# Vorakh : notes techniques

## Matières
| Fichier | Rôle |
|---|---|
| `shaders/triplanar_biome_weathering.gdshader` (+ `_lite`) | Décors : projection dans le monde, relief, patine du biome, fissures |
| `shaders/surreal_entity_fresnel.gdshader` | Spectres : liseré, brume, dissolution, tressaillement (`twitch`) |
| `shaders/stylized_lava_flow.gdshader` | Lave : double défilement, croûte, bords incandescents |
| `shaders/ground_mist.gdshader` | Nappes de brume |
| `scripts/graphics/material_library.gd` | Tous les réglages : `FAMILIES`, `BIOMES`, `BODY` |
| `scripts/graphics/mobile_graphics_manager.gd` | Quatre profils, touche **F9** |
| `scripts/graphics/material_upgrade_tool.gd` | Habille une scène existante |
| `tools/make_textures.py` | Refabrique `textures/` |

**Utiliser l'outil** : poser un nœud `MaterialUpgradeTool` sous la racine de la scène, choisir `biome`, cocher `run`. Il renvoie le nombre de matières remplacées et `collisions_et_points_intacts`. Il ignore les personnages, le verre, les lueurs et tout nœud du groupe `materiau_garde`.

**Import des textures** : compression VRAM haute qualité, BPTC sur PC et ASTC sur mobile, mipmaps, relief marqué « normal map ». Une texture par famille plutôt qu'un atlas : la projection dans le monde a besoin de motifs qui se répètent, ce qu'un atlas interdit.

| Profil | Échelle 3D | Relief | Ombres | Effets |
|---|---|---|---|---|
| Très léger | 60 % | non | 1024 | aucun |
| Léger | 75 % | personnages | 2048 | halo |
| Équilibré | 90 % | oui | 2048 | halo |
| Élevé | 100 % | oui | 4096 | halo, occlusion, brume volumétrique |

### À vérifier à l'œil
- [ ] Dégradés du ciel sans bandes (`use_debanding` est actif).
- [ ] Aucun motif qui se répète sur un mur de 20 m vu de loin.
- [ ] Neige, cendre et mousse sur les faces tournées vers le ciel, pas sur les plafonds.
- [ ] Noirs lisibles sur écran OLED : mines, crypte, hameau.
- [ ] Textures sous 200 Mo : `MobileGraphicsManager.report()`.
- [ ] 60 images/s sur PC, 30 sur téléphone, dans la place centrale (le lieu le plus lourd).

## Atelier Blender

Les matières des maisons et des personnages sont de vraies surfaces modélisées dans Blender 5.3.1, puis cuites par Cycles en images de jeu.

```
python3.13 -m venv atelier && atelier/bin/pip install bpy==5.3.1 numpy pillow
atelier/bin/python tools/blender_matieres.py DOSSIER crepi ardoise
atelier/bin/python tools/blender_usure.py models/mercs/*.glb
```

- Maisons : crépi, ardoise, tuile, chaume, planche, poutre, pierre de taille, toile.
- Personnages : laine tissée, cuir, maille, acier, os, peau.
- `blender_usure.py` cuit l'ombre des creux, la crasse et l'usure des arêtes dans la couleur des sommets. Il refuse un modèle déjà traité.
- Ordre pour refaire un modèle : `make_*`, puis `make_fourreaux.py` pour Vaelen, puis `blender_usure.py`.
- `laying` (shader) oriente la matière : 0 libre, 1 rangs vers le faîte, 2 fil du bois dans la longueur.

## Combat et difficulté
`DifficultyScaler` règle santé, dégâts, agressivité et fenêtre de parade selon l'acte et le niveau. `ac_combat_controller.gd` gère cible, garde, parade, brise-garde et enchaînements ; `finisher_director.gd` est le **seul** à toucher au ralenti (`Engine.time_scale`).

## Contrats
Un contrat donne de l'XP, jamais une clé : `unlocks_gate_id` est informatif. Les verrous restent aux quêtes, donc pas de blocage possible.

## Mercenaires
| Mercenaire | Force | Faiblesse | Trophée |
|---|---|---|---|
| L'Écorcheur de l'Ombre | Se voile, frappe dans le dos, esquive les coups légers. | Posture très fragile : une parade suffit presque. | **Cape de l'Ombre** : Tes esquives protègent plus longtemps. |
| L'Avant-Garde de Fer | Son bouclier arrête tous les coups légers de face. | Coup lourd, parade parfaite, ou dos découvert. | **Rivet du Bouclier** : Bloquer use moins ta garde. |
| L'Arbalétrier du Corbeau | Tire de loin, sème des pièges, recule sans cesse. | Perdu au corps à corps ; un carreau paré lui revient. | **Œil du Corbeau** : Le Regard de l'aigle porte plus loin. |
| Le Massacreur aux Chaînes | Enchaîne trois à quatre coups larges, de face comme de côté. | Longuement essoufflé après sa série : frappe à ce moment-là. | **Maillon Sanglant** : Tes coups font plus mal. |
| Le Duelliste Maudit | Feinte, et contre dès le troisième coup léger de suite. | Varie : coup lourd ou attente. Il ne sait pas contrer le poids. | **Masque Fendu** : Ta fenêtre de parade s'allonge. |
| L'Alchimiste des Cendres | Bombes de cendre : dégâts, fumée, pas ralentis. | Faible de près. Sors du cercle avant l'éclat. | **Fiole Tiède** : Tu récupères plus vite. |

Signaux de `MercenaryManager` : `bounty_level_changed(level, bounty)`, `mercenary_spawned(m)`, `mercenary_engaged(m)`, `mercenary_defeated(m, xp, trophy)`.

### Composition d'une scène d'ennemi
- [ ] `CharacterBody3D` avec un `CollisionShape3D` en capsule.
- [ ] `NavigationAgent3D`, et une `NavigationRegion3D` dans le lieu.
- [ ] Corps : `MercenaryBody` (mercenaire) ou `Being` (entité, spectre).
- [ ] `AnimationPlayer` ou `AnimationTree` avec les clips nommés dans `MercenaryData.clips`.
- [ ] Barre au-dessus de la tête accrochée à `OverheadHudAnchor`.
- [ ] Appeler `HumanoidMercenaryBuilder.equip()` : il pose `HeadSocket`, `HandSocket_R`, `HandSocket_L` et `OverheadHudAnchor`.

## Scènes à ouvrir
- `scenes/World.tscn` : le jeu.
- `scenes/Assemblee.tscn` : les 25 personnages réunis sur l'escalier des ruines.
- `scenes/Personnages.tscn` : la revue sur fond neutre.
