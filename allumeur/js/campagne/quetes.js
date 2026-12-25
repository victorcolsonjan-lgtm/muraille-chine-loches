// Les quêtes : une à trois minutes, un seul but chacune, toutes ouvertes. Pour découvrir le jeu.
const vol = (id, nom, dit, secteur, dur, obj, plus = {}) => ({ id, nom, dit, secteur, dur, libre: true, camps: [1], allies: { ailiers: 2 }, intro: [], fin: [], par: 3, obj, ...plus }), ou = 'avantposte';
export const QUETES = [
  vol('q1', 'Premier vol', 'Vole vers trois balises.', 0, 0, [{ t: 'scanner', ou, n: 3, s: 2, txt: 'Lire les balises' }], { image: ['nef', 'moi'] }),
  vol('q2', 'La chasse', 'Abats six chasseurs.', 4, 0, [{ t: 'bataille', ou, camps: { 0: 3, 1: 5 }, n: 6, txt: 'Abattre les chasseurs' }], { image: ['nef', 'noir'] }),
  { id: 'q3', image: ['perso', 'garde'], nom: 'À bord', dit: 'Prends la soute et son coffre.', secteur: 1, dur: 0, carte: 'quai', camps: [1], escouade: 3, taches: [{ t: 'nettoyer', z: 2, n: 8, txt: 'Prendre la soute' }, { t: 'activer', z: 4, act: 'Ouvrir le coffre', enCours: 'Ouverture', txt: 'Ouvrir le coffre', s: 5, renfort: 4 }] },
  vol('q4', 'Le convoi', 'Arrête trois cargos.', 3, 1, [{ t: 'cible', ou, type: 'transport', camp: 1, n: 3, garde: 3, txt: 'Détruire les cargos' }], { image: ['nef', 'navette'] }),
  { id: 'q5', image: ['perso', 'chef'], nom: 'Le duel', dit: 'Un contre un, face au Capitaine Orsk.', secteur: 8, duel: 0 },
  vol('q6', 'Le géant', 'Fais exploser un croiseur.', 5, 1, [{ t: 'capital', ou, camp: 1, taille: 1, noyaux: 3, txt: 'Détruire le croiseur', nom: 'Croiseur noir' }], { image: ['nef', 'croiseur'] }),
  { id: 'q7', image: ['perso', 'vipere'], nom: 'Tenir bon', dit: 'Défends le hangar 45 secondes.', secteur: 6, dur: 1, carte: 'quai', camps: [2], escouade: 3, taches: [{ t: 'tenir', z: 0, s: 45, n: 4, pause: 11, txt: 'Tenir le hangar' }] },
  vol('q8', 'Entre les rochers', 'Chasse les pirates sans te cogner.', 7, 2, [{ t: 'bataille', ou: 'champ', camps: { 0: 3, 2: 6 }, n: 8, txt: 'Chasser les Vipères' }], { image: ['perso', 'reine'], camps: [2] }),
];
