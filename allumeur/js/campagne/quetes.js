// Les quêtes : une à trois minutes, un seul but chacune, toutes ouvertes. Pour découvrir le jeu.
// ---- des vaisseaux à enchaîner : on aborde, on fait le travail, on décolle, il explose, et on file au suivant
import { TS } from './missions.js';
const melange = l => l.map(q => [Math.random(), q]).sort((a, b) => a[0] - b[0]).map(q => q[1]), un = l => l[Math.floor(Math.random() * l.length)];
// ce que chaque sorte de vaisseau a dans le ventre ; la dernière salle est la plus belle
const NAVIRES = {
  debarquement: { nom: 'Le navire de débarquement', coque: 'enclume', style: 'debarquement', salles: ['caserne', 'prison', 'soute', 'transport', 'cryo'], num: [0, 1, 4] },
  croiseur: { nom: 'Le croiseur lourd', coque: 'croiseur', style: 'lave', salles: ['armurerie', 'caserne', 'carte', 'feu', 'generateur'], num: [0, 1, 4] },
  chasseurs: { nom: 'Le porte-chasseurs', coque: 'lance', style: 'envol', salles: ['soute', 'armurerie', 'envol', 'cryo'], num: [0, 1, 3] },
  amiral: { nom: 'Le vaisseau amiral', coque: 'cathedrale', style: 'amiral', salles: ['generateur', 'serre', 'carte', 'amiral', 'caserne'], num: [0, 1, 4] },
  coursier: { nom: 'Le coursier du vide', coque: 'leviathan', style: 'saut', salles: ['machines_petites', 'cryo', 'saut', 'serre'], num: [0, 1, 3] },
  base: { nom: 'La base du rocher', coque: 'rocher', style: 'roche', salles: ['rade', 'prison', 'batterie', 'puits', 'armurerie', 'poste'], num: [0, 1, 3, 4, 6] },
};
const nettoyer = (z, n, txt) => ({ t: 'nettoyer', z, n, txt }), activer = (z, act, enCours, txt, s = 5, renfort = 3) => ({ t: 'activer', z, act, enCours, txt, s, renfort }), chef = (z, n = 3) => ({ t: 'chef', z, n, txt: 'Vaincre le chef' }), sortir = [{ t: 'fuir', z: 0, s: 30, txt: 'Fuir' }, { t: 'partir', z: 0, txt: 'Retourner au vaisseau' }];
// un arrêt : le trouver, couper ses deux noyaux, se poser, faire les tâches
// les tâches comptent les salles importantes (1, 2…) ; num dit où elles sont dans le vaisseau
const arret = (k, taches, { camp = 1, ou = 'large', noyaux = 2 } = {}) => { const N = NAVIRES[k], ici = z => Array.isArray(z) ? z.map(ici) : z === undefined ? z : N.num[z]; taches = taches.map(t => ({ ...t, ...(t.z !== undefined && { z: ici(t.z) }), ...(t.de !== undefined && { de: ici(t.de) }) })); return [{ t: 'capital', ou, camp, taille: k === 'base' ? 1.25 : 1.1, noyaux, forme: N.coque, abord: true, txt: 'Tirer sur les noyaux', nom: N.nom }, { t: 'aborder', txt: 'Se poser dans le quai', ponts: [{ carte: 'quai', salles: N.salles, style: N.style, nomV: N.nom, camps: [camp], taches: [...taches, ...sortir] }] }]; };
const vol = (id, nom, dit, secteur, dur, obj, plus = {}) => ({ id, nom, dit, secteur, dur, libre: true, camps: [1], allies: { ailiers: 2 }, intro: [], fin: [], par: 3, obj, ...plus }), ou = 'avantposte';
export const QUETES = [
  vol('q1', 'Premier vol', 'Vole vers trois balises.', 0, 0, [{ t: 'scanner', ou, n: 3, s: 2, txt: 'Lire les balises' }], { image: ['nef', 'moi'] }),
  vol('q2', 'La chasse', 'Abats six chasseurs.', 4, 0, [{ t: 'bataille', ou, camps: { 0: 3, 1: 5 }, n: 6, txt: 'Abattre les chasseurs' }], { image: ['nef', 'noir'] }),
  { id: 'q3', image: ['perso', 'garde'], nom: 'À bord', dit: 'Prends la soute et son coffre.', secteur: 1, dur: 0, carte: 'quai', style: 'debarquement', salles: ['soute', 'transport', 'prison', 'cryo'], camps: [1], escouade: 3, taches: [{ t: 'nettoyer', z: 1, n: 7, txt: 'Prendre la soute' }, { t: 'activer', z: 2, act: 'Ouvrir le coffre', enCours: 'Ouverture', txt: 'Ouvrir le coffre', s: 5, renfort: 4 }] },
  vol('q4', 'Le convoi', 'Arrête trois cargos.', 3, 1, [{ t: 'cible', ou, type: 'transport', camp: 1, n: 3, garde: 3, txt: 'Détruire les cargos' }], { image: ['nef', 'navette'] }),
  { id: 'q5', image: ['perso', 'chef'], nom: 'Le duel', dit: 'Un contre un, face au Capitaine Orsk.', secteur: 8, duel: 0 },
  vol('q6', 'Le géant', 'Fais exploser un croiseur.', 5, 1, [{ t: 'capital', ou, camp: 1, taille: 1, noyaux: 3, txt: 'Détruire le croiseur', nom: 'Croiseur noir' }], { image: ['nef', 'croiseur'] }),
  { id: 'q7', image: ['perso', 'vipere'], nom: 'Tenir bon', dit: 'Défends le hangar 45 secondes.', secteur: 6, dur: 1, carte: 'quai', style: 'roche', salles: ['rade', 'poste', 'serre'], camps: [2], escouade: 3, taches: [{ t: 'tenir', z: 0, s: 45, n: 4, pause: 11, txt: 'Tenir le hangar' }] },
  vol('q8', 'Entre les rochers', 'Chasse les pirates sans te cogner.', 7, 2, [{ t: 'bataille', ou: 'champ', camps: { 0: 3, 2: 6 }, n: 8, txt: 'Chasser les Vipères' }], { image: ['perso', 'reine'], camps: [2] }),
  // les grandes quêtes : plusieurs vaisseaux, un plan neuf et un autre équipage à chaque partie
  vol('q9', 'Le prisonnier', 'Deux vaisseaux. Ramène l\'éclaireur.', 1, 1, [...arret('debarquement', [nettoyer(1, 4, 'Prendre la caserne'), activer(2, 'Lire le registre', 'Lecture', 'Trouver où il est')]), ...arret('croiseur', [chef(2), { t: 'escorter', de: 2, z: 0, n: 3, tenue: 'sol', txt: 'Ramener l\'éclaireur' }])], { image: ['perso', 'sol'], par: 7 }),
  vol('q10', 'Cœur volé', 'Du rocher au coursier. Reprends le cœur du réacteur.', 3, 2, [...arret('base', [nettoyer(1, 4, 'Prendre le hangar'), activer(3, 'Couper le générateur', 'Coupure', 'Couper le générateur'), chef(4)]), ...arret('coursier', [nettoyer(1, 4, 'Avancer'), activer(2, 'Prendre le cœur', 'Extraction', 'Reprendre le cœur', 7, 5)])], { image: ['nef', 'croiseur'], par: 8 }),
  vol('q11', 'Trois vaisseaux', 'Trois abordages à la suite.', 6, 3, [...arret('chasseurs', [activer(2, 'Saboter', 'Sabotage', 'Clouer les chasseurs au sol')]), ...arret('coursier', [nettoyer(2, 5, 'Prendre le cœur de saut')]), ...arret('amiral', [nettoyer(1, 4, 'Avancer'), chef(2, 4)])], { image: ['nef', 'noir'], par: 10 }),
  vol('q12', 'Les canons du rocher', 'Fais taire la batterie des Vipères.', 7, 2, [...arret('base', [nettoyer(1, 4, 'Prendre le hangar'), activer(2, 'Piéger les canons', 'Pose', 'Piéger les canons', 6, 4), chef(4)], { camp: 2 }), ...arret('debarquement', [{ t: 'tenir', z: 2, s: 35, n: 4, pause: 11, txt: 'Tenir la soute' }], { camp: 2 })], { image: ['perso', 'vipere'], camps: [2], par: 8 }),
  // au sol : en plein air, avec toute une troupe
  { id: 'q14', image: ['perso', 'heros'], nom: 'La plage', dit: 'Une grande bataille au sol, sur Thalassa.', secteur: 4, dur: 1, sol: { canons: [3] }, camps: [1], taches: [TS.plaine(8), TS.tranchees(7), TS.canon(3)] },
  { id: 'q15', image: ['perso', 'garde'], nom: 'Le fort de Mousse', dit: 'Prends le fort, puis tiens-le.', secteur: 7, dur: 2, sol: { canons: [2] }, camps: [1], taches: [TS.plaine(7), TS.canon(2), TS.ruines(7), TS.fort('Le seigneur du fort'), TS.tenir(4, 40)] },
  // jamais les mêmes : tout est tiré au sort
  { ...vol('q13', 'Mission surprise', 'Tout change à chaque fois.', 6, 2, []), image: ['perso', 'heros'], tirage() { const camp = Math.random() < .35 ? 2 : 1, l = melange(Object.keys(NAVIRES)).slice(0, 2 + (Math.random() < .5)), fin = l.length - 1; return { camps: [camp], secteur: un([1, 3, 6, 7]), par: 4 * l.length, obj: l.flatMap((k, i) => { const n = NAVIRES[k].num.length - 1; return arret(k, [un([nettoyer(1, 4, 'Avancer'), activer(1, 'Pirater', 'Piratage', 'Pirater la salle')]), i === fin ? chef(n) : un([activer(n, 'Poser la charge', 'Pose', 'Poser la charge'), nettoyer(n, 5, 'Prendre la grande salle'), { t: 'tenir', z: n, s: 30, n: 4, pause: 10, txt: 'Tenir la salle' }])], { camp }); }) }; } },
];
