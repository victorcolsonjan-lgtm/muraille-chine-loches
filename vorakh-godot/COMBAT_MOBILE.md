# Déplacement, combat et commandes tactiles

Le cahier des charges visait Unreal Engine 5. Vorakh est un projet Godot 4.5 : chaque composant demandé existe ici sous le même nom, branché sur le jeu existant.

| Demandé (UE5) | Ici | Rôle |
|---|---|---|
| MovementComponent | `scripts/player/components/movement_component.gd` | allures, inertie, freinage, demi-tour, pentes, poids de l'armure |
| CombatComponent | `scripts/combat/ac_combat_controller.gd` | machine à états, enchaînements, garde, parade, coups contextuels |
| DodgeComponent | `dodge_component.gd` | un seul bouton, six esquives |
| TargetLockComponent | `target_lock_component.gd` | verrouillage ferme, changement de cible au regard |
| MobileInputComponent | `mobile_input_component.gd`, `scripts/ui/TouchPad.gd`, `touch_settings.gd` | boutons, réglages, vibrations |
| AnimationComponent | `animation_component.gd`, `stride_warp.gd`, `ground_feet.gd` | bassin, buste, pieds sur le relief |
| (ajout) | `sword_sheath.gd` | fourreaux, dégainer, rengainer |

## Esquive : un bouton

L'esquive part à l'image de l'appui. Tenue plus de 0,16 s, elle se prolonge en roulade.

| Esquive | Déclencheur | Durée | Distance | Invulnérable jusqu'à | Enchaînement dès |
|---|---|---|---|---|---|
| Pas court | appui sans direction | 0,36 s | 1,5 m | 0,26 s | 0,20 s |
| Gauche, droite | manche de côté | 0,38 s | 2,4 m | 0,28 s | 0,22 s |
| Recul | manche en arrière | 0,42 s | 2,9 m | 0,28 s | 0,26 s |
| Avancée | manche vers l'ennemi | 0,36 s | 3,0 m | 0,22 s | 0,16 s |
| Roulade | appui tenu | 0,62 s | 4,4 m | 0,36 s | 0,44 s |

Une esquive lancée moins de 0,24 s avant l'impact est parfaite : elle ouvre 1,3 s de contre-attaque. Réesquiver en moins de 0,30 s protège moins.

## Coups

Chaque geste a sa préparation, son impact et sa récupération, dans `STRIKES` (`scripts/player/Knight.gd`) : `hit` est l'instant de l'impact, `length` la durée utile, `speed` la vitesse de lecture.

| Coup | Quand | Dégâts | Posture |
|---|---|---|---|
| Chargé (`brise`) | lourd tenu, plein à 0,9 s | ×1,9 | 46 |
| Élan (`elan`) | attaque en pleine course | ×1,35 | 24 |
| Suite (`suite`) | attaque après une esquive | ×1,15 | 18 |
| Contre (`contre`) | après une esquive parfaite | ×1,9 | 48 |
| Circulaire (`cyclone`) | lourd quand il est encerclé | ×1,45 | 34 |
| Aplomb (`aplomb`) | attaque en l'air | ×1,7 | 44 |

## Rangement des épées

L'espadon se porte au dos, sur un harnais posé **par-dessus** la cape. L'épée longue se porte à la ceinture, hanche gauche. Le fourreau reste toujours sur le corps ; seule la lame change de parent.

| Socket | Os | Lame | Inclinaison depuis la verticale | Écart vers l'extérieur | Bouche (repère de l'os, m) |
|---|---|---|---|---|---|
| `socket_scabbard_back` | `haut` | 127 cm | 30° (52° à cheval, 90° en roulade) | 2,6° | (−0,10 ; 0,30 ; −0,305) |
| `socket_scabbard_hip` | `bassin` | 81 cm | 38° vers l'arrière (62° à cheval) | 13° | (0,262 ; 0,045 ; 0,085) |

| État | Ce qui se passe |
|---|---|
| `HOLSTERED` | lame verrouillée au fourreau |
| `DRAW` | 0,50 s (hanche) ou 0,58 s (dos) : la main rejoint la poignée, la lame change de parent à 44 %, glisse puis bascule |
| `EQUIPPED` | lame en main, fourreau vide |
| `SHEATHE` | 0,95 s ou 1,10 s : la pointe s'aligne, entre, se verrouille à 77 % |

**Quand dégaine-t-il ?** `ACCombatController.menace()` regarde cinq fois par seconde.

| Situation | Distance |
|---|---|
| un ennemi le poursuit | moins de 22 m |
| un ennemi l'a remarqué | moins de 13 m |
| un ennemi vient vers lui sans l'avoir vu | moins de 7,5 m |
| accroupi, caché, ou en filature | seulement s'il est poursuivi |
| à cheval | jamais |

Sans danger pendant environ 2,5 s, il rengaine. Un coup donné arme au fourreau la sort à l'image même.

**Rien ne se traverse.** Le shader de la cape reçoit la place des deux fourreaux (`zone_a`, `zone_b`) : elle passe sous l'espadon et en dedans de l'épée longue, et s'étale sur le sol au lieu de le traverser. Un ressort amorti relève la pointe dès qu'elle toucherait terre.

Cinq animations à regarder en premier : `atterrit`, `roulade`, `sprint`, `selle`, et `repos` accroupi.
`tests/play.tscn -- fourreau` les mesure ; `tools/fourreau_vue.tscn` les photographie.

## Intégrer un composant ailleurs

1. **MovementComponent** : `step(vitesse, allure, normale, au_sol, delta)` rend la nouvelle vitesse. Il ne déplace rien : appeler ensuite `move_and_slide()`.
2. **DodgeComponent** : lui donner `player`, puis relayer l'appui et le relâchement du bouton. Écouter `started` et `perfect`.
3. **TargetLockComponent** : `toggle()` au bouton, `aim(delta)` chaque image. `on()` dit s'il tient une cible.
4. **MobileInputComponent** : `values` contient les réglages, gardés dans `user://commandes.cfg`. Écouter `changed`.
5. **AnimationComponent** : `setup(joueur, chevalier)`, puis `update(écart_du_bassin, delta)`.
6. **SwordSheath** : `setup(chevalier)`, `ask(sortir, occupé)` et `step(delta)` chaque image, `force()` quand un coup part.

## Remplacer une animation

Les gestes sont dans `models/vaelen.glb`. Mettre un clip **du même nom** sur le même squelette, puis ajuster sa ligne dans `STRIKES`. `AnimationComponent.SLOTS` donne la liste attendue ; un clip absent est signalé au lancement.

## Essayer

- `scenes/TestZone.tscn` : pentes, marches, gravats, mannequins, colosse.
- `tests/zone.tscn -- mouvement | relief | esquive | combos | verrou | tactile | rafale`

## Limites

- Les déplacements des gestes sont des courbes dans le code, pas du *root motion*.
- Essayé sans écran et sur un rendu logiciel : la fluidité, le tactile et les vibrations restent à juger sur un vrai téléphone.
- En pleine roulade, la pointe d'un fourreau passe encore brièvement sous le sol (26 cm au pire).
