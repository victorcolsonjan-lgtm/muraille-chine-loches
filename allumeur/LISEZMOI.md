# L'Allumeur

Jeu spatial en 3D (Three.js 0.180, licence MIT dans `lib/LICENSE`). Tout est fabriqué par le code : ciels, planètes, vaisseaux, sons.

- `js/univers.js` : les quatre systèmes, les planètes, les trois vaisseaux (réglages)
- `js/cuisson.js`, `js/astres.js` : ciels, planètes, soleils, trou noir
- `js/forge.js` : vaisseaux, croiseurs, station, rochers
- `js/feu.js`, `js/tunnel.js` : lasers, explosions, passage à quatre dimensions
- `js/commandes.js`, `js/bord.js`, `js/son.js` : tactile et clavier, tableau de bord, sons
- `js/jeu.js` : la partie

Pour l'ouvrir ici : `python3 -m http.server` dans ce dossier. `?sys=0..3` choisit le système, `?essai` ouvre l'objet `jeu` pour les tests.
