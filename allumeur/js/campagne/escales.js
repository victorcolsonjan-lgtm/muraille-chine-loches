// Les descentes sur les planètes, au milieu de l'histoire : on vole, on se pose, on se bat dehors, on repart. Aucune ne raconte la même chose.
// paix : un beau paysage au bord de l'eau ; mixte : la guerre y passe aussi (guerre : elle est déjà là quand on arrive).
// Clé : chapitre, puis numéro de la planète dans js/univers.js. direct : personne en orbite, la bataille est déjà en bas ; sinon on se pose après le combat spatial.
// appel : la radio, en orbite ; fin : en remontant. Les répliques sont dans js/histoire.js (u1 à u5) ; Sacha répond par REPOND.
import { TS } from './missions.js';
import './scripts.js';
const avec = (t, ...voix) => ({ ...t, voix });
// la guerre finie, la fumée s'en va et l'on repart quand on veut
const APRES = [{ t: 'retour' }, { t: 'repartir' }], regard = (voix, vue) => ({ t: 'regard', voix, vue });
const calme = (voix, vue) => ({ taches: [{ t: 'balade', z: 0, voix, vue }], paix: true });
export const ESCALES = [
  { 0: { nom: 'La mer', appel: ['w1a'], fin: [], paix: true, mixte: true, taches: [regard(['w1c'], ['w1e', 'w1g']), { t: 'invasion', n: [5, 6], titre: 'Le ciel se ferme', voix: ['x1a'] }, { t: 'retour', voix: ['x1c'] }, { t: 'repartir' }] },
    2: { nom: 'La forge', appel: ['u1a'], fin: ['u1i'], canons: [2], taches: [avec(TS.plaine(6), 'u1c'), avec(TS.ruines(6), 'u1e'), avec(TS.fort('Le maître de forge'), 'u1g'), ...APRES] } },
  { 1: { nom: 'La neige', appel: ['x2a'], fin: [], paix: true, mixte: true, guerre: true, taches: [TS.plaine(5), { t: 'liberer', z: [2, 3], txt: 'Libérer les nôtres' }, { t: 'retour', voix: ['x2e'] }, regard(['w2c'], ['w2e', 'w2f']), { t: 'repartir' }] },
    0: { nom: 'La quatrième boîte', direct: true, appel: ['u2a'], fin: L => L ? [] : ['u2i', 'u2j'], canons: [], taches: [avec(TS.plaine(6), 'u2c'), { t: 'activer', z: 3, act: 'Ouvrir l\'épave', enCours: 'Ouverture', txt: 'Fouiller l\'épave', s: 4, renfort: 5, voix: ['u2e'] }, avec(TS.tenir(3, 35), 'u2f', 'u2g'), ...APRES] } },
  {
    0: { nom: 'La rue de Tarek', direct: true, appel: ['u3a'], fin: ['u3h'], canons: [3], taches: [avec(TS.tenir(1, 40, 6), 'u3c'), avec(TS.tranchees(6), 'u3e', 'u3f'), TS.canon(3), ...APRES] },
    1: { nom: 'La machine', appel: ['u4a'], fin: ['u4h'], canons: [], taches: [avec(TS.ruines(7), 'u4c'), { t: 'activer', z: [2, 3, 4], act: 'Baisser le levier', enCours: 'Levier', txt: 'Leviers à baisser', s: 4, renfort: 5, voix: ['u4e'] }, { t: 'chef', z: 4, n: 4, nom: 'Le gardien de la machine', txt: 'Vaincre le gardien' }, ...APRES] },
  },
  { 0: { nom: 'Le dernier horizon', appel: ['w3a'], fin: [], ...calme(['w3c'], ['w3e']) },
    1: { nom: 'Les dernières lampes', appel: ['u5a'], fin: ['u5j'], canons: [3], taches: [avec(TS.tenir(1, 45, 6), 'u5c'), avec(TS.tranchees(7), 'u5e'), avec(TS.canon(3), 'u5g'), avec(TS.fort('Le capitaine du froid', 6), 'u5i'), ...APRES] } },
];
