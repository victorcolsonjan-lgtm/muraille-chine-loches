# L'Allumeur

Jeu spatial en 3D (Three.js 0.180, licence MIT dans `lib/LICENSE`). Tout est fabriqué par le code : ciels, planètes, vaisseaux, sons. Seules les voix sont des fichiers (`voix/`).

- `js/univers.js` : les quatre systèmes, les planètes, les trois vaisseaux (réglages)
- `js/cuisson.js`, `js/astres.js` : ciels, planètes, soleils, trou noir
- `js/forge.js` : vaisseaux, croiseurs, station, rochers
- `js/feu.js`, `js/tunnel.js` : lasers, explosions, passage à quatre dimensions
- `js/commandes.js`, `js/bord.js`, `js/son.js` : tactile et clavier, tableau de bord, sons
- `js/histoire.js` : les répliques et les quatre chapitres
- `js/interieur.js`, `js/personnage.js` : l'intérieur des vaisseaux à pied, les personnages
- `outils/voix.py` : fabrique les voix de synthèse (Supertonic 3, relues par Whisper) ; ne sert pas au jeu
- `js/jeu.js` : la partie

Pour l'ouvrir ici : `python3 -m http.server` dans ce dossier. `?sys=0..3` choisit le système, `?intro` rejoue l'ouverture, `?essai` ouvre l'objet `jeu` pour les tests.
- `outils/orgue.py` : compose `musique/orgue.mp3` (morceau original pour orgue) ; `musique/nuit_rouge.mp3` vient de Vorakh et joue pendant les combats
