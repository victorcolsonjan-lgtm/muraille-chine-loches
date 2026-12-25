// L'arbre du vaisseau : cinq branches, chacune part du cœur du Corbeau. Une case s'ouvre quand la précédente a un point.
export const BRANCHES = [
  ['Canons', [['canon', 'Puissance', 'Chaque tir frappe 20 % plus fort.', 5], ['charge', 'Charge rapide', 'La barre de tir se remplit plus vite.', 3], ['jumeaux', 'Canons jumeaux', 'Quatre lasers à chaque appui.', 1], ['nova', 'Nova', 'Le tir à pleine charge souffle plus large.', 3]]],
  ['Munitions', [['mun', 'Chargeur', 'Vingt tirs de plus avant de recharger.', 5], ['froid', 'Recharge', 'Les munitions reviennent plus vite.', 4], ['missiles', 'Soute', 'Deux missiles de plus.', 4], ['essaim', 'Missiles doubles', 'Deux missiles partent pour un.', 1]]],
  ['Coque', [['coque', 'Blindage', 'La coque encaisse 20 % de plus.', 5], ['bouclier', 'Bouclier', 'Le bouclier absorbe 30 % de plus.', 4], ['etrave', 'Étrave', 'Les rochers font moins mal.', 2], ['repare', 'Réparation', 'La coque se répare plus vite.', 3]]],
  ['Moteurs', [['moteur', 'Poussée', 'Tu voles 9 % plus vite.', 5], ['turbo', 'Turbo', 'Le turbo pousse 12 % plus loin.', 3], ['frein', 'Aérofreins', 'Tu ralentis et tu repars plus sec.', 2]]],
  ['Aérodynamisme', [['virage', 'Ailes', 'Tu tournes 9 % plus serré.', 5], ['voltige', 'Voltige', 'Tes loopings sont plus courts.', 3], ['esquive', 'Tonneau', 'L\'esquive revient plus vite.', 3]]],
];
export const NOEUDS = {}; BRANCHES.forEach(([b, l], i) => l.forEach(([id, nom, dit, max], j) => { NOEUDS[id] = { id, nom, dit, max, col: i, rang: j, avant: j ? l[j - 1][0] : null, branche: b }; }));
export const prixNoeud = (id, n) => Math.round(260 * (n + 1) * (1 + NOEUDS[id].rang * .35) / 10) * 10;
export const ouvertNoeud = (plus, id) => !NOEUDS[id].avant || (plus[NOEUDS[id].avant] || 0) > 0;
