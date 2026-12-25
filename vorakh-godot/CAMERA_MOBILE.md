# Caméra, escalade et tactile

Tous les seuils sont dans `data/camera_mobile.json` (`CameraMobileProfile`). 1 px = un point d'écran, le petit côté du téléphone en compte 390.

## Réglages du joueur (Réglages > Caméra)

| Réglage | Départ | Min | Max |
|---|---|---|---|
| Vitesse gauche-droite (°/px) | 0.22 | 0.05 | 0.6 |
| Vitesse haut-bas (°/px) | 0.16 | 0.05 | 0.6 |
| Vivacité (amortissement, par s) | 12.0 | 6.0 | 30.0 |
| Inverser ↔ | 0.0 | 0.0 | 1.0 |
| Inverser ↕ | 0.0 | 0.0 | 1.0 |
| Distance (facteur) | 1.0 | 0.7 | 1.3 |
| La caméra suit la marche | 0.5 | 0.0 | 1.0 |
| Aide à la visée | 0.5 | 0.0 | 1.0 |
| Zone morte du manche | 0.12 | 0.0 | 0.4 |

Trois allures toutes prêtes : Doux, Normal, Vif. Zone morte de la caméra : 4 px. Au-dessus de 1200 px/s, la vitesse compte à la puissance 1,4 (gain plafonné à 2,4). Amortissement verrouillé : 18.

## Cadrages

| État | Distance | Champ | Épaule | Hauteur | Fondu |
|---|---|---|---|---|---|
| exploration | 4.2 m | 60° | 0.45 m | 0.0 m | 0.35 s |
| sprint | 4.5 m | 65° | 0.35 m | 0.0 m | 0.45 s |
| saut | 4.4 m | 62° | 0.35 m | 0.1 m | 0.3 s |
| combat | 5.0 m | 65° | 0.45 m | 0.15 m | 0.4 s |
| verrou | 5.0 m | 65° | 0.55 m | 0.2 m | 0.35 s |
| infiltration | 3.6 m | 58° | 0.6 m | 0.1 m | 0.35 s |
| sens | 4.8 m | 64° | 0.3 m | 0.35 m | 0.45 s |
| couloir | 2.6 m | 58° | 0.5 m | 0.12 m | 0.4 s |
| escalade | 4.8 m | 60° | 0.0 m | 0.3 m | 0.35 s |
| cheval | 5.8 m | 64° | 0.0 m | 0.0 m | 0.4 s |

En combat : +0,35 m par ennemi au-delà du premier, 1,4 m au plus. Inclinaison : -60° à +60°, et -65° à +70° en escalade.

## Calques

| Calque | Nœud | Rôle |
|---|---|---|
| 0 | Monde 3D | rendu |
| 1 | `TouchPad_Camera` | regard, derrière tout le reste |
| 2 | `TouchPad_Move` | manche (42 % gauche), ne laisse rien passer vers la caméra |
| 3 | `TouchPad_Boutons` | touches, marge de 12 px |
| 4 | `HUD` | affichage, ne reçoit aucun doigt |
| 5 | `Menus` | choix, réglages, écrans ; lâche tous les doigts |

## Où est quoi

| Fichier | Rôle |
|---|---|
| `scripts/player/components/camera_rig.gd` | états, cadrage, obstacles, aides |
| `scripts/player/components/camera_profile.gd` | lecture du profil, ressort indépendant des images par seconde |
| `scripts/ui/touch_look.gd` | zone morte, tremblement, accélération, amortissement |
| `scripts/ui/TouchPad.gd` | un doigt = une zone |
| `scripts/player/components/climb_component.gd` | accroche, montée, bond, lâcher, rétablissement |
| `scripts/world/climb_route.gd` | paroi à grimper ; places dans `data/forts.json`, clé `voies` |
| `tools/make_grimpe.py` | gestes « grimpe » et « hisse » (à relancer après `make_epees.py`) |
| `tools/voies_forts.gd` | cherche les parois possibles (`place_forts.py` relancé demande de le refaire) |

## Vérifications

Automatiques : `tests/zone.tscn -- camera|escalade|tactile|verrou` et `tests/voies.tscn` (chaque paroi gravie).

| À vérifier | Automatique | Sur ton téléphone |
|---|---|---|
| Même sensibilité à 30, 60, 120 images/s | oui | à ressentir |
| Pouce qui sort de sa zone, trois doigts | oui | oui |
| Pouce posé qui tremble | oui | oui |
| Dos à un mur, combat à trois contre un mur | oui | oui |
| Escalade, bond, sommet, lâcher | oui | oui |
| Doigt repris par le système, menu ouvert | oui (menu, changement d'application) | oui |

## Limites

- Le corps avance à 60 pas par seconde ; à 120 Hz la caméra est lissée entre deux pas.
- On ne grimpe qu'aux parois marquées de pierres en saillie et de tissu clair, pour ne pas contourner les verrous des quêtes.
- Sans paroi convenable : cathédrale, cité de lave, port, grand pont, citadelle céleste.
