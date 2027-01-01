# Soleil et Nuit : journal de la nuit du 26 décembre 2026

## Passe 1 : les combats
- Vaisseaux : chasseurs en 5 morceaux, géants en tranches et en organes, 6 fins et plus, jamais deux fois la même d'affilée.
- Assauts tirés au sort : 9 plans, 8 formations, 8 directions. 5 parties lancées de suite : 5 combats différents.
- Tirs visibles en même temps, même quête : 9,4 en moyenne avant, 2,5 après.
- À pied : pièces plus petites d'un tiers environ, soldats occupés, repérage, alerte, encerclement.
- Défauts corrigés : plantage en quittant une pièce (caisse portée), pièces affichées pour rien parce qu'un garde tenait la porte ouverte.

## Passe 2 : six mondes
- Boréale (glace, anneaux, aurores), Fournaise (lave qui bouge), Thalassa (océan lumineux la nuit), Mousse (poison et foudre), Prisme (cristal, nouveau), Karn (forteresse, tranchée éclairée).
- Le soleil a une vraie surface et une couronne : avant, un disque blanc plat.
- Défauts corrigés : trait blanc en travers de l'écran ; planète et soleil toujours au même endroit au départ d'une mission.

## Passe 3 : failles temporelles
- Les escadrons et les croiseurs de renfort sortent d'une faille. Le saut du joueur en ouvre une aussi.
- Défaut corrigé : les failles existaient mais n'étaient pas reliées aux escadrons.

## Passe 4 : intérieurs et soldats
- Alarme visible : gyrophares rouges et lampes qui pulsent quand un soldat donne l'alerte.
- Soldats éloignés dessinés plus légers, au téléphone comme sur ordinateur. Soute : 491 000 → 309 000 triangles, armurerie : 468 000 → 303 000.
- Pièces ennemies éclaircies : on repère mieux les soldats au fond.
- Vérifié : deux quêtes complètes gagnées, alerte en soute (7 soldats sur 7), 400 gestes au hasard sans blocage.

## Passe 5 : le script Blender
- Défauts du script d'origine : un cylindre lumineux cachait toute la vue, les corps n'avaient aucun poids (ils ne bougeaient pas), les rotations animées étaient ignorées.
- `outils/univers_blender.py` : six mondes, flotte, faille temporelle, passerelle, 17 personnages à squelette commun, 51 actions (déplacement, esquive, impact).

## Passe 6 : les grands vaisseaux de près
- Réacteurs des géants : les cônes unis sont remplacés par de vrais jets (bords fondus, cœur blanc, filaments).
- Entrées de hangar : le rectangle uni devient une salle éclairée vue en profondeur, sans triangle de plus.
- Vérifié : quête 9 gagnée de bout en bout (vol puis abordage), quatre formes de géants photographiées.
- Chasseurs, éclaireurs, lourds et soutiens : flammes en carton remplacées par des jets fondus ; un appareil abîmé a une flamme qui tousse.
- Vérifié : quêtes 6 et 12 gagnées, 116 à 128 dessins par image au format téléphone.

## Passe 7 : explosions, chantier, ouverture
- Boules de feu : elles brûlaient en blanc ; on voit maintenant le cœur jaune, les flammes orange et la suie.
- Convois et vaisseaux lointains : mêmes vrais jets, plus aucun cône uni.
- Chantier spatial : caisses jaunes lisses remplacées par des conteneurs à cadre et nervures ; citernes à dômes, cerclages et passerelle.
- Ouverture : la bande noire est assez haute pour deux lignes de texte.
- Film de décollage : 68 images calculées, joué quand on touche Histoire ; un toucher le passe. Vérifié sur écran de téléphone simulé.

