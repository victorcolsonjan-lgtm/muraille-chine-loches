# Forteresses

Treize lieux portent une garnison. Une seule logique (`scripts/forts/fort.gd`), une seule feuille : `data/forts.json`. Ajouter un fort, c'est ajouter une entrée.

## États

| État | Entrée | Sortie |
|---|---|---|
| Inconnu | départ | à moins de 4 m de l'enceinte |
| Découvert | lieu vu | entrer dans l'enceinte |
| Infiltration | Vaelen dedans, personne ne le chasse | un garde devient hostile |
| Alerte | un garde le chasse | 8 s de calme, ou l'alarme sonne |
| Confinement | brasier allumé ou cloche sonnée | 44 s, brasier éteint, ou chute |
| Libéré | conditions remplies | définitif |
| Repli | Vaelen tombe | la garnison reprend ses rondes |

## Doute des gardes (0 à 100)

| Niveau | Seuil | Réaction |
|---|---|---|
| Neutre | 0 | ronde |
| Curieux | 20 | s'arrête, regarde |
| Soupçonné | 45 | va fouiller l'endroit |
| Hostile | 100 | attaque, prévient ses voisins |
| Chasse | après l'avoir perdu | cherche 15 s |

Le doute baisse de 14 par seconde, 6 pendant une fouille, après 1,6 s de mémoire.

## Ce qui le fait monter

| Facteur | Effet |
|---|---|
| Vu de face | jusqu'à +210 par seconde, selon la distance |
| Vu de côté | ×0,4 |
| Ombre / pleine lumière | ×0,35 / ×1,15 |
| Accroupi / immobile / en course | ×0,45 / ×0,7 / ×1,5 |
| Plus haut que le garde | ×0,4 dès 2,4 m, invisible à 5 m |
| Bruit : marche, course, chute ou combat, appât | entendu à 3,2 / 9 / 13 / 14 m, moitié à travers un mur |
| Pas accroupi | muet |
| Cachette | invisible après 0,9 s sans être vu ; 35 % de chance d'être fouillée |

## Alarme

| Règle | Valeur |
|---|---|
| Un garde court au brasier ou à la cloche | après 3 s de combat, 1,8 s pour l'allumer |
| Renforts | 2 vagues de 2, toutes les 16 s |
| Herse de l'entrée | 30 s au plus |
| Gardes plus attentifs | vue ×1,25 pendant 60 s |
| Parade | saboter avant, éteindre pendant, abattre le coureur |

## Garnison

| Rôle | Vie | Vitesse | Dégâts | Vue |
|---|---|---|---|---|
| Garde | 62 | 3,0 | 13 | 13 m |
| Renfort | 48 | 3,4 | 12 | 18 m |
| Lieutenant | 105 | 3,1 | 17 | 14 m |
| Capitaine | 190 | 3,0 | 22 | 15 m |

## Récompenses

Libération 25 XP, capitaine 10, prisonnier ou relique 8, document 2. Chaque éclat donne 3 points de vie. Un coffre donne une fiole et deux appâts. Un fort libéré ouvre le voyage rapide.
Les forts ne verrouillent jamais l'histoire : les quêtes gardent seules les sceaux.

## Une entrée complète

```json
{
  "tour_balise": {
    "genre": "Tour de guet",
    "alarme": "cloche",
    "capitaine": {"nom": "Maelis la Veilleuse", "corps": "duelliste", "echelle": 1.06, "faiblesse": "Elle ne se retourne jamais vers l'escalier."},
    "gardes": ["penitent"],
    "lieutenants": ["neige"],
    "renforts": ["neige", "penitent"],
    "documents": [{"titre": "Registre de garde", "texte": "Troisième nuit sans relève. Maelis reste face à la mer de neige et n'écoute plus les marches derrière elle."}],
    "prisonnier": {"genre": "relique", "nom": "Mèche de la première nuit", "texte": "Elle brûle sans rien consumer."},
    "liberation": ["capitaine", "alarme"],
    "eclat": "Éclat de Veille",
    "taille": "petit",
    "lieux": {"capitaine": [[-0.17, 5.2, -3.91, 1.57], [2.95, 5.35, -6.35, -1.57]], "alarme": [0.77, 5.2, -2.34, -3.14], "lieutenants": [[[-0.6, 10.2, -2.54, -3.14], [2.33, 10.2, -6.73, 0.79]]], "gardes": [[[2.44, 0.2, -6.68, 0.0], [-0.64, 0.2, -1.04, 2.36]]], "guet": [2.33, 10.2, -6.73, 0.79], "coffres": [[-3.4, 10.2, -7.07, 1.57], [-2.64, 0.2, -7.4, 0.0]], "prisonnier": [0.52, 0.2, -6.76, -3.14], "documents": [[-0.6, 0.2, -4.8]], "cachettes": [], "renforts": [[-0.64, 0.2, -1.04, 2.36], [2.44, 0.2, -6.68, 0.0]], "grille": [-0.8, 0.2, -0.4]}
  }
}
```

Une place s'écrit `[x, y, z, cap]` dans le repère du lieu ; le cap est en radians.

## Intégration

- [ ] Le lieu a une `NavigationRegion3D` cuite ; chaque place touche le tapis à moins de 1 m.
- [ ] Un chemin relie l'entrée au capitaine, à l'alarme et aux coffres.
- [ ] Groupes : `forts`, `gardes`, `ghosts`, `cachettes`, `feux`, `interactables`.
- [ ] Les lumières qui comptent pour l'ombre sont dans `feux`.
- [ ] Murs sur la couche 1 : ils coupent la vue et assourdissent le bruit.
- [ ] `capitaine`, `alarme`, `gardes` et `liberation` sont remplis.
- [ ] `tests/play.tscn -- forts` puis `-- infiltration` passent.
