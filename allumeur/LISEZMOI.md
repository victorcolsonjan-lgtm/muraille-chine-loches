# Dernier Soleil (ex « L'Allumeur »)

Jeu spatial en 3D (Three.js 0.180, licence MIT dans `lib/LICENSE`). Tout est fabriqué par le code : ciels, planètes, vaisseaux, sons. Seules les voix sont des fichiers (`voix/`).

- `js/univers.js` : les quatre systèmes, les planètes, les trois vaisseaux (réglages)
- `js/cuisson.js`, `js/astres.js` : ciels, planètes, soleils, trou noir
- `js/forge.js` : vaisseaux, croiseurs, station, rochers
- `js/feu.js`, `js/tunnel.js` : lasers, explosions, passage à quatre dimensions
- `js/hyper.js` : le saut en hyperespace, automatique quand l'objectif est à plus de 2,5 km
- `js/commandes.js`, `js/bord.js`, `js/son.js` : tactile et clavier, tableau de bord, sons
- `js/histoire.js` : les répliques et les quatre chapitres
- `js/interieur.js`, `js/personnage.js` : l'intérieur des vaisseaux à pied, les personnages
- `outils/voix.py` : fabrique les voix de synthèse (Supertonic 3, relues par Whisper) ; ne sert pas au jeu
- `js/jeu.js` : la partie

Pour l'ouvrir ici : `python3 -m http.server` dans ce dossier. `?sys=0..3` choisit le système, `?intro` rejoue l'ouverture, `?essai` ouvre l'objet `jeu` pour les tests.
- `outils/orgue.py` : compose `musique/orgue.mp3` (morceau original pour orgue) ; `musique/nuit_rouge.mp3` vient de Vorakh et joue pendant les combats

## Campagne et batailles
- `js/campagne/secteurs.js`, `decors.js` : les dix secteurs, leurs planètes et leurs lieux
- `js/campagne/guerre.js` : les escadrons (chasseurs, éclaireurs, lourds, soutien, transports, commandants) et leur pilotage
- `js/campagne/directeur.js` : le déroulé des missions, objectifs, événements, scènes d'introduction et de fin
- `js/campagne/front.js`, `plans.js` : les combats à pied, les escouades, les postes à capturer, les cartes
- `js/campagne/qg.js` : le quartier général, les crédits, les améliorations, les classes, le journal
- `js/campagne/quetes.js` : les huit quêtes courtes du premier bouton
- `js/campagne/armes.js` : armes légères et lourdes, défenses, designs, améliorations ; `js/campagne/arbre.js` : l'arbre du vaisseau
- `js/combat.js` : tirs de blaster, éclairs, fumée, arme en première personne, sol mouillé
- `js/kit.js` : le soldat, le fusil et la navette de la fiche OrbitalGroundKit ; la navette n'appartient qu'aux ennemis
- `kit/*.glb` : les trois modèles exportés en glTF 2.0 (le jeu ne les charge pas)
- `outils/bataille.py` : compose `musique/bataille.mp3`
