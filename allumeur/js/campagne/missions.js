// Les dix missions. Chaque mission : une ouverture, une suite d'objectifs (dans l'espace, puis à pied), une conclusion.
// Répliques : voix/<clé>.mp3, fabriquées par outils/voix.py
export const GENS2 = { regent: { nom: 'Le Régent', role: 'premier chef de la Flotte Noire', c: '#ffb04a' }, reine: { nom: 'La Reine', role: 'chef des Vipères', c: '#9dff6a' } };
export const LIGNES2 = {
  im1a: ['nour', 'Le jour est revenu, Sacha. Mais dans dix secteurs, des gens disparaissent en plein soleil.'],
  im1b: ['nour', 'Une balise vient de s\'allumer là-bas. Elle dit ton nom.'],
  rm1a: ['nour', 'Escadron Aurore, formation. On avance ensemble.'], rm1b: ['sol', 'C\'est un message militaire. Quelqu\'un nous a tendu un piège !'], rm1c: ['nour', 'Contacts verts. Ce sont les Vipères, des pirates. Elles tirent sur tout le monde.'], rm1d: ['sol', 'Leur croiseur protège les données. Fais-le tomber.'],
  zm1a: ['sol', 'J\'ai lu les données. La Flotte Noire construit un vaisseau grand comme une lune.'],
  // les batailles au sol
  rs1: ['nour', 'Leurs canons tirent depuis le sol. Pose-toi, on va les faire taire.'], rs1b: ['nour', 'Les soldats sont avec toi. Avance d\'abri en abri !'], rs2: ['sol', 'Leur fonderie est en bas, au milieu de la lave. Il faut la fermer.'], rs5: ['nour', 'Ils débarquent sur la plage. Si la plage tombe, la ville tombe.'], rs7: ['sol', 'Un fort bloque la route, sous la neige. Ouvre-nous le passage.'], rs9: ['nour', 'Karn. Cette fois, on la prend à pied. Tous ensemble !'], rsf: ['nour', 'Tenez bon ! Leurs navettes arrivent.'],
  im2a: ['sol', 'Voilà les Forges. Cent mille ouvriers, et un seul chantier.'], im2b: ['nour', 'On entre, on casse, on ressort. Personne ne doit nous suivre.'],
  rm2a: ['nour', 'D\'abord les tourelles. Sans elles, la porte est ouverte.'], rm2b: ['sol', 'Je t\'ouvre un quai. Trouve la salle de commande et pose les charges.'], rm2c: ['sol', 'Les charges sont armées. Cours !'], rm2d: ['nour', 'Des cargos s\'enfuient avec les plans. Arrête-les !'],
  zm2a: ['regent', 'Le livreur de soleils, chez moi. Je t\'attendais.'], zm2b: ['nour', 'Cette voix. C\'est le Régent, le premier chef de la Flotte Noire. Je le croyais mort.'],
  im3a: ['nour', 'L\'Ossuaire. La première flotte de l\'Aurore s\'est battue ici. J\'y ai perdu tous mes amis.'], im3b: ['sol', 'Leurs boîtes noires savent où se cache le Régent.'],
  rm3a: ['sol', 'Approche-toi des épaves, je lis leur mémoire.'], rm3b: ['reine', 'Ces morts m\'appartiennent, petit oiseau. Tout ce qui brille m\'appartient.'], rm3c: ['nour', 'Un survivant ! Son vaisseau appelle à l\'aide.'], rm3d: ['sol', 'La dernière boîte est dans le grand croiseur. Il faut monter à bord.'],
  zm3a: ['nour', 'Le Régent se cache dans une forteresse, Karn. Il nous manque les codes pour y entrer.'],
  im4a: ['sol', 'Le Voile. Nos écrans ne voient plus rien là-dedans.'], im4b: ['nour', 'Le messager du Régent le traverse en ce moment. Il porte les codes.'],
  rm4a: ['sol', 'La foudre suit le métal. Bouge, ne reste jamais immobile !'], rm4b: ['sol', 'Allume les relais, je te rends la vue.'], rm4c: ['nour', 'C\'est lui ! Ne le laisse pas sauter.'],
  zm4a: ['sol', 'On a la moitié des codes. L\'autre moitié parle d\'une attaque. Sur Thalassa.'],
  im5a: ['nour', 'Douze millions de gens vivent sur cet océan. Ils n\'ont nulle part où fuir.'], im5b: ['nour', 'Alors c\'est ici qu\'on s\'arrête de reculer.'],
  rm5a: ['nour', 'Protège le générateur. S\'il tombe, la ville tombe.'], rm5b: ['sol', 'Les navettes décollent. Reste avec elles !'], rm5c: ['nour', 'Deux croiseurs en approche. Il faut les arrêter avant la ligne.'], rm5d: ['regent', 'Je ne veux pas de votre ville. Je veux ceux qui y dorment.'],
  zm5a: ['nour', 'Écoute la radio. Toute la planète chante ton nom.'],
  im6a: ['nour', 'La Couronne. Le croiseur qui commande tout le front.'], im6b: ['sol', 'Les codes manquants sont sur sa passerelle. Trois ponts à traverser.'],
  rm6a: ['nour', 'Ne le détruis pas. Je veux ce croiseur entier.'], rm6b: ['nour', 'Mes soldats sont avec toi. Prenez le hangar !'], rm6c: ['sol', 'Coupe les deux générateurs, l\'ascenseur s\'ouvrira.'], rm6d: ['nour', 'La passerelle est droit devant. Finis-en.'], rm6e: ['sol', 'Ils ont lancé l\'autodestruction. Sors de là !'],
  zm6a: ['sol', 'On a tous les codes. Et le nom de leur grand vaisseau : le Dévoreur. Il avale des villes entières.'],
  im7a: ['sol', 'Banquise. Une station vide depuis vingt ans. Et son réacteur tourne encore.'], im7b: ['nour', 'Il envoie sa puissance au Dévoreur. On le coupe.'],
  rm7a: ['sol', 'Les cristaux cachent leurs émetteurs. Détruis-les.'], rm7b: ['nour', 'Je n\'aime pas ce silence. Restez groupés.'], rm7c: ['sol', 'Il me faut les deux circuits, puis le cœur du réacteur.'], rm7d: ['sol', 'C\'est instable. Tout va exploser, partez !'],
  zm7a: ['regent', 'Tu coupes mes machines une par une. Fais donc. J\'en ai mille.'],
  im8a: ['nour', 'Des vaisseaux morts se sont remis à voler dans la Ceinture.'], im8b: ['sol', 'Quelqu\'un les réveille. Et je crois savoir qui.'],
  rm8a: ['reine', 'Bienvenue dans mon nid. Tu vas y rester.'], rm8b: ['sol', 'Elle les pilote à distance. Trouve ses antennes !'], rm8c: ['reine', 'Approche. Je t\'attends depuis longtemps.'], rm8d: ['reine', 'Assez. Je déteste le Régent plus que toi. Prends mes vaisseaux.'],
  zm8a: ['nour', 'Les Vipères se battront à nos côtés. Je n\'aurais jamais cru dire ça.'],
  im9a: ['nour', 'Karn. À tous les vaisseaux, ici Nour. Nous n\'avons plus d\'autre endroit où aller.'], im9b: ['nour', 'Gagnons.'],
  rm9a: ['nour', 'Première ligne, avec moi !'], rm9b: ['sol', 'Les canons de Karn se réveillent. Fais-les taire.'], rm9c: ['reine', 'On m\'a dit qu\'il y avait une fête.'], rm9d: ['sol', 'Le bouclier tombe ! La forteresse est ouverte.'], rm9e: ['nour', 'Prends la salle du trône. C\'est là qu\'il se cache.'],
  zm9a: ['regent', 'Trop tard. Le Dévoreur a déjà choisi sa planète.'],
  im10a: ['regent', 'J\'ai vu trois guerres. Les gens libres finissent toujours par se faire du mal.'], im10b: ['regent', 'Branchés tous ensemble, ils n\'auront plus jamais mal.'], im10c: ['nour', 'Des millions de gens dorment derrière nous, Sacha. Et il n\'y a plus que nous.'],
  rm10a: ['sol', 'Quatre générateurs protègent le Dévoreur. Commence par eux.'], rm10b: ['nour', 'Bouclier à terre ! Tous les vaisseaux, feu !'], rm10c: ['sol', 'Il est immobile. À toi d\'entrer.'], rm10d: ['regent', 'Regarde-moi. J\'étais un bon père, moi aussi. J\'ai branché mon fils le premier.'], rm10e: ['nour', 'Il s\'effondre ! Reviens-nous !'],
  // ---- le passé des uns et des autres. Ilena, la Reine, volait avec Nour : elle l'a attendue neuf jours. Le Décompte était le fils du Régent.
  rm1e: ['tarek', 'Escadron Aurore, présent ! J\'ai apporté des sandwichs.'], zm1b: ['alma', 'Grand comme une lune. La Nuit en rêvait. Moi, branchée à elle, je voyais ses rêves.'],
  rm3e: ['nour', 'Cette voix. Non. C\'est impossible.'], zm3b: ['sol', 'Nour, tu trembles.'], zm3c: ['nour', 'Je viens d\'entendre une morte.'],
  rm4d: ['tarek', 'Je ne vois rien, je n\'entends rien, et j\'ai faim. Tout est normal.'], zm5b: ['alma', 'Dix ans dans le noir, Sacha. Apprends-moi quelque chose. Une danse. N\'importe quoi.'],
  rm6f: ['tarek', 'Trois ponts à pied. Et personne n\'a pensé à me prévenir.'], rm7e: ['tarek', 'Je peux chanter, si tu veux.'], rm7f: ['sol', 'Non.'],
  zm7b: ['alma', 'Ne l\'écoute pas. Le Régent parle doucement quand il a peur.'],
  rm8e: ['nour', 'Ilena ? C\'est toi ? J\'ai vu ton vaisseau brûler.'], rm8f: ['reine', 'Oui. Tu l\'as vu brûler, et tu es partie. Je t\'ai attendue neuf jours, Nour.'],
  zm8b: ['nour', 'Je l\'ai laissée là-bas. Je laisse toujours quelqu\'un.'], rm9f: ['nour', 'Ilena. Tu es venue.'], rm9g: ['reine', 'Pas pour toi. Enfin. Pas que pour toi.'],
  rm9h: ['vesk', 'Ici Vesk. J\'ai gardé Karn pendant vingt ans. Leur canon de gauche tire toujours en premier.'],
  rm10f: ['regent', 'Mon fils, tu l\'as déjà rencontré. Il comptait si bien.'], rm10g: ['sacha', 'Le Décompte. C\'était votre fils.'], rm10h: ['tarek', 'Après ça, tu me dois onze repas. Alors tu reviens.'],
  zm10c: ['alma', 'Je connais ce signal, Sacha. Pépin n\'était pas la dernière graine.'],
  zm10a: ['nour', 'Tout le monde se réveille, Sacha. C\'est fini.'], zm10b: ['sol', 'Non. Regarde bien. Là-bas, une balise vient de s\'allumer.'],
};
const v = (...x) => x;
// ---- au sol : on se pose sur la planète et on se bat en plein air. Bandes : 0 pose, 1 plaine, 2 tranchées, 3 ruines, 4 fort
export const auSol = (txt, voix, taches, canons = [], camps = [1]) => ({ t: 'aborder', quoi: 'sol', txt, voix, ponts: [{ sol: { canons }, camps, taches }] });
export const TS = { plaine: (n = 7, voix) => ({ t: 'nettoyer', z: 1, n, txt: 'Traverser la plaine', voix }), tranchees: (n = 7) => ({ t: 'prendre', z: 2, n, txt: 'Prendre les tranchées' }), ruines: (n = 7) => ({ t: 'nettoyer', z: 3, n, txt: 'Nettoyer les ruines' }), canon: (z, renfort = 5) => ({ t: 'activer', z, act: 'Piéger le canon', enCours: 'Charge', txt: 'Canons à détruire', s: 5, renfort, boum: true }), tenir: (z, s = 45, n = 5) => ({ t: 'tenir', z, s, n, pause: 12, txt: 'Tenir la position', voix: v('rsf') }), fort: (nom, n = 5) => ({ t: 'chef', z: 4, n, nom, txt: 'Prendre le fort' }) };
export const MISSIONS = [
  { id: 'm1', nom: 'Premier contact', camps: [1, 2], allies: { ailiers: 3, capital: 1 }, intro: [['im1a', 'planete'], ['im1b', 'lieu:balise']], fin: [['zm1a', 'vaisseau'], ['zm1b', 'allie']], par: 13, obj: [
    { t: 'aller', ou: 'avantposte', de: 'entree', loin: 1500, txt: 'Rejoindre l\'escadron', voix: v('rm1a', 'rm1e') },
    { t: 'scanner', ou: 'balise', n: 3, s: 5, txt: 'Lire les balises' },
    { t: 'bataille', ou: 'balise', camps: { 0: 4, 1: 7 }, n: 14, txt: 'Repousser la Flotte Noire', voix: v('rm1b') },
    { t: 'poursuivre', camp: 1, de: 'balise', route: ['avant', 'station', 'entree', 'flotte'], txt: 'Rattraper l\'éclaireur', nom: 'L\'éclaireur' },
    { t: 'defendre', ou: 'station', quoi: 'generateur', s: 100, camps: [1], txt: 'Défendre la station' },
    auSol('Se poser sur Sahel', v('rs1'), [TS.plaine(7, v('rs1b')), TS.tranchees(6), TS.canon([2, 3])], [2, 3]),
    { t: 'aller', ou: 'avant', txt: 'Rejoindre l\'avant-poste' },
    { t: 'bataille', ou: 'avant', camps: { 0: 5, 1: 5, 2: 6 }, n: 18, txt: 'Survivre aux deux flottes', voix: v('rm1c') },
    { t: 'cible', ou: 'avant', type: 'transport', camp: 2, n: 3, garde: 5, txt: 'Détruire les cargos pirates' },
    { t: 'capital', ou: 'flotte', camp: 1, taille: 1.1, genre: 'survol', txt: 'Détruire le croiseur', nom: 'Croiseur noir', voix: v('rm1d'), front: { 0: 4, 1: 6 } }] },
  { id: 'm2', nom: 'Le chantier naval', camps: [1], allies: { ailiers: 3 }, intro: [['im2a', 'lieu:chantier'], ['im2b', 'vaisseau']], fin: [['zm2a', 'lieu:chantier'], ['zm2b', 'vaisseau']], par: 17, obj: [
    { t: 'cible', ou: 'chantier', type: 'tourelle', camp: 1, n: 5, garde: 5, txt: 'Détruire les tourelles', voix: v('rm2a') },
    { t: 'bataille', ou: 'chantier', camps: { 0: 4, 1: 7 }, n: 14, txt: 'Nettoyer le chantier' },
    { t: 'cible', ou: 'cales', type: 'generateur', camp: 1, n: 3, garde: 6, txt: 'Couper l\'énergie des cales' },
    auSol('Se poser sur Fournaise', v('rs2'), [TS.plaine(7), TS.canon(1), TS.ruines(7), TS.fort('Le maître de forge')], [1]),
    { t: 'capital', ou: 'fonderie', camp: 1, taille: 1.15, genre: 'fuite', abord: true, txt: 'Immobiliser le ravitailleur', nom: 'Ravitailleur' },
    { t: 'aborder', txt: 'Se poser dans le ravitailleur', voix: v('rm2b'), ponts: [{ carte: 'quai', camps: [1], taches: [
      { t: 'nettoyer', z: 2, n: 5, txt: 'Prendre la soute' }, { t: 'activer', z: [4, 6], act: 'Poser la charge', enCours: 'Charge', txt: 'Charges à poser', s: 6 }, { t: 'chef', z: 8, n: 4, nom: 'Le contremaître', txt: 'Prendre la salle de commande' }, { t: 'activer', z: 8, act: 'Pirater', enCours: 'Piratage', txt: 'Voler les plans', s: 14, renfort: 6 }, { t: 'fuir', z: 0, s: 30, txt: 'Fuir', voix: v('rm2c') }, { t: 'partir', z: 0, txt: 'Décoller' }] }] },
    { t: 'cible', ou: 'sortie', type: 'transport', camp: 1, n: 4, garde: 7, fuite: true, txt: 'Arrêter les cargos', voix: v('rm2d') },
    { t: 'capital', ou: 'sortie', camp: 1, taille: 1.3, genre: 'canon', txt: 'Détruire le croiseur du chantier', nom: 'Le Marteau', front: { 0: 5, 1: 7 } }] },
  { id: 'm3', nom: 'La flotte perdue', camps: [2, 1], allies: { ailiers: 3 }, intro: [['im3a', 'lieu:epaves'], ['im3b', 'lieu:coeur']], fin: [['zm3b', 'vaisseau'], ['zm3c', 'lieu:epaves'], ['zm3a', 'vaisseau']], par: 17, obj: [
    { t: 'scanner', ou: 'epaves', n: 4, s: 6, txt: 'Lire les boîtes noires', voix: v('rm3a') },
    { t: 'bataille', ou: 'epaves', camps: { 0: 3, 2: 8 }, n: 14, txt: 'Repousser les Vipères', voix: v('rm3b', 'rm3e') },
    { t: 'escorter', de: 'phare', vers: 'epaves', n: 2, camps: [2], txt: 'Ramener le survivant', voix: v('rm3c') },
    { t: 'cible', ou: 'phare', type: 'tourelle', camp: 2, n: 4, garde: 5, txt: 'Faire taire les pièges' },
    { t: 'capital', ou: 'coeur', camp: 2, taille: 1.2, genre: 'bouclier', abord: true, txt: 'Immobiliser le pilleur', nom: 'Pilleur d\'épaves', voix: v('rm3d'), front: { 0: 4, 2: 6 } },
    { t: 'aborder', txt: 'Monter à bord', ponts: [{ carte: 'quai', camps: [2, 1], taches: [
      { t: 'nettoyer', z: 2, n: 5, txt: 'Prendre la soute' }, { t: 'prendre', z: 6, n: 5, txt: 'Tenir la caserne' }, { t: 'activer', z: 4, act: 'Lire la boîte noire', enCours: 'Lecture', txt: 'Trouver la boîte noire', s: 12, renfort: 5 }, { t: 'chef', z: 8, n: 4, camp: 2, nom: 'Le pilleur', txt: 'Vaincre le pilleur' }, { t: 'fuir', z: 0, s: 30, txt: 'Fuir' }, { t: 'partir', z: 0, txt: 'Décoller' }] }] },
    { t: 'survivre', ou: 'fond', s: 100, camps: [1, 2], txt: 'Tenir jusqu\'au saut' }] },
  { id: 'm4', nom: 'Tempête cosmique', camps: [1, 2], allies: { ailiers: 3 }, intro: [['im4a', 'lieu:oeil'], ['im4b', 'planete']], fin: [['zm4a', 'vaisseau']], par: 14, obj: [
    { t: 'aller', ou: 'bord', txt: 'Entrer dans la nébuleuse', voix: v('rm4a', 'rm4d') },
    { t: 'bataille', ou: 'bord', camps: { 0: 4, 1: 7 }, n: 13, txt: 'Ouvrir le passage' },
    { t: 'scanner', ou: 'relais', n: 4, s: 6, txt: 'Allumer les relais', voix: v('rm4b'), garde: 4 },
    { t: 'survivre', ou: 'oeil', s: 90, camps: [2], txt: 'Traverser l\'œil de la tempête' },
    { t: 'cible', ou: 'oeil', type: 'soutien', camp: 1, n: 4, garde: 7, txt: 'Détruire les vaisseaux de soutien' },
    { t: 'poursuivre', camp: 1, de: 'oeil', route: ['relais', 'bord', 'oeil', 'sortie'], txt: 'Abattre le messager', nom: 'Le messager', dur: 1.7, garde: 4, voix: v('rm4c') },
    { t: 'boss', ou: 'sortie', camp: 1, genre: 'jumelles', txt: 'Vaincre les Jumelles', front: { 0: 4, 1: 5 } }] },
  { id: 'm5', nom: 'Défense planétaire', camps: [1], allies: { ailiers: 3, capital: 1 }, intro: [['im5a', 'planete'], ['im5b', 'allie']], fin: [['zm5a', 'planete'], ['zm5b', 'vaisseau']], par: 15, obj: [
    { t: 'defendre', ou: 'bouclier', quoi: 'generateur', s: 130, camps: [1], txt: 'Protéger le générateur', voix: v('rm5a'), allies: 5 },
    { t: 'cible', ou: 'ligne', type: 'lourd', camp: 1, n: 7, garde: 5, txt: 'Abattre les bombardiers' },
    { t: 'escorter', de: 'ville', vers: 'entree', n: 4, camps: [1], txt: 'Escorter les navettes', voix: v('rm5b') },
    { t: 'bataille', ou: 'ville', camps: { 0: 6, 1: 9 }, n: 20, txt: 'Défendre la ville' },
    auSol('Se poser sur la plage', v('rs5'), [TS.plaine(8), TS.tenir(1, 50, 6), TS.tranchees(7), TS.canon(3)], [3]),
    { t: 'capital', ou: 'ligne', camp: 1, taille: 1.2, genre: ['canon', 'survol'], nb: 2, txt: 'Arrêter les croiseurs', nom: 'Croiseurs d\'invasion', voix: v('rm5c'), front: { 0: 5, 1: 6 } },
    { t: 'defendre', ou: 'bouclier', quoi: 'generateur', s: 90, camps: [1], txt: 'Dernière vague', voix: v('rm5d'), allies: 5 },
    { t: 'poursuivre', camp: 1, de: 'bouclier', route: ['ligne', 'ville', 'flotte'], txt: 'Abattre leur commandant', nom: 'Le commandant', dur: 1.8, garde: 5 }] },
  { id: 'm6', nom: 'L\'abordage', camps: [1], allies: { ailiers: 3, capital: 1 }, intro: [['im6a', 'lieu:croiseur'], ['im6b', 'vaisseau']], fin: [['zm6a', 'vaisseau']], par: 20, obj: [
    { t: 'bataille', ou: 'ecran', camps: { 0: 6, 1: 9 }, n: 16, txt: 'Percer l\'écran de chasseurs' },
    { t: 'cible', ou: 'croiseur', type: 'tourelle', camp: 1, n: 4, garde: 4, txt: 'Détruire les tourelles' },
    { t: 'capital', ou: 'croiseur', camp: 1, taille: 1.9, genre: 'renvoi', abord: true, txt: 'Immobiliser la Couronne', nom: 'La Couronne', voix: v('rm6a'), front: { 0: 5, 1: 6 } },
    { t: 'aborder', txt: 'Se poser dans la Couronne', ponts: [
      { carte: 'quai', camps: [1], enchaine: true, taches: [{ t: 'tenir', z: 0, s: 45, n: 4, pause: 12, txt: 'Tenir le hangar', voix: v('rm6b', 'rm6f') }, { t: 'nettoyer', z: [2, 4], n: 4, txt: 'Prendre la soute' }, { t: 'chef', z: 8, n: 4, nom: 'L\'officier de pont', txt: 'Atteindre l\'ascenseur' }] },
      { carte: 'machines', camps: [1], taches: [{ t: 'nettoyer', z: 2, n: 6, txt: 'Prendre les machines', voix: v('rm6c') }, { t: 'activer', z: [4, 6], act: 'Couper', enCours: 'Coupure', txt: 'Générateurs à couper', s: 8, renfort: 5 }, { t: 'nettoyer', z: 8, n: 6, txt: 'Atteindre l\'ascenseur' }, { t: 'monter', z: 8, txt: 'Monter à la passerelle' }] },
      { carte: 'passerelle', camps: [1], taches: [{ t: 'nettoyer', z: 2, n: 6, txt: 'Traverser la galerie', voix: v('rm6d') }, { t: 'prendre', z: 5, n: 7, txt: 'Prendre la salle de garde' }, { t: 'chef', z: 7, n: 3, nom: 'L\'amiral', txt: 'Vaincre l\'amiral' }, { t: 'activer', z: 7, act: 'Prendre les codes', enCours: 'Copie', txt: 'Prendre les codes', s: 9, renfort: 5 }] },
      { carte: 'quai', depart: 8, camps: [1], taches: [{ t: 'fuir', z: 0, s: 30, txt: 'Fuir', voix: v('rm6e') }, { t: 'partir', z: 0, txt: 'Décoller' }] }] },
    { t: 'aller', ou: 'repli', txt: 'S\'éloigner de la Couronne' }] },
  { id: 'm7', nom: 'Le réacteur', camps: [1, 2], allies: { ailiers: 3 }, intro: [['im7a', 'lieu:station'], ['im7b', 'lieu:cristaux']], fin: [['zm7a', 'planete'], ['zm7b', 'vaisseau']], par: 19, obj: [
    { t: 'cible', ou: 'cristaux', type: 'generateur', camp: 1, n: 5, garde: 5, txt: 'Détruire les émetteurs', voix: v('rm7a') },
    { t: 'bataille', ou: 'cristaux', camps: { 0: 4, 1: 6, 2: 5 }, n: 15, txt: 'Nettoyer les cristaux' },
    { t: 'scanner', ou: 'antenne', n: 3, s: 6, txt: 'Pirater les antennes', garde: 4 },
    auSol('Se poser sur Boréale', v('rs7'), [TS.plaine(7), TS.tranchees(7), TS.ruines(7), TS.fort('Le commandant du fort')], [3]),
    { t: 'aborder', quoi: 'station', ou: 'station', txt: 'Se poser sur la station', ponts: [{ carte: 'station', camps: [1, 2], taches: [
      { t: 'nettoyer', z: 2, n: 5, txt: 'Fouiller la caserne', voix: v('rm7b', 'rm7e', 'rm7f') }, { t: 'prendre', z: 4, n: 5, camp: 2, txt: 'Prendre l\'entrepôt' }, { t: 'activer', z: 9, act: 'Couper le circuit', enCours: 'Coupure', txt: 'Couper le circuit est', s: 9, renfort: 5, voix: v('rm7c') }, { t: 'nettoyer', z: 6, n: 5, txt: 'Prendre l\'armurerie' }, { t: 'activer', z: 10, act: 'Couper le circuit', enCours: 'Coupure', txt: 'Couper le circuit ouest', s: 9, renfort: 5 }, { t: 'chef', z: 11, n: 4, camp: 1, nom: 'Le gardien du réacteur', txt: 'Atteindre le réacteur' }, { t: 'tenir', z: 11, s: 60, n: 5, pause: 14, txt: 'Tenir le réacteur' }, { t: 'fuir', z: 0, s: 30, txt: 'Fuir', voix: v('rm7d') }, { t: 'partir', z: 0, txt: 'Décoller' }] }] },
    { t: 'boss', ou: 'sortie', camp: 1, genre: 'faucheur', txt: 'Vaincre le Faucheur', front: { 0: 5, 1: 6 } }] },
  { id: 'm8', nom: 'La flotte fantôme', camps: [2, 1], allies: { ailiers: 3 }, intro: [['im8a', 'lieu:champ'], ['im8b', 'lieu:epave']], fin: [['zm8a', 'vaisseau'], ['zm8b', 'lieu:epave']], par: 18, obj: [
    { t: 'aller', ou: 'champ', txt: 'Entrer dans la Ceinture', voix: v('rm8a') },
    { t: 'bataille', ou: 'champ', camps: { 0: 4, 2: 9 }, n: 16, txt: 'Déjouer l\'embuscade' },
    { t: 'cible', ou: 'epave', type: 'generateur', camp: 2, n: 4, garde: 6, txt: 'Détruire les antennes', voix: v('rm8b') },
    { t: 'boss', ou: 'epave', camp: 2, genre: 'serpent', txt: 'Vaincre la Murène', front: { 0: 4, 2: 5 } },
    { t: 'capital', ou: 'nid', camp: 2, taille: 1.7, genre: 'bouclier', abord: true, txt: 'Immobiliser le nid', nom: 'Le Nid', front: { 0: 5, 2: 7 } },
    { t: 'aborder', txt: 'Entrer dans le nid', voix: v('rm8c', 'rm8e'), ponts: [
      { carte: 'quai', camps: [2], enchaine: true, taches: [{ t: 'nettoyer', z: [2, 6], n: 5, txt: 'Avancer dans le nid' }, { t: 'prendre', z: 4, n: 5, txt: 'Prendre l\'armurerie' }, { t: 'nettoyer', z: 8, n: 6, txt: 'Atteindre l\'ascenseur' }, { t: 'monter', z: 8, txt: 'Monter' }] },
      { carte: 'passerelle', camps: [2], taches: [{ t: 'nettoyer', z: 2, n: 6, txt: 'Traverser la galerie' }, { t: 'nettoyer', z: 5, n: 7, txt: 'Vaincre sa garde' }, { t: 'chef', z: 7, n: 3, camp: 2, tenue: 'reine', nom: 'La Reine', txt: 'Vaincre la Reine' }] },
      { carte: 'quai', depart: 8, calme: true, camps: [1], taches: [{ t: 'chef', z: 2, n: 5, camp: 1, nom: 'Le chasseur du Régent', txt: 'Repousser la Flotte Noire', voix: v('rm8f', 'rm8d') }, { t: 'partir', z: 0, txt: 'Décoller' }] }] },
    { t: 'bataille', ou: 'sortie', camps: { 0: 5, 1: 9 }, n: 16, txt: 'Vaincre avec les Vipères' }] },
  { id: 'm9', nom: 'L\'assaut final', camps: [1], allies: { ailiers: 4, capital: 2 }, intro: [['im9a', 'allie'], ['im9b', 'lieu:forteresse']], fin: [['zm9a', 'planete']], par: 22, obj: [
    { t: 'bataille', ou: 'ligne', camps: { 0: 9, 1: 13 }, n: 26, txt: 'Enfoncer la première ligne', voix: v('rm9a') },
    { t: 'cible', ou: 'canons', type: 'tourelle', camp: 1, n: 7, garde: 6, txt: 'Faire taire les canons', voix: v('rm9b', 'rm9h') },
    { t: 'capital', ou: 'flanc', camp: 1, taille: 1.3, genre: ['renvoi', 'fuite'], nb: 2, txt: 'Briser le flanc', nom: 'Gardiens de Karn', voix: v('rm9c', 'rm9f', 'rm9g'), front: { 0: 8, 1: 9 } },
    { t: 'cible', ou: 'forteresse', type: 'generateur', camp: 1, n: 4, garde: 8, txt: 'Détruire le bouclier de Karn' },
    auSol('Se poser sur Karn', v('rs9'), [TS.plaine(9), TS.canon([1, 2], 6), TS.ruines(8), TS.fort('Le gardien des portes', 7), TS.tenir(4, 40, 6)], [1, 2]),
    { t: 'capital', ou: 'forteresse', camp: 1, taille: 1.9, genre: 'canon', abord: true, txt: 'Immobiliser la citadelle', nom: 'La Citadelle', voix: v('rm9d'), front: { 0: 8, 1: 9 } },
    { t: 'aborder', txt: 'Entrer dans la citadelle', ponts: [
      { carte: 'station', camps: [1], enchaine: true, taches: [{ t: 'tenir', z: 0, s: 40, n: 5, pause: 11, txt: 'Tenir le hangar' }, { t: 'prendre', z: [2, 4], n: 6, txt: 'Prendre les salles' }, { t: 'nettoyer', z: 9, n: 6, txt: 'Avancer' }, { t: 'chef', z: 11, n: 5, nom: 'Le bourreau', txt: 'Vaincre le bourreau' }, { t: 'monter', z: 11, txt: 'Prendre l\'ascenseur' }] },
      { carte: 'passerelle', camps: [1], taches: [{ t: 'nettoyer', z: 2, n: 7, txt: 'Traverser la galerie', voix: v('rm9e') }, { t: 'prendre', z: 5, n: 8, txt: 'Prendre la salle de garde' }, { t: 'nettoyer', z: 7, n: 7, txt: 'Prendre la salle du trône' }, { t: 'activer', z: 7, act: 'Ouvrir le ciel', enCours: 'Ouverture', txt: 'Ouvrir la route', s: 14, renfort: 7 }] },
      { carte: 'quai', depart: 8, camps: [1], taches: [{ t: 'fuir', z: 0, s: 30, txt: 'Fuir' }, { t: 'partir', z: 0, txt: 'Décoller' }] }] },
    { t: 'bataille', ou: 'ligne', camps: { 0: 9, 1: 11 }, n: 20, txt: 'Finir la bataille' }] },
  { id: 'm10', nom: 'Le dernier vaisseau', camps: [1], allies: { ailiers: 4, capital: 2 }, intro: [['im10a', 'soleil'], ['im10b', 'titan'], ['im10c', 'vaisseau']], fin: [['zm10a', 'soleil'], ['zm10b', 'vaisseau'], ['zm10c', 'soleil']], par: 24, titan: true, obj: [
    { t: 'bataille', ou: 'ligne', camps: { 0: 9, 1: 12 }, n: 22, txt: 'Atteindre le Dévoreur' },
    { t: 'cible', ou: 'titan', type: 'generateur', camp: 1, n: 4, garde: 8, haut: 420, txt: 'Détruire les générateurs', voix: v('rm10a') },
    { t: 'titan', ou: 'titan', part: .5, txt: 'Bombarder le Dévoreur', nom: 'Le Dévoreur', voix: v('rm10b'), front: { 0: 9, 1: 8 } },
    { t: 'cible', ou: 'flanc', type: 'soutien', camp: 1, n: 5, garde: 6, txt: 'Empêcher les réparations' },
    { t: 'defendre', ou: 'fuite', quoi: 'capital', s: 100, camps: [1], txt: 'Protéger l\'Aurore', allies: 5 },
    { t: 'titan', ou: 'titan', part: 0, txt: 'Bombarder encore', nom: 'Le Dévoreur', front: { 0: 9, 1: 7 } },
    { t: 'aborder', quoi: 'titan', txt: 'Entrer dans le Dévoreur', voix: v('rm10c', 'rm10h'), ponts: [
      { carte: 'quai', camps: [1], enchaine: true, taches: [{ t: 'nettoyer', z: [2, 4], n: 6, txt: 'Prendre le hangar' }, { t: 'chef', z: 8, n: 5, nom: 'Le garde rouge', txt: 'Atteindre l\'ascenseur' }] },
      { carte: 'machines', camps: [1], taches: [{ t: 'nettoyer', z: 2, n: 8, txt: 'Prendre le cœur' }, { t: 'activer', z: [4, 6], act: 'Surcharger', enCours: 'Surcharge', txt: 'Réacteurs à surcharger', s: 9, renfort: 6 }, { t: 'tenir', z: 8, s: 50, n: 6, pause: 12, txt: 'Attendre l\'ascenseur' }] },
      { carte: 'passerelle', camps: [1], taches: [{ t: 'nettoyer', z: 2, n: 7, txt: 'Traverser la galerie' }, { t: 'nettoyer', z: 5, n: 8, txt: 'Vaincre la garde' }, { t: 'chef', z: 7, n: 3, tenue: 'regent', nom: 'Le Régent', txt: 'Vaincre le Régent', duel: v('rm10d', 'rm10f', 'rm10g') }] },
      { carte: 'quai', depart: 8, camps: [1], taches: [{ t: 'fuir', z: 0, s: 30, txt: 'Fuir', voix: v('rm10e') }, { t: 'partir', z: 0, txt: 'Décoller' }] }] },
    { t: 'aller', ou: 'fuite', txt: 'S\'éloigner du Dévoreur' }] },
];
// batailles libres
export const ASSAUT = { id: 'assaut', secteur: 5, nom: 'Assaut stellaire', camps: [1], allies: { ailiers: 4, capital: 1 }, intro: [], fin: [], par: 9, dur: 4, libre: true, obj: [
  { t: 'bataille', ou: 'ecran', camps: { 0: 8, 1: 11 }, n: 20, txt: 'Percer l\'écran' }, { t: 'cible', ou: 'croiseur', type: 'generateur', camp: 1, n: 4, garde: 7, haut: 300, txt: 'Détruire les générateurs' }, { t: 'capital', ou: 'croiseur', camp: 1, taille: 2.4, genre: 'bouclier', txt: 'Détruire le vaisseau-mère', nom: 'Vaisseau-mère', front: { 0: 7, 1: 9 } }] };
