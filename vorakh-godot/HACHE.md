# Hache de guerre `wpn_axe_war_darkfantasy_01`

Moteur : Godot 4.5. Tout se règle dans `data/hache.json` ; aucun temps n'est écrit dans le code.

## 1. L'arme

- Longueur 72 cm (raccourcie à la demande ; la planche donnait 102 cm), tête 24,2 cm, prise 26,5 cm.
- 3 niveaux de détail : 3414, 752 et 248 triangles. Textures 2K couleur, relief, ORM.
- Blocout et modèle final : `tools/blender_hache.py`. Dans Blender : ouvrir le script, « Run Script ». La constante `LONG` règle la longueur.

## 2. Rangement `socket_axe_back`

| Réglage | Valeur |
|---|---|
| Os parent | dos (équivalent de `spine_03`) |
| Point de prise, dans le repère du dos | (-0,150 ; 0,310 ; -0,312) m |
| Diagonale | 40°, tête derrière l'épaule droite |
| Écart vers l'arrière | 2° |
| Ordre des couches | dos, cape, harnais, hache |

Valeurs dans la constante `AXE` de `scripts/player/components/sword_sheath.gd`. Le harnais (`tools/make_harnais_hache.py`) reprend les mêmes.

## 3. Changement d'arme

Épée à la hanche vers hache au dos : 0,55 s, soit 0,20 s pour rengainer, 0,15 s pour atteindre le manche, 0,20 s pour se mettre en garde. L'arme change de main sur une seule image (`SwapAttach`).

| Action | Clavier | Écran |
|---|---|---|
| Changer d'arme | Tab | Épée |
| Hache ou espadon au dos, hors combat | N | Dos |

Attaquer pendant le changement lance `arrache`. Son début se coupe d'une esquive. Changer d'arme pendant un coup est retenu et part juste après l'impact.

## 4. Coups (en images, 60 par seconde)

| Coup | Nom | Côté | Départ | Actif | Retour | Dégâts | Posture | Souffle | Arrêt | Armure |
|---|---|---|---|---|---|---|---|---|---|---|
| Léger 1, balayage | `balayage` | tranchant | 26 | 5 | 26 | 1.15 | 22 | 11 | 4 | – |
| Léger 2, revers | `revers` | tranchant | 24 | 5 | 26 | 1.15 | 22 | 11 | 4 | – |
| Léger 3, remontée | `remontee` | tranchant | 19 | 4 | 27 | 1.3 | 26 | 12 | 5 | – |
| Léger 4, couperet | `couperet` | tranchant | 34 | 5 | 36 | 1.9 | 40 | 17 | 7 | – |
| Couloir étroit (automatique) | `couperet_court` | tranchant | 29 | 4 | 28 | 1.35 | 28 | 13 | 5 | – |
| Lourd, bec-de-corbin | `perce` | bec | 40 | 4 | 38 | 1.6 | 72 | 24 | 8 | 16–46 |
| Lourd chargé, bec | `ecrase` | bec | 14 | 4 | 44 | 1.6 | 60 | 30 | 10 | 0–20 |
| Lourd en foule | `moulin` | tranchant | 27 | 10 | 40 | 1.35 | 32 | 28 | 5 | 10–38 |
| Dégainage offensif | `arrache` | tranchant | 36 | 5 | 32 | 1.5 | 38 | 14 | 6 | – |
| En sprint | `elan` | tranchant | 21 | 5 | 32 | 1.5 | 34 | 15 | 6 | – |
| Après une esquive | `suite` | tranchant | 16 | 4 | 25 | 1.2 | 24 | 9 | 4 | – |
| Après un franchissement | `volte` | bec | 15 | 4 | 32 | 1.6 | 44 | 14 | 6 | – |
| En l'air | `aplomb` | tranchant | 6 | 5 | 40 | 1.8 | 50 | 16 | 8 | – |
| Riposte après parade | `crochet` | tranchant | 14 | 4 | 32 | 1.4 | 52 | 6 | 7 | – |

Dégâts en multiple de la force de Vaelen. Armure : images pendant lesquelles un coup léger ne l'arrête pas.

**Exécutions** : de face `fendoir`, dans le dos `contre2` avec le bec, d'en haut `aplomb2`, sur un colosse `brise2` avec le bec.

## 5. Sensations

- Annulation : esquive possible dans les 45 premiers % du départ, puis 3 images après l'impact ; coup suivant après 7 ; garde après 8.
- Souffle : 100, revient de 30 par seconde. À zéro, les coups partent encore, 25 % plus lents et sans armure.
- Ancrage : Vaelen avance seulement de la distance qui manque, avec un plafond par coup.
- Aide à la visée : ennemi le plus proche dans un cône de 40° de chaque côté, sans cible verrouillée.
- Mur à moins de 1,15 m sur un côté : le balayage devient un couperet vertical.

| Matière | Son | Étincelles | Tranchant | Bec |
|---|---|---|---|---|
| chair | choc_chair | 0 | ×1.15 | ×0.95 |
| cuir | choc_cuir | 0 | ×1.05 | ×1.0 |
| maille | choc_maille | 10 | ×0.95 | ×1.15 |
| plaque | choc_plaque | 22 | ×0.8 | ×1.3 |
| pierre | choc_pierre | 26 | ×0.0 | ×0.0 |
| spectre | choc_spectre | 0 | ×1.0 | ×1.0 |

## 6. Événements

Signal `notified(event, move)` de `scripts/combat/axe_moveset.gd` : `SwapAttach`, `HitboxOn`, `HitboxOff`, `CapeDampenOn`, `CapeDampenOff`, `CameraLockOn`, `CameraLockOff`, `FootLock`, `Rebound`. Tout ce qui s'ouvre se referme, même si le coup est interrompu.

## 7. Intégration

- `ac_combat_controller.gd` garde les états et appelle `axe.begin()` puis `axe.advance()`.
- Murs et sols sur le calque 1 ; ennemis dans le groupe `ghosts`.
- Nouvel ennemi : ajouter son corps à `corps` dans le JSON pour lui donner une matière.

## 8. Contrôle

Essai : `godot --headless --fixed-fps 60 --path . res://tests/zone.tscn -- hache`

| Point | État |
|---|---|
| Changement d'arme en 0,60 s ou moins | vérifié, 0,55 s |
| Impact à l'image prévue, 8 coups mesurés | vérifié, écart d'une image |
| Couloir de 1,6 m | vérifié |
| Coup contre un mur : rebond, étincelles au contact | vérifié |
| Marches : coup porté, pieds au sol | vérifié |
| Deux ennemis en un balayage | vérifié |
| Coup interrompu : cape et caméra relâchées | vérifié |
| Images arrêtées du port, du changement et de 5 coups | regardées |
| Cape en plein sprint avec la hache | non mesuré |

Limite : les gestes sont ceux des armes à deux mains du jeu, avec un manche tourné pour que le bon côté frappe. Il n'y a pas d'animation capturée propre à la hache.
