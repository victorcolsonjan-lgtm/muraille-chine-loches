# Soleil et Nuit (ex « Dernier Soleil », ex « L'Allumeur »)

Jeu spatial en 3D (Three.js 0.180, licence MIT dans `lib/LICENSE`). Tout est fabriqué par le code : ciels, planètes, vaisseaux, sons. Seules les voix sont des fichiers (`voix/`).

- `js/univers.js` : les quatre systèmes, les planètes, les trois vaisseaux (réglages)
- `js/cuisson.js`, `js/astres.js` : ciels, planètes, soleils, trou noir
- `js/forge.js` : vaisseaux, croiseurs, station, rochers
- `js/feu.js`, `js/tunnel.js` : lasers, explosions, passage à quatre dimensions
- `js/hyper.js` : le saut en hyperespace, automatique quand l'objectif est à plus de 2,5 km
- `js/commandes.js`, `js/bord.js`, `js/son.js` : tactile et clavier, tableau de bord, sons
- `js/histoire.js` : les répliques et les quatre chapitres
- `js/interieur.js`, `js/personnage.js` : l'intérieur des vaisseaux à pied, les personnages
- `js/agilite.js` : les gestes des soldats, aux règles du joueur : roulade (0,55 s, intouchable), accroupi, couverture derrière les blocs bas, tir chargé, coup de crosse, grenade annoncée par un cercle, bouclier du chef. `adresse()` règle leur niveau selon la quête ou le chapitre
- `js/histoire.js` : l'histoire (Sacha, Alma, Nour, Vesk, Sol), l'ouverture en six plans (`OUVERTURE`) et les quatre chapitres
- Aide à viser : `guider()` dans `js/interieur.js` (à pied) et « aide à la visée » dans `js/jeu.js` (en vol) ; n'agit que si l'on touche l'écran, se coupe dans Pause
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

## Commandes, têtes et chasseurs
- `js/commandes.js` : manche flottant (plein régime à 62 px), boutons sobres (verre sombre, anneau fin, icône blanche, blanc plein à l'appui), visée en glissant depuis le bouton de tir (`cmd.ax/ay`), `vibrer()`.
- Manche lâché, le vaisseau garde son cap : aucune aide ne le fait tourner. Le looping est un geste (`bouclerLoop` dans `js/jeu.js`) : manche tenu tout en haut, ou esquive + manche en haut.
- `js/tetes.js` : un casque par camp et par chef, deux visages (Nour, Sol). `densite(.66)` allège les formes sur téléphone.
- `js/campagne/escadres.js` : chasseurs détaillés, utilisés de près ; de loin `guerre.js` garde ses modèles légers.
- `presenter()` (`js/jeu.js`) : écran « VS » des duels et bandeau des chefs. Les quêtes montrent un portrait 3D.
- La sauvegarde garde l'ancienne clé `dernier-soleil` pour ne rien effacer.

## Décors changeants et guerre au large

- `js/ambiances.js` : 4 palettes (braise, cyan, émeraude, sombre) × 6 matières (nébuleuse annulaire, nuage, ceinture, anneaux, épaves, vide). `choisir()` interdit de reprendre la palette précédente ou l'une des deux dernières matières. Le prochain ciel se prépare en vol, par petits carreaux ; `basculer()` change ciel, lumières, reflets et matière. Déclencheurs dans `js/jeu.js` : `passer2()` (saut, retour d'un intérieur) et `zone()` (orbite, champ, large).
- `js/campagne/ligne.js` : deux flottes de cuirassés (Lance et Enclume alliées, Cathédrale et Léviathan ennemis) qui se battent seules : lances d'énergie, salves, essaims, explosions, renforts. On peut couler les ennemis ; leurs tirs ne blessent pas le joueur.
- `js/salles.js` : 7 ambiances d'intérieur (passerelle, néon, ambre, parade, batterie, chantier, réacteur) et leurs pièces maîtresses, aucune des deux dernières ne revient.
- Commandes tactiles (`js/commandes.js`) : les doigts sont suivis par la fenêtre entière, le manche se relâche toujours ; bouton Frein à la place de la barre des moteurs.
- Cadrage (`js/commandes.js`, `mesurer()`, `surveiller()`) : l'interface se dessine toujours sur au moins 760 × 390 points puis rétrécit d'un bloc ; elle suit la partie vraiment visible de la fenêtre. Dans `style.css`, utiliser `var(--h)` et `var(--w)` (1 % du jeu) au lieu de `vh` et `vw`, et `--g`, `--d`, `--b` pour les encoches.

## Personnages, équipages et intérieurs

- `js/armures.js` : les corps d'après la planche des dix-sept personnages. `OS` donne les squelettes (lourd, moyen, robot, mini, os, humain, costaud) : carrure, hanches, longueur des membres. `Forme` fabrique plaques, blocs, tubes et pointes ; une seule matière pour tout, la sorte (peint, tissu, acier nu, peau) voyage avec chaque sommet.
- `js/tetes.js` : casques (trilampe, cyclope, cornu, acier, scaphandre, insecte, sombre…) et visages humains (`coiffure` : coupes, barbe, cache-œil, masque, implant).
- `js/equipages.js` : onze équipages ennemis et neuf équipiers ; jamais les mêmes deux fois de suite.
- `js/campagne/lieux.js`, `plans.js`, `coques.js`, `js/salles.js` : salles, plans variés, coques abordables, styles d'intérieur.

## Démarches, esquives, impacts et galerie

- `js/allures.js` : dix-sept allures (propriété `allure` d'une tenue, dans l'ordre de la planche). Chacune associe une marche, une esquive et une réaction à l'impact, posées par `jouerAllure` après l'animation commune. Les autres équipages héritent de l'allure de leur modèle.
- `js/galerie.js` : bouton « Personnages » du menu. Socles, caméra posée avec un très léger travelling, cycle marche / esquive / impact ; toucher un personnage l'approche et donne ses trois gestes.


## Voix : d'où elles viennent, et ce qu'il faut citer

- Personnages (sauf Sacha) : Kyutai TTS 1.6B (kyutai.org, licence CC BY 4.0), timbres de lecteurs français du jeu CML-TTS (openslr.org/146, licence CC BY 4.0). Mixage : `outils/voix_fr.py`. En cas de vente ou de partage du jeu, garder cette mention dans les crédits.
- Sacha et la Nuit : la vraie voix du créateur du jeu ne va jamais dans ce dépôt, qui est public ; seulement dans la version privée.
- `REPOND` (`js/histoire.js`) et `REPOND2` (`js/campagne/missions.js`) : la réponse que Sacha donne juste après une réplique, partout où elle passe.
