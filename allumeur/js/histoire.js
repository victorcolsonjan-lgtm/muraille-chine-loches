// L'histoire. Chaque réplique a sa voix dans voix/<clé>.mp3 (fabriquée par outils/voix.py).
// Il y a dix ans, la Flotte Noire a pris Alma, la mère de Sacha. Sacha, neuf ans, était dans un placard. Le Décompte, le bourreau, s'est arrêté devant. Vesk l'a vu aussi, et n'a rien dit.
// Dix ans plus tard, Sacha retrouve le Décompte. En sortant, Sacha entend la voix de sa mère à la radio.
// Ce que Sacha ne sait pas : Alma est branchée à la Machine qui commande la flotte. Des fois c'est elle qui parle, des fois ce n'est plus elle (« maman »).
// La Machine dit « mon trésor ». La vraie Alma, jamais : elle, elle compte. role : montré à côté du nom
export const GENS = { sacha: { nom: 'Sacha', role: 'toi', c: '#ffc27a' }, nour: { nom: 'Nour', role: 'commande l\'Aurore', c: '#8fd0ff' }, vesk: { nom: 'Vesk', role: 'chef de la Flotte Noire', c: '#ff8a7a' }, enfant: { nom: 'Sacha', role: 'neuf ans', c: '#ffc27a' }, decompte: { nom: 'Le Décompte', role: 'bourreau de la Flotte Noire', c: '#ff5a48' }, tarek: { nom: 'Tarek', role: 'ton ami', c: '#9ff0b0' }, sol: { nom: 'Sol', role: 'mécanicienne', c: '#ffd27a' }, alma: { nom: 'Alma', role: 'ta mère', c: '#ffe2b8' }, maman: { nom: 'Maman', role: 'la voix', c: '#ff9ab0' } };
export const LIGNES = {
  // la nuit du placard, vue par Sacha à neuf ans
  o1: ['alma', 'Cache-toi, Sacha. Compte jusqu\'à cent.'],
  o2: ['enfant', 'Un. Deux. Trois. Quatre.'],
  o3: ['vesk', 'C\'est l\'heure, Alma. Viens.'],
  o4: ['enfant', 'Quatre-vingt-dix-sept. Quatre-vingt-dix-huit.'],
  o5: ['decompte', 'Quatre-vingt-dix-neuf.'],
  o6: ['vesk', 'Laisse. Il n\'y a personne, ici.'],
  // dix ans plus tard, dans la prison du Décompte
  t1: ['tarek', 'Ils sont partout ! Fonce, Sacha, on te couvre !'],
  t2: ['tarek', 'Encore eux ! Ne t\'arrête pas !'],
  t3: ['tarek', 'Tout va sauter ! Cours, Sacha, cours !'],
  k1: ['sacha', 'L\'homme qui a pris ma mère est ici. Cette fois, c\'est moi qui viens le chercher.'],
  k2: ['sacha', 'C\'est sa prison. Il garde tout le monde ici.'],
  b1: ['decompte', 'Quatre-vingt-dix-huit. Quatre-vingt-dix-neuf.'],
  b2: ['decompte', 'L\'enfant du placard. Il manquait un chiffre.'],
  b3: ['sacha', 'Cent.'],
  d3: ['decompte', 'Trois.'],
  d2: ['decompte', 'Deux.'],
  d1: ['decompte', 'Un.'],
  d66: ['decompte', 'Éteignez les lumières.'],
  d33: ['decompte', 'Je n\'ai jamais perdu le compte.'],
  b4: ['decompte', 'Ta mère compte encore. Toutes les nuits. Jusqu\'à cent.'],
  b5: ['sacha', 'Où est-elle ?'],
  b6: ['decompte', 'Demande à Vesk. Si tu sors d\'ici.'],
  // de retour dans l'espace : la voix
  i5: ['maman', 'Sacha ? C\'est maman. Je suis vivante. Viens me chercher, mon trésor.'],
  i7: ['sacha', 'C\'est sa voix. Elle est vivante. J\'arrive, maman.'],
  // début des chapitres
  s2: ['sacha', 'Vesk dit que ce n\'est pas ma mère qui m\'appelle. Il ment. Il ment forcément.'],
  s3: ['sacha', 'Ma mère commande les vaisseaux qui me tirent dessus. Et c\'est elle qui me demande de venir.'],
  s4: ['sacha', 'Nadir. Ma mère est là, juste devant. Et je ne sais pas qui va me répondre.'],
  // la voix, à la radio
  c1: ['maman', 'Tu es tout près, mon trésor. Il fait froid, ici. Dépêche-toi.'],
  c2: ['maman', 'N\'écoute pas Nour, mon trésor. Elle ne t\'a pas tout dit.'],
  c3: ['maman', 'Pourquoi tu trembles ? Viens, mon trésor. Je t\'ai gardé une place.'],
  c4: ['maman', 'Je te vois, mon trésor. Avance encore un peu.'],
  // radio
  r1: ['nour', 'Ici Nour, de l\'Aurore. Ces vaisseaux portent un code de leur prison. Abats-les et prends-le !'],
  r2: ['nour', 'Bien joué, Sacha. Viens te poser sur l\'Aurore. Il faut que je te parle de ta mère.'],
  r3: ['nour', 'Voilà le vaisseau amiral. Arrête-le, et on pourra monter à bord.'],
  r4: ['nour', 'Il est bloqué. Pose-toi dans son hangar : le dernier code est à l\'intérieur.'],
  r5: ['nour', 'Ils font sauter le vaisseau ! Tu as trente secondes. Retourne au hangar, cours !'],
  r7: ['nour', 'La Machine s\'éteint, et le vaisseau avec. Trente secondes ! Ramène-la, Sacha !'],
  r6: ['nour', 'Les trois codes marchent. La porte s\'ouvre. Ta mère est derrière.'],
  e1: ['nour', 'Le code est tout au bout, sur la passerelle. Avance salle par salle.'],
  e4: ['nour', 'Elle est tout au bout, derrière la passerelle. Avance salle par salle.'],
  // sur l'Aurore
  a11: ['nour', 'Je suis Nour. Je commande l\'Aurore, le dernier vaisseau libre. Ta mère volait avec moi.'],
  s11: ['sacha', 'Elle est vivante ?'],
  a12: ['nour', 'J\'ai entendu sa voix, moi aussi. Mais fais attention. Dix ans, c\'est long.'],
  a13: ['nour', 'Sa prison est à Nadir, derrière trois portes. Il faut trois codes par porte. Le dernier est toujours dans le vaisseau amiral.'],
  a21: ['nour', 'La voix a raison. Je ne t\'ai pas tout dit.'],
  a22: ['nour', 'Il y a dix ans, la Flotte nous avait encerclés. Deux cents personnes, et des enfants. Vesk m\'a proposé un marché : ta mère, contre nous tous.'],
  a23: ['nour', 'J\'ai donné votre adresse.'],
  s21: ['sacha', 'C\'est vous. C\'est vous qui l\'avez vendue.'],
  a24: ['nour', 'Oui. Et elle le savait. Elle m\'a dit d\'accepter. Elle a juste demandé une heure, pour te cacher.'],
  a31: ['sol', 'La Machine a besoin d\'un cerveau pour commander les vaisseaux. Celui de ta mère est à bout. Il lui en faut un autre.'],
  a32: ['sol', 'Un cerveau de la même famille. C\'est pour ça que la voix t\'appelle, Sacha. C\'est un piège.'],
  a33: ['nour', 'On peut encore faire demi-tour. Personne ne te le reprochera.'],
  s31: ['sacha', 'Elle est là-dedans depuis dix ans. Je vais la chercher.'],
  a41: ['nour', 'On y est. Débranche-la, et toute la Flotte Noire s\'arrête.'],
  a42: ['nour', 'Si la Machine te parle, ne réponds pas. Même si c\'est sa voix. Surtout si c\'est sa voix.'],
  // dans les vaisseaux amiraux
  p21: ['sol', 'Merci ! Moi, c\'est Sol. Je réparais leurs vaisseaux, jusqu\'au jour où j\'ai refusé.'],
  p22: ['sol', 'Ta mère, je l\'ai vue. Elle est vivante. Mais des fois, ce n\'est plus elle. File, je te rejoins sur l\'Aurore !'],
  p31: ['alma', 'Sacha, c\'est moi. La vraie. J\'ai peu de temps. La voix qui te dit de venir, ce n\'est pas moi.'],
  p32: ['alma', 'Elle dit « mon trésor ». Moi, je ne le dis jamais. Moi, je t\'ai appris à compter quand tu as peur.'],
  v11: ['vesk', 'Je te reconnais. L\'enfant du placard. Je t\'ai vu, ce jour-là. Je n\'ai rien dit.'],
  v12: ['vesk', 'Alors écoute-moi bien. Fais demi-tour. Ce n\'est pas ta mère qui t\'appelle.'],
  v21: ['vesk', 'Elle a résisté trois ans. Puis on l\'a branchée à la Machine. C\'est elle qui commande ma flotte, maintenant.'],
  v31: ['vesk', 'Avant ta mère, dans la Machine, il y avait ma fille. Elle avait six ans. Alma a pris sa place.'],
  v32: ['vesk', 'Voilà pourquoi je t\'ai laissé dans ce placard. Ne viens pas à Nadir, Sacha. Je serai obligé de t\'arrêter.'],
  // la fin
  f1: ['vesk', 'Si la Machine ne t\'a pas, elle reprendra ma fille. Pardonne-moi, Sacha.'],
  f2: ['vesk', 'C\'est fini. Je voulais sauver mon enfant, et j\'ai volé la mère d\'un autre. Laisse-moi ici.'],
  s41: ['sacha', 'Ma mère a sauvé votre fille. Aidez-moi à la sauver, elle.'],
  g2: ['vesk', 'Alors dépêchons-nous. Elle est juste là.'],
  h1: ['vesk', 'Va la chercher. Et dis à ma fille que je l\'aimais.'],
  n1: ['maman', 'Reste avec moi, mon trésor. Ici, tu n\'auras plus jamais peur.'],
  n2: ['sacha', 'Un. Deux. Trois. Quatre.'],
  n3: ['alma', 'Cinq. Six. Sept. Sacha ? C\'est toi ? Ne t\'arrête pas de compter.'],
  z1: ['nour', 'Elle respire, Sacha. Vesk a retrouvé sa fille. Et ta mère demande à te voir.'],
  z2: ['nour', 'Elle respire, Sacha. Mais il y a une petite fille qui attend son père. Et je ne sais pas quoi lui dire.'],
  z3: ['alma', 'Quatre-vingt-dix-huit. Quatre-vingt-dix-neuf. Cent. Tu peux sortir, maintenant.'],
};
// la première scène, dans l'ordre (voir prologue.js), puis ce que la radio dit après l'évasion
export const NUIT = ['o1', 'o3', 'o5'], RADIO = ['i5', 'i7'];
// chapitre = système. voix : ce que Sacha se dit en arrivant ; appel : la voix à la radio, après le deuxième code ; salle : ce qu'on traverse au milieu du vaisseau amiral
export const CHAPITRES = [
  { titre: 'Chapitre 1', nom: 'La voix de maman', appel: 'c1', aurore: ['a11', 's11', 'a12', 'a13'], salle: 'reacteur', fin: ['v11', 'v12'], boss: 'Le capitaine', gardes: [2, 1, 3] },
  { titre: 'Chapitre 2', nom: 'Le marché', voix: ['s2', 'c2'], aurore: ['a21', 'a22', 'a23', 's21', 'a24'], salle: 'prison', milieu: ['p21', 'p22'], action: 'Libérer', fin: ['v21'], boss: 'Le geôlier', gardes: [3, 2, 3] },
  { titre: 'Chapitre 3', nom: 'Ce n\'est plus elle', voix: ['s3'], appel: 'c3', aurore: ['a31', 'a32', 'a33', 's31'], salle: 'archives', milieu: ['p31', 'p32'], action: 'Écouter', fin: ['v31', 'v32'], boss: 'L\'archiviste', gardes: [3, 2, 4] },
  { titre: 'Chapitre 4', nom: 'Compte jusqu\'à cent', voix: ['s4'], appel: 'c4', aurore: ['a41', 'a42'], salle: 'coeur', debut: ['f1'], fin: ['f2'], boss: 'Vesk', gardes: [3, 3, 4], choix: true, mere: true },
];