## Passe 8 : les corps bougent pour de vrai (d'après la vidéo envoyée)
- Chute physique : treize points reliés, genoux et coudes qui ne plient que dans un sens, arme lâchée. Direction et force viennent du tir ou de l'explosion.
- Jetés à terre par une explosion ou un gros coup, les survivants se relèvent.
- Franchir un abri bas, grimper un bloc plus haut : le joueur (il suffit de pousser vers l'obstacle) et les soldats, qui montent aussi à l'assaut.
- Glissade vers l'abri, corps penché dans les virages.
- Grenades : la boule plate est remplacée par une vraie explosion.
- Astéroïdes : surface lisse et grain de roche au lieu de facettes.
- Défaut corrigé : à l'angle d'un bloc, le grimpeur montait dans le vide.

## Passe 9 : l'alarme et la vraie histoire
- `js/alarme.js` : trente secondes avant l'explosion d'un vaisseau. Sirène, voix de bord, compte à rebours à l'écran, gyrophares et écran qui bat en rouge.
- À pied : la fuite dure 30 s (histoire, quêtes à abordage). Dans l'espace : un géant vaincu brûle, l'alarme sonne, et il saute à zéro ; trop près, son souffle abîme la coque.
- La caméra se retourne pour montrer l'explosion du vaisseau dont on vient de s'échapper.
- Coque du joueur sous 30 % : l'alarme sonne en continu.
- Histoire réécrite autour d'Alma, la mère de Sacha (voir `js/histoire.js`) ; les soleils à rallumer ont disparu. Trois codes ouvrent une porte. 67 répliques refaites.
- Alma est un personnage : branchée à la Machine au chapitre 4, puis elle court derrière le joueur.
- Défaut corrigé : après le choix du chapitre 4, le jeu plantait.
- Défauts corrigés grâce aux parties jouées par le robot : après une fuite, on était renvoyé dans le même vaisseau ; à pied, on pouvait rester coincé contre une porte ou dans un recoin fermé par des meubles.

## Passe 10 : batailles au sol
- `js/campagne/sol.js` (`Sol`, tiré de `Front`) : champ de bataille en plein air, cinq bandes (pose, plaine, tranchées, ruines, fort), couleurs et ciel selon la planète du secteur ; canons à piéger, obus annoncés par un cercle rouge, navettes de renfort, chasseurs en rase-mottes.
- Objectif `aborder` avec `quoi: 'sol'` (`auSol` et `TS` dans `missions.js`) : missions 1, 2, 5, 7 et 9 ; quêtes q14 et q15. Pas en mission 4 : Améthyste est une géante gazeuse, sans sol.
- Vérifié par robot : q14, q15, missions 1, 2, 5, 7, 9 jusqu'au bilan, histoire jusqu'à la fin, 400 gestes à pied, 0 erreur. Pas d'essai sur un vrai téléphone.

## Passe 11 : plus clair, plus fort
- Explosions refaites : `outils/feu.py` calcule deux vraies boules de feu (fluide en 3D), rangées dans `image/feu.jpg` ; `js/feu.js` les joue dans l'espace et à pied. La lumière de l'explosion éclaire les vaisseaux.
- Vaisseaux : combats plus proches, le vaisseau rejoint la cible verrouillée ; une cible abattue à moins de 420 m explose en grand, avec ralenti et secousse.
- Bouton Recharger (touche C), munitions sur le bouton de tir, bouton d'arme en haut à droite.
- Écran allégé : une seule flèche, quatre repères au plus, plus de boussole, titres plus hauts et plus petits. Murs et sols calmés, moins de reflets.
- Quatre salles de plus (`js/campagne/salles_plus.js`) : prison, serre, salle de sommeil, carte des étoiles. Les vaisseaux des quêtes passent de 2 à 4 ou 5 salles (la base : 6). Dans `quetes.js`, `num` donne la place des salles importantes.
- Des soldats au travail dans toutes les salles, vagues plus grosses.
- `js/degats.js` : brûlures aux murs, éclats, plaques d'armure qui volent, barils rouges qui explosent.
- Défauts corrigés : les alliés tuaient tout à la place du joueur dans les batailles ; ils se plantaient devant lui à pied ; la colonne de l'objectif remplissait l'écran de jaune quand on était dessus.

## Passe 12 : un vrai début

- Première scène (js/prologue.js) : la nuit où Alma est emmenée, vue par Sacha à neuf ans entre les lattes d'un placard. Le Décompte s'arrête devant.
- Dix ans plus tard : on joue tout de suite. Hangar, cellules, salle de l'horloge, puis la fuite avant l'explosion. La voix de la mère arrive à la radio en sortant.
- Le Décompte (js/decompte.js) : son visage est un écran qui affiche sa vie, de 100 à 1. Il annonce ses coups : cercle, charge, anneaux. Trois phases ; à chaque tiers il éteint la lumière et revient dans le dos.
- Vérifié : robot jusqu'à la sortie trois fois, histoire entière jusqu'à la fin, mort et reprise dans chaque état du boss, retour au menu. Pas essayé sur un vrai téléphone.

## Passe 13 — de l'action dès la première seconde, des combats de vaisseaux tous différents

- **Ouverture** : on commence dans le hangar de la prison, sous le feu, avec trois équipiers (Tarek crie, les murs sautent). Le placard devient un souvenir de quelques secondes, juste avant le Décompte. L'évasion se fait sous les explosions.
- **`js/duels.js`** : cinq géants (super-canon, bombardement dans les anneaux, torpilles à renvoyer, bouclier à brèche, fuyard) et quatre vaisseaux boss (Le Bélier, La Murène, Les Jumelles, Le Faucheur). Les trois boules à toucher ont disparu de l'histoire, des missions et des quêtes.
- **Histoire** : un combat différent sur chacune des douze planètes (`COMBATS` dans `jeu.js`). **Campagne** : `genre` sur les objectifs `capital`, nouvel objectif `boss`. **Quêtes** : q16 à q20.
- Chasseurs ennemis : quatre modèles au lieu d'un. Bulles et titres ne se chevauchent plus en vol ; le panneau de présentation d'un boss se referme bien.
- Essais au robot : les douze combats de l'histoire sauf redites, histoire jusqu'à la fin, six quêtes de vol, morceaux des missions 1, 2, 4, 6, 9, 10. Pas essayé sur un vrai téléphone.

## Passe 14 : vraies textures et combat à pied
- 12 matières photo de Poly Haven (licence CC0), préparées par `outils/textures.py`, chargées par `js/photos.js`.
- Tôles des vaisseaux et des salles, sols et falaises des planètes, astéroïdes, grottes, armures.
- À pied : glissade (esquive en courant), esquive parfaite (ralenti et vie rendue), séries d'éliminations.
- Vérifié par robot : début de l'histoire, mission 4 entière, joystick. Pas vérifié sur un vrai téléphone ni un vrai Mac.

## Passe 15 : effets au maximum, plus de vie
- `js/cinema.js` : ombres de contact, rayons du soleil, reflets d'objectif, flou de vitesse, couleurs, grain. C'est la première chose coupée si l'appareil peine.
- `js/meteo.js` : neige, braises, sable, spores, cendre selon la planète ; poussière dans les vaisseaux.
- Dégâts reçus presque divisés par deux en vol et par deux à pied ; la vie remonte plus tôt et plus vite.

## Passe 16 : de vrais humains, une vraie lumière, une histoire qui se souvient
- Corps : visages, mains et membres tirés de MakeHuman (données CC0) par `outils/humains.py`, affichés par `js/humain.js`, `js/cheveux.js`, `js/tetes.js`. Tenues, casques et couleurs inchangés. Respiration, appuis, regards, clignement (`vivre` dans `js/personnage.js`).
- Lumière : ciels photographiés de Poly Haven (CC0), `outils/ciels.py`, `js/lumiere.js`. Intérieurs moins blancs, neige moins éblouissante, rochers de l'espace en vraie pierre.
- Audit de l'histoire : Tarek disparaissait après l'ouverture ; l'aveu de Nour n'avait pas de suite ; un seul choix ; Alma se taisait une fois sauvée ; la Reine et le Régent n'avaient pas de passé.
- Liens (`LIENS` dans `js/histoire.js`, `partie.liens`) : trois aveux, trois réponses, gardées en mémoire. Au chapitre 4 : Tarek retient des renforts, la montre réparée par Nour relève une fois, Sol dit comment réveiller Alma. L'épilogue change.
- Qui est qui : Tarek plaisante quand il a honte, il était l'un des deux cents sauvés par Alma ; Nour donne des ordres pour ne pas s'excuser, elle garde la montre ; Sol fait plus confiance aux machines, elle a soudé le siège d'Alma ; Ilena, la Reine, a attendu Nour neuf jours ; le Décompte était le fils du Régent. Alma parle enfin dans la campagne ; Vesk aussi, s'il a été épargné.
- 67 répliques enregistrées en plus (Supertonic), relues par Whisper.
- Vérifié par robot : les quatre visites de l'Aurore, les deux réponses de chaque aveu, les deux fins, début de l'histoire, missions 4 et 8 entières, manette à pied et en vol, 400 gestes au hasard, retour au menu : 0 erreur. Menu affiché après 6,2 Mo. Pas essayé sur un vrai téléphone ni un vrai Mac.

## Passe 17 : sons et décors
- Chaque lieu a son fond, son écho et ses bruits de pas ; les sons viennent de la gauche, de la droite, de près ou de loin.
- Murs et sols habillés : coffrets, vannes, câbles, affiches, vapeur, étincelles ; dehors, herbes, cristaux, braises, barbelés.

## Passe 18 : lisibilité et finesse
- Corrigé : le combat contre le Faucheur s'arrêtait dès son premier tir (variable inexistante).
- Ciels moins saturés, avec de vrais noirs ; voile rouge des blessures limité aux bords et proportionnel au coup.
- Tirs au cœur blanc et au halo coloré, plus fins de près ; réacteurs en plasma animé.
- Première salle de l'histoire : lumière neutre, on distingue les gardes.
- Visages : lisière de cheveux en mèches fines, peau plus lisse.
- Menu Batailles : les boutons de lancement tiennent sur un téléphone couché.
- Vérifié par le robot : les 16 quêtes démarrent et se jouent, missions 6, 8 et 9 finies, 0 erreur. Non mesuré : la fluidité sur un vrai téléphone.

## Passe 19 : espace
- Tuyères : chambre animée avec ailettes et cœur blanc qui suit la poussée. Cristaux de glace profonde. Nébuleuses moins fluo.
- Corrigé : traînées noires dans les rayons du soleil (un sommet de caillou sans normale), rayon de boss qui blanchissait l'écran, mort possible après la victoire.
- Aide discrète : à chaque mort sur la même étape, les coups pèsent 15 % de moins (jusqu'à 40 % du coup normal). Mission 10, même robot : 31 morts avant, 7 après.
- Les 10 missions ont été finies par le robot pendant les passes 18 à 20, 0 erreur.

## Passe 20 : planètes et objets
- Au sol : roche grise et sombre, terre nuancée par plaques, brume moins colorée. Champignons, caisses de transport et tissus refaits.
- Reste à mesurer : la fluidité sur un vrai téléphone et sur le Mac M1.

## Passe 21 : planètes, astéroïdes, grandes salles
- Planètes : cratères irréguliers, falaises en strates, ravines, dunes fines.
- Astéroïdes : blocs taillés (cassures planes, arêtes, cratères) au lieu de boules molles.
- Salles : quatre styles de murs ; dans les grandes salles, passerelle, garde-corps, gros tuyaux, hublots éclairés.
- Testé : missions 1, 4 et 8 finies, quête 3 (indice 2) finie, conquête lancée, 0 erreur.

## Passe 22 : dehors et explosions
- Sols : montagnes et grands vaisseaux visibles à travers la brume, cailloux taillés.
- Explosions et fumées : plus de coupure nette au ras du sol.
- Téléphone : grandes salles allégées (+3 % de triangles par rapport à la passe 20, au lieu de +28 %).
- Testé : mission 5 finie, début de l'histoire et une quête au sol jouées, 0 erreur.

## Passe 23 : boss et réacteurs
- Boss de vol : plaques de blindage, bords usés, énergie dans les fentes, qui déborde quand ils perdent de la vie.
- Croiseurs et géants : vraies tuyères au lieu de disques blancs. Rayons du soleil : seules les lumières proches du soleil en envoient.
- Testé : missions 2, 6 et 7 finies, 0 erreur (les 10 missions sauf 3, 9 et 10 depuis la passe 21).

## Passe 24 : le ciel de l'espace
- Ciel refait : trois nappes de gaz éclairées de côté, voie lactée avec ses rivières de poussière, étoiles de couleurs, petites galaxies.
- Champ d'épaves : grands piliers de gaz sombre. Anneaux : bandes de glace et de roche, assez sombres pour voir les ennemis.
- Bug corrigé : la brume de certains secteurs gardait son rose d'origine, deux fois trop épais, et délavait l'écran.
- Aide renforcée quand on tombe plusieurs fois sur le même objectif : coups reçus jusqu'à ×0,22, tirs jusqu'à ×2.
- Coût mesuré du ciel (préparé une fois par décor) : ×1,75, ramené à ×1,45 sur téléphone avec deux nappes.
- Testé : missions 3, 9 et 10 finies, 0 erreur. Pas vérifié : fluidité sur un vrai téléphone ou un M1.
- Mission 10, « Bombarder encore » : 29 chutes du robot avant l'aide, 12 après (une partie de chaque). Les 8 anneaux sont dégagés ; le robot fonce dans la coque au lieu de contourner.

## Passe 25 : le soleil
- Cœur blanc brûlant, bord coloré, couronne plus large avec des jets, à la place de la boule pâle et granuleuse. Testé : mission 1 finie, 0 erreur.

## Passe 26 : planètes, lisibilité et un vrai blocage
- Planètes : reliefs plus fins (elles paraissent immenses), glace et côtes qui ne brûlent plus de blanc, atmosphère douce au lieu du bord fluo.
- Espace : lumières colorées moins trempées et gaz moins vifs, la première quête se lit mieux.
- Affiches : le texte ne dépasse plus du panneau. Vapeur : un jet au lieu d'une boule.
- Bug corrigé : un meuble trop près d'une porte coupait parfois le niveau en deux (1 fois sur 25 sur la passerelle) ; ennemis et guidage ne passaient plus.
- Testé : missions 4, 5 et 8 finies, 0 erreur ; 25 passerelles et 8 autres ponts sans coupure. Contrôle des ponts des missions 6 et 7 pas terminé (temps dépassé).

## Passe 27 : le jeu en main (sans nouveau bouton)
- Vol : esquive juste avant un tir = ralenti, bouclier +25 %, canons renforcés 3,5 s. Victoires à la suite : bouclier, puis missile et coque toutes les trois. Rocher frôlé à pleine vitesse : canons refroidis.
- À pied : parade (tirer au contact quand l'ennemi lève le bras), élimination par surprise au contact, glissade qui fauche.
- Conseils : esquive, parade et glissade sont expliquées une seule fois, au ralenti, au moment utile.
- Testé geste par geste (y compris tir trop loin ou à côté : rien ne se déclenche) ; missions 2 et 3 finies, 0 erreur. Frôlement et série de victoires vérifiés à part.

## Passe 28 : le passage (d'après la vidéo envoyée)
- L'hyper-vitesse devient un passage : une porte bleue s'ouvre droit devant, on plonge dans un tunnel de membranes percées qui ondule, éclat blanc, sortie dorée. Formes et code à nous.
- Le manche déplace le vaisseau dans le tunnel.
- Premier saut de la partie et portails : 7,7 s. Les suivants : 4,7 s (avant : 2,75 s).
- Ombrage et reflet du soleil coupés dans le tunnel (ils faisaient des rayures).
- Testé : missions 1 et 6 finies, 0 erreur ; images ordinateur et téléphone. Fluidité sur un vrai appareil non mesurée.

## Passe 29 : intérieurs et arme en main
- Salles : tôles et lampes presque neutres, la couleur vient des néons ; couloirs éclairés d'une teinte opposée. Affiches, extincteurs et tuyaux ressortent.
- Arme : plus près du corps, vue avec un objectif plus long que le décor ; lunette dans l'axe du viseur en visée.
- Testé : 4 ambiances de salles en images, visée, départ des tirs ; missions 4 et 7 finies, 0 erreur.

## Passe 30 : trois ennemis qui attaquent autrement
- `js/campagne/roles.js`. Environ un soldat ennemi sur trois a un rôle, en plus de la conduite habituelle.
- Sniper : mire rouge 1,5 s puis un tir fort (20 % de vie) ; bouger l'évite, le toucher l'interrompt. Un seul vise le joueur à la fois.
- Rempart : bouclier de face, avance lentement ; tête, dos ou grenade. Bouclier brisé = sonné 1,8 s.
- Fonceur : court en zigzag, lame ; parade quand il lève le bras. Deux à la fois au plus.
- Un conseil à l'écran, une seule fois par type.
- Bug corrigé : `Effets.dessiner` effaçait les lueurs demandées avant lui (annonce des tirs chargés ennemis invisible).
- Testé : chaque rôle et sa parade un par un ; missions 2, 3 et 8 finies, 0 erreur (la 3 avant les derniers réglages).

## Passe 31 : trois pilotes ennemis à part
- `js/campagne/roles_vol.js`, branché dans `guerre.js` (missions avec grande bataille ; pas les gardes `F.ch` de l'histoire). Un pilote à part au plus par escadron de trois ou plus ; point jaune au radar.
- Mineur : poursuivi, il sème des mines. Une mine enlève environ un quart du bouclier ; tirée, elle blesse les ennemis voisins.
- Gardien : bulle bleue sur quatre voisins au plus, qui ne prennent que 15 % des dégâts des lasers tant qu'il vit.
- As : un seul à la fois, se place dans le dos ; un looping le fait passer devant, 4 s sans riposte.
- Testé : chaque rôle un par un ; missions 1 et 5 finies, 0 erreur (0 et 2 morts en vol).

## Passe 32 : le jeu s'ouvre et se lance plus vite
Mesures sur la machine de test, sans vraie carte graphique ; pas mesuré sur un Mac ou un téléphone.
- Menu visible tout de suite (2,3 s au lieu de 14 à 16 s) ; les planètes se peignent derrière. Un clic trop tôt montre la barre puis continue.
- `js/memoire.js` : les programmes de la carte graphique ne sont plus jetés puis refaits. Lancer la mission 5 : 5,9 s -> 1 s.
- `js/forge.js` : formes calculées 3 fois plus vite, 7,7 millions de valeurs identiques à avant. Entrer en bataille : 5 s -> 2,1 s.
- Arme en main et gants : lumières moins fortes, le bout du canon ne fait plus une tache blanche.
- Testé : missions 9 et 10 finies, 0 erreur ; trois missions lancées à la suite ; ouverture normale jusqu'à la campagne.
- À surveiller : une dizaine de formes et de programmes de plus gardés à chaque mission lancée.

## Passe 33 : chaque chef à pied a son grand coup
Avant, tous les chefs faisaient la même chose (salve, puis onde de choc). `js/chefs.js` ajoute quatre styles :
- saut : il bondit sur toi (sortir du cercle) ; charge : il fonce tout droit (s'écarter, il se cogne) ; rayon : il balaie la salle (se baisser) ; poison : flaques au sol (en sortir).
- Après chaque grand coup, il est à découvert, à genoux, avec une lumière verte : dégâts doublés. Sous la moitié de sa vie, il enchaîne plus vite.
- Un court conseil la première fois seulement. Le Décompte garde son combat à lui.
- Mesuré, joueur simulé qui bouge : premier chef 53 s au lieu de 87, Vesk 92 s au lieu de 154, avec moins de dégâts reçus. La bonne parade donne 0 dégât.
- Testé : missions 6, 8 et 10 finies ; duels des chapitres 1 et 4 finis, 0 erreur. Chapitres 2 et 3 non joués.

## Passe 34 : vrais sols, végétation au vent, falaises
- Cinq photos de sol de Poly Haven (CC0) : terre, craquele, brule, galets, boue. Chaque planète a son sol, avec des plaques d'un deuxième sol.
- `js/vegetation.js` : hautes herbes à épis, herbe basse et fleurs autour du joueur (carreaux replantés devant lui), buissons secs, arbres tordus. Le vent passe par vagues, l'herbe s'écarte sous les pas. Un chemin de terre reste nu. Couleurs propres à chaque planète.
- Falaises en étages à l'horizon, épave géante à moitié enterrée, lumière dorée sur certaines planètes désertiques.
- Mission 10 : moins d'ennemis. Partout en vol : 5 s de protection après une mort (on remourait aussitôt sous les tirs).
- Testé : 6 planètes en images ; missions 2 et 10, quêtes 14 et 15 finies, 0 erreur. Fin de la mission 10 jouée trois fois : 2, 0 et 0 morts au deuxième bombardement.
- Poids au sol : 1,75 million de triangles sur ordinateur (0,83 avant), 0,54 en version téléphone. Fluidité non mesurée sur un vrai Mac ou téléphone.

## Passe 35 : nouvelle histoire, vraie voix, difficulté qui monte
- Histoire réécrite : un livreur, un colis qui parle (Pépin, dernière graine de soleil), la Nuit qui prend la voix de celui qui l'écoute. Les annonces changent à chaque chapitre (`varie`), plus jamais deux fois la même.
- 118 répliques refaites en voix de synthèse. `outils/ma_voix.py` pose une vraie voix sur Sacha et la Nuit. Les enregistrements réels ne sont pas dans ce dépôt, qui est public.
- Difficulté : les coups font de plus en plus mal jusqu'à la mission 6, puis les ennemis plus nombreux prennent le relais. Après plusieurs chutes, les coups s'adoucissent.
- Correction : après une mort en vol, on pouvait revenir dans la coque d'un vaisseau géant et mourir en boucle (63 fois dans un essai). Vérifié sur 14 retours : plus aucune mort dans les 7 secondes.

## Passe 36 : tout saute tout de suite, Sacha parle, vraies voix françaises
- Plus de compte à rebours de 30 secondes. Un géant détruit saute 1,3 à 1,5 s après le dernier coup ; à bord, 4,5 s d'explosions autour du joueur (qui ne peut plus mourir), puis décollage automatique et le vaisseau saute derrière lui.
- Explosions : la coque éclate d'un bout à l'autre, jets de feu, fumée qui reste, cinq nouveaux sons (`outils/boum.py`). Le voyage automatique attend la fin du spectacle.
- Histoire : les répliques des autres sont raccourcies, Sacha répond dans presque chaque scène, aussi en campagne (`REPOND`, `REPOND2`).
- Voix refaites avec un modèle français (`outils/voix_fr.py`, voir LISEZMOI pour les crédits).
- Intérieurs : l'air prend la lumière des lampes (`brume`, `js/cinema.js`), une lumière à la couleur du vaisseau éclaire un bout de chaque salle (`eclairAccent`, `js/interieur.js`), ambiance plus sombre, panneaux et affiches qui n'éblouissent plus. Fluidité non mesurée sur un vrai Mac ou téléphone.

- **Descentes sur les planètes dans l'histoire** (`js/campagne/escales.js`) : cinq planètes ont leur bataille au sol, sans passer par un menu : on vole, on se pose, on se bat dehors, on remonte. Brasille (la forge), Lichen (l'épave du livreur : aucun combat spatial, on descend tout de suite), Safran (défendre la rue de Tarek), Grenat (trois leviers et un gardien), Dernière (le village de Lise). Aucune n'a les mêmes étapes.
- 41 nouvelles répliques, dont Lise, la fille de Vesk ; Vesk en entend parler à la fin (`f3`).
- Vérifié par un robot qui se pose, gagne et remonte : voir la passe. L'arrivée est du côté éclairé et les rochers sont écartés du trajet.

## Passe 37 : nouvelles salles, nouvelles missions à bord, quatre boss de couloir
- Neuf salles d'après des images : cœur, infirmerie, salon, observatoire, atrium, verrière, néons, salle de contrôle, quartiers d'équipage. Étages, escaliers, galeries, équipement mural partout.
- Sept façons de jouer à bord : discrétion, noir, brèche d'air, code de couleurs, charge à porter, prisonniers, officier à rattraper. L'histoire passe par quatre ponts différents.
- Quatre boss : le Bourreau (deux lames, garde, ruées), la Fantôme (invisible, se cherche aux étincelles), la Tisseuse (plafond, bond, petits), le Limier (bouclier, canon, queue électrique).
- Vérifié par un robot, abordages seulement : missions 2, 3, 6, 7, 8, 9, 10 et les quêtes « Le prisonnier », « Cœur volé » en partie. Pas vérifié : vrai téléphone, vrai Mac, sons à l'oreille, fluidité.
- Voix des amis : Kyutai TTS (CC BY 4.0). Les répliques de Sacha arrivent au fur et à mesure.

## Passe 38 : l'histoire s'enrichit, la campagne devient un monde libre
- Histoire : chaque vaisseau ennemi a deux ponts à traverser au lieu d'un. Les quatre boss de couloir y gardent la sortie : Limier, Tisseuse, Fantôme, Bourreau.
- Campagne : un seul bouton, et l'on vole. 14 mondes (les 4 de l'histoire et 10 autres). Se poser sur chaque planète, monter sur l'Aurore, fouiller une station tirée au sort, lancer une mission ou une quête posée dans le ciel, changer de monde par la porte ou par Pause puis Carte.
- Missions, quêtes, batailles, armes et coffres sont toujours là, dans la Carte.
- Vérifié par un robot : les quatre chapitres (partie à bord), planète, Aurore, station, porte, quête, mort et retour en vol, écran de téléphone.

## Passe 39 : équipement depuis le vaisseau, vrais corps, vraies plantes
- Un bouton (touche I) ouvre l'équipement en plein vol et à bord de l'Aurore : armes, vaisseau, soldat, coffres. Le jeu se fige, puis reprend au même endroit avec le nouveau matériel. Toutes les armes et défenses sont au choix dès le début ; les coffres les renforcent.
- Personnages : corps humains pour Nour, Sol, Alma, Vesk, les gardes et les chefs ; six nouveaux visages de soldats (MakeHuman, CC0) sous des casques ouverts ; plis dans le tissu.
- Dehors : herbes, fougères et feuillages photographiés (Poly Haven, CC0, `outils/flore/`) à la place des triangles dessinés ; rochers sans facettes ; couleurs moins criardes. Les mêmes plantes poussent dans les vaisseaux.
- Correction : l'objectif de l'escorte clignotait.
- Vérifié par un robot : bouton d'équipement au clavier et au doigt, début du jeu, quatre chapitres (partie à bord), quête d'escorte au sol, mort et retour au téléphone. Pas vérifié : vrai téléphone, vrai Mac, fluidité réelle.

## Passe 40 : des moments calmes, une musique qui ressent
- Trois haltes sans ennemi dans l'histoire, après un combat : la mer (Océane), la neige (Verrière), le dernier horizon (Écorce, sous le trou noir). On marche jusqu'au bord de l'eau, on regarde, la caméra recule, Sacha et Pépin parlent, on repart.
- En campagne, se poser sur une planète vivante ouvre la même balade ; les mondes de lave et de roche restent des champs de bataille.
- Paysage (`js/campagne/nature.js`) : lac avec miroir (ordinateur), cascade, géants, raies du ciel, papillons, planète à anneaux ou trou noir, oiseaux et vagues.
- Musique : six thèmes originaux (`outils/emotions.py`, instruments FluidR3, MIT) sous les répliques importantes (`js/emotions.js`).
- Vérifié par un robot : les trois haltes du combat spatial au retour en vol, balade en campagne, écran de téléphone, un champ de bataille, musique. Pas vérifié : vrai téléphone, vrai Mac, fluidité réelle, sons à l'oreille. Voix rejouées avec émotion : en cours, pas encore en ligne.

## Passe 41 : chaque planète calme a son paysage et ses bêtes
- `js/campagne/mondes.js` : une fiche par planète (relief, ciel, plantes, décor géant, bêtes, son, objectif). 20 fiches, dont Écorce au dernier chapitre.
- Nouveaux décors : arche et colonnes en mer, banquise et mur de glace, aurore boréale, forêt de champignons géants, îles volantes, cristaux, squelette géant, rochers aspirés par le trou noir. Nouveaux arbres : palmiers, sapins, champignons, cristaux.
- Nouvelles bêtes : baleines qui sautent, baleines du ciel, mammouths, cerfs, échassiers, tortues-îles, méduses volantes.
- Vérifié par un robot : les trois haltes de l'histoire, une balade en campagne, mode téléphone, un champ de bataille, 20 mondes photographiés. Poids : 130 à 302 milliers de triangles au téléphone, 536 à 661 sur ordinateur (six mondes mesurés). Pas vérifié : vrai téléphone, vrai Mac, sons à l'oreille.

## Passe 42 : la guerre et le calme sur la même planète, un scénario par monde

- `js/campagne/scripts.js` : 28 planètes et lunes, 28 déroulés différents. Neuf mondes où la guerre tombe pendant la promenade, six où l'on arrive en pleine bataille avant de rendre le paysage à ses habitants, cinq toujours calmes, huit champs de bataille qui se taisent après la victoire.
- `sol.js` : `guerre(oui)` et `ambiance(k)` font tout basculer sur place (ciel, lumière, fumée, flotte, musique, bêtes qui fuient puis reviennent).
- Histoire : La mer (calme, attaque, calme), La neige (bataille, puis promenade), Le dernier horizon reste calme ; toutes les autres descentes finissent par un moment de paix.
- Campagne : on peut aussi se poser sur les lunes. Une planète déjà jouée se retrouve en paix une visite sur deux.
- 77 nouvelles répliques, leurs voix sont en préparation : en attendant, elles s'affichent en texte.
- Vérifié par un robot : les 28 scénarios joués en entier, trois haltes de l'histoire du combat spatial au redécollage. Non vérifié : vrai téléphone, vrai Mac, difficulté ressentie.

## Passe 43 : une vraie entrée, un ton grave, moins de mots
- Ouverture : Sacha vole vers le soleil d'Aube, la flotte passe devant, « Trois. Deux. Un. », le soleil s'éteint. Puis la prison et le Décompte.
- Après l'évasion : le colis parle devant le soleil mort et le rallume. La Nuit l'a vu.
- Dialogues : 114 répliques retirées, 191 réécrites, plus de blagues (histoire, haltes, planètes, campagne).
- Vu : ouverture, réveil du soleil, trois haltes complètes, un vaisseau (robot, 0 erreur). Pas vu : le duel du Décompte rejoué en entier, vrai téléphone, sons à l'oreille.
- Voix : les répliques réécrites sont muettes (texte à l'écran) tant que leur nouvelle voix n'est pas faite.
- Suite : duel du Décompte joué en entier par le robot (réglé un peu plus court), quatre visites de l'Aurore, fin du jeu jusqu'au générique, 0 erreur. Soleil d'ouverture moins aveuglant. Arbres des salles : couronne irrégulière, plus brûlés par la lampe.

## Passe 44 : une entrée pour chaque chapitre
- `js/entrees.js` : 13 s presque sans mots au début des chapitres 2 (l'épave d'un livreur, neuf boîtes qui s'éteignent), 3 (un jumeau noir vole à côté de nous puis disparaît), 4 (le trou noir et les vaisseaux morts). Jouées une seule fois, passables.

## Passe 45 : commandes du vaisseau visibles
- Ordinateur : les touches de vol n'étaient écrites que dans la pause ; elles sont maintenant à l'écran (`#clavier`). Tactile : le premier doigt posé fait apparaître les boutons, même si l'appareil se dit « souris » (`manette`). Vérifié sur les dix missions de campagne et les vingt quêtes, en téléphone.

## Passe 46 : la galaxie spirale
- `js/ambiances.js` : septième décor « galaxie » (spirale à deux bras, poussière, pouponnières roses, disque d'une étoile naissante, cristaux de glace) et cinquième palette « cosmos » (cyan, magenta, or). C'est le premier ciel montré à qui ne l'a pas encore vu ; ensuite il alterne avec les autres. Image de référence décrite par l'utilisateur.

## Passe 47 : toutes les voix rejouées
- 419 répliques sur 419 ont une voix (217 avant). 396 rejouées avec émotion par Chatterbox multilingue, réécoutées par transcription automatique, jusqu'à quatre prises ; répétitions coupées (`u3b`, `im5s`, `im6s`, `rm9s`, `tg2`, `sa2n`, `c4s`, `im9b`). Reste un peu flou : `c4s`, `im7a`.
- Ce dépôt ne contient que les voix des compagnons. Celles du héros restent hors du dépôt.

## Passe 48 : chasse aux bugs
- Écran noir : si la carte graphique décroche (`webglcontextlost`), la partie est gardée, un bouton « Reprendre » relance le jeu en plus léger pendant une semaine (`allumeur-leger`).
- Une erreur répétée 40 images de suite ramène au menu au lieu de figer le jeu.
- `regler()` ignorait les images de plus de 95 ms : un appareil très lent n'était jamais allégé. Seuls les à-coups isolés sont ignorés maintenant.
- `ouvrirFront()` efface la salle précédente si elle est encore là (fuite de mémoire possible).
- Téléphone : l'onglet « Journal » passait sous les crédits.
- Vérifié par des robots : 10 missions, 20 quêtes, trois ponts de l'histoire, prison, fin du jeu, 20 parcours au hasard, écrans sur deux téléphones et un ordinateur. Pas vérifié : vrai téléphone, vrai Mac, fluidité réelle.
