// L'histoire. Chaque réplique a sa voix dans voix/<clé>.mp3 (fabriquée par outils/voix.py).
// Sacha, qu'on joue, vient d'une famille d'Allumeurs. Alma, sa mère, est morte en voulant sauver le soleil de Nadir ; la fille de Vesk aussi.
// Depuis, Vesk éteint les soleils pour qu'aucun ne s'effondre plus. Nour, sa sœur, résiste. role : montré à côté du nom
export const GENS = { sacha: { nom: 'Sacha', role: 'toi', c: '#ffc27a' }, nour: { nom: 'Nour', role: 'commande l\'Aurore', c: '#8fd0ff' }, vesk: { nom: 'Vesk', role: 'chef de la Flotte Noire', c: '#ff8a7a' }, sol: { nom: 'Sol', role: 'mécanicienne', c: '#ffd27a' }, alma: { nom: 'Alma', role: 'ta mère', c: '#ffe2b8' } };
export const LIGNES = {
  // ouverture : Sacha raconte
  i1: ['sacha', 'Je m\'appelle Sacha. Dans ma famille, on est Allumeurs. Notre métier, c\'est de garder les soleils en vie.'],
  i2: ['sacha', 'C\'est ma mère qui m\'a tout appris. Il y a dix ans, elle est partie sauver le soleil de Nadir. Elle n\'est jamais revenue.'],
  i3: ['sacha', 'Puis la Flotte Noire est arrivée. Des milliers de vaisseaux, et un seul chef : Vesk.'],
  i4: ['sacha', 'Un par un, il a éteint les soleils qui nous restaient. Il cache leur feu dans ses vaisseaux de guerre.'],
  i5: ['sacha', 'Depuis, des millions de gens vivent dans le froid et dans le noir.'],
  i6: ['sacha', 'Moi, je sais rallumer un soleil. Alors j\'ai repris le vaisseau de ma mère. Et je pars les chercher.'],
  // début des chapitres
  s2: ['sacha', 'Le premier soleil brille. Mais Vesk a parlé de ma mère. Nour me cache quelque chose.'],
  s3: ['sacha', 'Ma mère s\'est trompée, et une enfant est morte. Est-ce que je fais la même erreur ?'],
  s4: ['sacha', 'Nadir. C\'est ici que ma mère est morte. C\'est ici que je vais finir son travail.'],
  // radio
  r1: ['nour', 'Sacha, ici Nour. Ces vaisseaux gardent une étincelle, un morceau du soleil. Abats-les et prends-la !'],
  r2: ['nour', 'Bravo, Sacha. Viens te poser sur l\'Aurore. Il est temps qu\'on se rencontre.'],
  r3: ['nour', 'Voilà le vaisseau amiral. Détruis ses six noyaux, et il ne pourra plus bouger.'],
  r4: ['nour', 'Il est bloqué. Pose-toi dans son hangar : la dernière étincelle est à l\'intérieur.'],
  r5: ['nour', 'Tu l\'as ! Mais le vaisseau va exploser. Retourne au hangar, cours !'],
  r6: ['nour', 'Regarde, Sacha. Il se réveille.'],
  e1: ['nour', 'L\'étincelle est tout au bout, sur la passerelle. Avance salle par salle.'],
  // sur l'Aurore
  a11: ['nour', 'Te voilà enfin. Je suis Nour. Je commande l\'Aurore, le dernier vaisseau qui résiste à Vesk.'],
  s11: ['sacha', 'Vous connaissiez ma mère ?'],
  a12: ['nour', 'Alma était mon amie. Tu voles exactement comme elle.'],
  a13: ['nour', 'Pour rallumer un soleil, il faut trois étincelles. La troisième est toujours dans le vaisseau amiral. Il faudra y entrer.'],
  a21: ['nour', 'Tu as parlé à Vesk. J\'aurais dû te le dire avant.'],
  a22: ['nour', 'Le soleil de Nadir était malade. Ta mère a voulu le sauver. Il s\'est effondré, et il est devenu un trou noir.'],
  a23: ['nour', 'Elle est morte là-bas. Et avec elle, une petite fille. La fille de Vesk.'],
  s21: ['sacha', 'Comment vous savez tout ça ?'],
  a24: ['nour', 'Parce que Vesk est mon frère.'],
  a31: ['sol', 'J\'ai lu leurs carnets, Sacha. Le soleil de Nadir n\'est pas mort. Son cœur brûle encore, au fond du trou noir.'],
  a32: ['sol', 'Ta mère avait raison : on pouvait le sauver. Il lui manquait seulement du feu. Trois étincelles.'],
  a33: ['nour', 'Alors on finira son travail. Mais d\'abord, rallume ce soleil-ci.'],
  a41: ['nour', 'On y est, Sacha. Rallume ce soleil, et le trou noir disparaîtra.'],
  a42: ['nour', 'Vesk t\'attend. C\'est ton ennemi, mais c\'est aussi mon frère. Si tu peux, ramène-le-moi.'],
  // dans les vaisseaux amiraux
  p21: ['sol', 'Merci ! Moi, c\'est Sol. Je réparais leurs vaisseaux, jusqu\'au jour où j\'ai refusé.'],
  p22: ['sol', 'Vesk a peur qu\'un autre soleil s\'effondre. C\'est pour ça qu\'il les éteint. File, je te rejoins sur l\'Aurore !'],
  p31: ['alma', 'Ici Alma, à Nadir. Je n\'ai plus assez de feu. Il y a une petite fille avec moi. Je ne la laisserai pas seule.'],
  p32: ['alma', 'Dites à Sacha que le cœur brûle encore. Et dites-lui que je l\'aime.'],
  v11: ['vesk', 'Alors c\'est toi, l\'enfant d\'Alma. Je suis Vesk. J\'éteins les soleils avant qu\'ils ne nous tuent.'],
  v12: ['vesk', 'Tu ne me crois pas ? Demande à Nour ce que ta mère a fait à Nadir.'],
  v21: ['vesk', 'Ma fille avait six ans. Ta mère lui avait promis que son soleil ne risquait rien.'],
  v31: ['vesk', 'Tu as entendu son message. Moi, je l\'écoute toutes les nuits.'],
  v32: ['vesk', 'Viens à Nadir. On finira là où tout a commencé.'],
  // la fin
  f1: ['vesk', 'Tu as la voix de ta mère. Montre-moi que ta lumière vaut mieux que ma nuit.'],
  f2: ['vesk', 'C\'est fini. J\'ai plongé des millions de gens dans le noir. Laisse-moi ici.'],
  s41: ['sacha', 'Ma mère n\'a pas laissé votre fille toute seule. Je ne vous laisserai pas non plus.'],
  g2: ['vesk', 'Alors dépêchons-nous. Je connais le chemin.'],
  h1: ['vesk', 'Va. Rallume-le. Et dis à Nour que je regardais.'],
  z1: ['nour', 'Nadir brille. Mon frère est à côté de moi, et il pleure. Ta mère serait fière de toi.'],
  z2: ['nour', 'Nadir brille. Quelque part dans cette lumière, il y a mon frère, et ta mère. Merci, Sacha.'],
  z3: ['sacha', 'Je m\'appelle Sacha. J\'ai rallumé quatre soleils. Et ce soir, il fait jour partout.'],
};
// l'ouverture : ce qu'on voit pendant chaque réplique, et la fiche affichée
export const OUVERTURE = [['i1', 'heros', 'Sacha', 'Allumeur de soleils'], ['i2', 'soleil'], ['i3', 'amiral', 'La Flotte Noire', 'Son chef : Vesk'], ['i4', 'eteindre'], ['i5', 'monde'], ['i6', 'depart']];
// chapitre = système. voix : ce que Sacha se dit en arrivant ; but : ce qu'il faut faire ; salle : ce qu'on traverse au milieu du vaisseau amiral
export const CHAPITRES = [
  { titre: 'Chapitre 1', nom: 'Le dernier Allumeur', aurore: ['a11', 's11', 'a12', 'a13'], salle: 'reacteur', fin: ['v11', 'v12'], boss: 'Le capitaine', gardes: [2, 1, 3] },
  { titre: 'Chapitre 2', nom: 'Le secret de Nour', voix: ['s2'], aurore: ['a21', 'a22', 'a23', 's21', 'a24'], salle: 'prison', milieu: ['p21', 'p22'], action: 'Libérer', fin: ['v21'], boss: 'Le geôlier', gardes: [3, 2, 3] },
  { titre: 'Chapitre 3', nom: 'Le message d\'Alma', voix: ['s3'], aurore: ['a31', 'a32', 'a33'], salle: 'archives', milieu: ['p31', 'p32'], action: 'Écouter', fin: ['v31', 'v32'], boss: 'L\'archiviste', gardes: [3, 2, 4] },
  { titre: 'Chapitre 4', nom: 'La nuit de Nadir', voix: ['s4'], aurore: ['a41', 'a42'], salle: 'coeur', debut: ['f1'], fin: ['f2'], boss: 'Vesk', gardes: [3, 3, 4], choix: true },
];
