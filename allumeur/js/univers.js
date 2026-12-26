// Les quatre systèmes. Positions en unités du monde ; le soleil est au centre.
// type : 0 océan, 1 lave, 2 géante gazeuse, 3 glace, 4 forêt lumineuse, 5 désert, 6 monde brisé
// c : quatre couleurs, du creux au sommet. lueur : ce qui brille la nuit. air : atmosphère (null = aucune)
export const SYSTEMES = [
  { nom: 'Aube', phrase: 'Un petit soleil fatigué. C\'est ici que tout commence.',
    ciel: { a: 0x38619a, b: 0x7c4a3e, c: 0xe0a070, graine: 3.1 }, soleil: { mort: 0x7a1c10, vif: 0xffc36b, r: 620 }, accord: [110, 164.8, 220, 277.2], merveille: { type: 'gouffre', r: 215, ou: [6500, 2550, 2050] },
    planetes: [
      { nom: 'Océane', type: 0, r: 420, pos: [3300, 180, -1500], c: [0x06264f, 0x1d8f9c, 0x5f8a45, 0xf3f1ea], lueur: 0xffd79a, air: 0x6fb7ff, nuages: .55, graine: 1.7, gardes: 3, mot: 'La Flotte Noire est déjà là. Détruis-la.' },
      { nom: 'Frérot', type: 5, r: 120, pos: [1905, 640, -1539], c: [0x5c5a62, 0x8b8791, 0xb6b2b8, 0xe6e2e4], lueur: 0x000000, air: null, nuages: 0, graine: 9.3, lune: true },
      { nom: 'Brasille', type: 1, r: 330, pos: [1941, -99, -2098], c: [0x120a0c, 0x2b1a1a, 0x4a2d28, 0x8a6a5c], lueur: 0xff5a14, air: 0xff7a3c, nuages: .25, graine: 4.4, gardes: 5, mot: 'Un monde de lave. Ils y forgent leurs vaisseaux.' },
      { nom: 'Nacre', type: 2, r: 720, pos: [900, 500, 6200], c: [0x9c5a6e, 0xe8b7a4, 0xf6dfca, 0xc98a94], lueur: 0x000000, air: 0xffc9b8, nuages: 0, anneaux: 0xf0cdb4, graine: 2.2, gardes: 6, mot: 'Ils se cachent dans les anneaux.' } ] },
  { nom: 'Vesper', phrase: 'Ici, les plantes ont appris à faire leur propre lumière.',
    ciel: { a: 0x0c3a42, b: 0x2f8f8a, c: 0x8f7ad8, graine: 7.7 }, soleil: { mort: 0x4a1460, vif: 0x9fd8ff, r: 560 }, accord: [98, 146.8, 185, 246.9], merveille: { type: 'pulsar', r: 60, ou: [5200, 2600, 1500] },
    planetes: [
      { nom: 'Lichen', type: 4, r: 440, pos: [-3500, 300, -1700], c: [0x04161c, 0x0d3a3c, 0x155a4a, 0x3b2a5e], lueur: 0x34ffd0, air: 0x3fd6c0, nuages: .3, graine: 5.9, gardes: 5, mot: 'La forêt s\'allume quand tu passes.' },
      { nom: 'Verrière', type: 3, r: 360, pos: [2600, -420, -3600], c: [0x174a78, 0x5fb0d8, 0xc4ecf7, 0xffffff], lueur: 0x4cc8ff, air: 0xa8e4ff, nuages: .35, graine: 8.1, gardes: 6, mot: 'Un océan gelé, fendu d\'un pôle à l\'autre.' },
      { nom: 'Méduse', type: 2, r: 800, pos: [4600, 700, 3900], c: [0x1d2f78, 0x3f6fc4, 0x8bd3e6, 0x6a4bb0], lueur: 0x000000, air: 0x7fb4ff, nuages: 0, anneaux: 0x9fd9ee, graine: 6.4, gardes: 8, mot: 'Une planète sans sol, grande comme un soleil.' } ] },
  { nom: 'Mirage', phrase: 'Trois mondes de sable. Des villes y dorment peut-être.',
    ciel: { a: 0x3a2a26, b: 0xb87438, c: 0x4f8fa0, graine: 12.9 }, soleil: { mort: 0x5e2a08, vif: 0xfff0c4, r: 760 }, accord: [123.5, 185, 207.7, 311.1], merveille: { type: 'gouffre', r: 260, ou: [7000, 1500, 2300] },
    planetes: [
      { nom: 'Safran', type: 5, r: 460, pos: [3600, 100, 2400], c: [0x7a3b1c, 0xc97a34, 0xeab564, 0xfbe6b8], lueur: 0x000000, air: 0xf2b06a, nuages: .15, graine: 3.8, gardes: 6, mot: 'Des villes dorment sous ce sable.' },
      { nom: 'Grenat', type: 1, r: 380, pos: [-3300, 520, 1500], c: [0x1c0410, 0x4a0f24, 0x8a2338, 0xd9727a], lueur: 0xff2f6a, air: 0xd9486a, nuages: .3, graine: 11.6, gardes: 8, mot: 'Ils sont plus nombreux, ici.' },
      { nom: 'Ambre', type: 2, r: 860, pos: [-1500, -800, -6000], c: [0x8a4a18, 0xd99a3c, 0xf8dfa0, 0xb0642c], lueur: 0x000000, air: 0xffd48a, nuages: 0, anneaux: 0xe8c98a, graine: 9.9, gardes: 9, mot: 'La plus grande. Ses anneaux chantent.' } ] },
  { nom: 'Nadir', phrase: 'Un trou noir. Et au bord, la prison.',
    ciel: { a: 0x141226, b: 0x33305c, c: 0xa04038, graine: 21.4 }, soleil: { mort: 0x000000, vif: 0xffffff, r: 520, trou: true }, accord: [82.4, 123.5, 155.6, 233.1],
    planetes: [
      { nom: 'Écorce', type: 6, r: 380, pos: [3900, 600, -2300], c: [0x141018, 0x2c2433, 0x51465a, 0x8d8198], lueur: 0xa24bff, air: 0x6a3fa0, nuages: .2, graine: 14.2, gardes: 8, mot: 'Le trou noir a commencé à la briser.' },
      { nom: 'Dernière', type: 0, r: 400, pos: [-4200, -300, -1900], c: [0x0a1020, 0x24405a, 0x5a5a66, 0xd8dce6], lueur: 0xffc070, air: 0x7a8fc0, nuages: .7, graine: 17.5, gardes: 9, mot: 'Des lampes brillent encore. Quelqu\'un attend.' },
      { nom: 'Linceul', type: 2, r: 760, pos: [600, 900, 6400], c: [0x1a1426, 0x4a3a66, 0x8d7aa8, 0x2c1c3c], lueur: 0x000000, air: 0x9a80d0, nuages: 0, anneaux: 0xb9a4dc, graine: 19.8, gardes: 11, mot: 'Le vaisseau de la Machine. Elle est à l\'intérieur.' } ] }
];
export const VAISSEAUX = [
  { id: 'corbeau', nom: 'Le Corbeau', dit: 'Trois réacteurs, bon partout.', vitesse: 95, turbo: 300, vire: 1.25, coque: 100, missiles: 8, cadence: .13, force: 1, teinte: 0xff0c10 },
  { id: 'faucon', nom: 'Le Faucon', dit: 'Le plus rapide. Il tourne sur une pièce.', vitesse: 125, turbo: 410, vire: 1.65, coque: 85, missiles: 6, cadence: .1, force: .9, teinte: 0x1290ff },
  { id: 'titan', nom: 'Le Titan', dit: 'Lourd, blindé, seize missiles.', vitesse: 85, turbo: 270, vire: 1.0, coque: 200, missiles: 16, cadence: .16, force: 2, teinte: 0xff7a08 },
  { id: 'spectre', nom: 'Le Spectre', dit: 'Discret, précis, mortel de face.', vitesse: 112, turbo: 370, vire: 1.45, coque: 110, missiles: 10, cadence: .12, force: 1.3, teinte: 0x9a3cff, apres: 'm4' },
  { id: 'souverain', nom: 'Le Souverain', dit: 'Le vaisseau des commandants.', vitesse: 108, turbo: 350, vire: 1.35, coque: 170, missiles: 14, cadence: .12, force: 1.8, teinte: 0xffc040, apres: 'm8' },
];