export const PATROUILLE = { id: 'patrouille', nom: 'Patrouille libre', camps: [1, 2], allies: { ailiers: 3, capital: 1 }, intro: [], fin: [], par: 0, dur: 3, libre: true, sansFin: true, obj: [] };
export const contrat = (S, n) => { const l = Object.keys(S.lieux).filter(k => k !== 'entree'), ou = l[Math.floor(Math.random() * l.length)], de = l[Math.floor(Math.random() * l.length)], camp = 1 + n % 2; return [{ t: 'bataille', ou, camps: { 0: 5, 1: 6, 2: 6 }, n: 14, txt: 'Bataille en cours' }, { t: 'cible', ou, type: 'transport', camp, n: 3, garde: 5, txt: 'Arrêter le convoi' }, { t: 'escorter', de: ou === de ? 'entree' : de, vers: ou, n: 3, camps: [camp], txt: 'Escorter le convoi' }, { t: 'capital', ou, camp, taille: 1 + Math.random() * .5, noyaux: 4, txt: 'Détruire le croiseur', nom: 'Croiseur', front: { 0: 4, [camp]: 5 } }, { t: 'cible', ou, type: 'tourelle', camp, n: 4, garde: 4, txt: 'Libérer l\'avant-poste' }][n % 5]; };
