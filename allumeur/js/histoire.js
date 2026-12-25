// L'histoire. Chaque réplique a sa voix dans voix/<clé>.mp3 (fabriquée par outils/voix.py).
export const GENS = { nour: { nom: 'Nour', c: '#8fd0ff' }, vesk: { nom: 'Vesk', c: '#ff8a7a' }, sol: { nom: 'Sol', c: '#ffd27a' } };
export const LIGNES = {
  // ouverture
  i1: ['nour', 'Autrefois, quatre soleils éclairaient nos mondes.'],
  i2: ['nour', 'La Flotte Noire leur a volé leur feu. Un par un, ils s\'éteignent.'],
  i3: ['nour', 'Il ne reste qu\'un seul Allumeur. Toi.'],
  // radio
  r1: ['nour', 'Ici Nour, sur l\'Aurore. La flotte est droit devant. On te couvre !'],
  r2: ['nour', 'Bien joué. Pose-toi sur l\'Aurore, il faut qu\'on parle.'],
  r3: ['nour', 'Le vaisseau amiral ! Détruis ses six noyaux.'],
  r4: ['nour', 'Il ne tire plus. Pose-toi dans son hangar, l\'étincelle est à l\'intérieur.'],
  r5: ['nour', 'Le vaisseau va sauter. Retourne au hangar, cours !'],
  r6: ['nour', 'Regarde. Il se réveille.'],
  e1: ['nour', 'L\'étincelle est sur la passerelle. Avance salle par salle.'],
  // sur l'Aurore
  a11: ['nour', 'Te voilà. Je suis Nour. Je commande ce qui reste de nos vaisseaux.'],
  a12: ['nour', 'Chaque étincelle que tu reprends vient du cœur d\'un soleil. Il en faut trois pour le rallumer.'],
  a13: ['nour', 'La dernière est toujours dans un vaisseau amiral. Il faudra entrer dedans.'],
  a21: ['nour', 'Nadir. J\'espérais ne jamais t\'en parler.'],
  a22: ['nour', 'C\'était notre plus beau soleil. Un Allumeur l\'a poussé trop loin. Il s\'est effondré, et il a tout avalé.'],
  a23: ['nour', 'L\'homme qui te parle s\'appelle Vesk. C\'est mon frère. Il a perdu sa fille là-bas.'],
  a31: ['sol', 'J\'ai lu leurs carnets. Nadir n\'est pas mort. Son cœur brûle encore, au fond du trou noir.'],
  a32: ['sol', 'Avec trois étincelles, on peut le rallumer. Et le trou noir disparaîtra.'],
  a33: ['nour', 'Alors il faut convaincre mon frère. Ou passer sans lui.'],
  a41: ['nour', 'C\'est le dernier soleil. Vesk t\'attend sur son vaisseau.'],
  a42: ['nour', 'S\'il te plaît. Si tu peux, ramène-le-moi.'],
  // dans les vaisseaux amiraux
  p21: ['sol', 'Merci ! Je suis Sol, mécanicienne. Ils éteignent les soleils pour qu\'aucun ne s\'effondre plus.'],
  p22: ['sol', 'Ils croient vraiment bien faire. File, je prends une navette. On se retrouve sur l\'Aurore.'],
  p31: ['vesk', 'Journal de Vesk. Le ciel de Nadir est devenu noir. Ma fille m\'a demandé si c\'était la nuit.'],
  v11: ['vesk', 'Écoute-moi, Allumeur. Tu penses sauver ces mondes.'],
  v12: ['vesk', 'Demande à Nour ce qui est arrivé au soleil de Nadir.'],
  v21: ['vesk', 'J\'ai vu un soleil mourir, Allumeur. Je ne laisserai pas ça recommencer.'],
  v31: ['vesk', 'Viens à Nadir. On finira là où tout a commencé.'],
  // la fin
  f1: ['vesk', 'Tu es venu. Alors montre-moi que ta lumière vaut mieux que ma nuit.'],
  f2: ['vesk', 'C\'est terminé. Laisse-moi ici, je ne mérite pas d\'être sauvé.'],
  g1: ['vesk', 'Tu veux que je t\'aide à le rallumer ?'],
  g2: ['vesk', 'Alors dépêchons-nous. Je connais le chemin.'],
  h1: ['vesk', 'Va. Rallume-le. Et dis à Nour que je regardais.'],
  z1: ['nour', 'Nadir brille. Mon frère est à côté de moi, et il pleure. Merci, Allumeur.'],
  z2: ['nour', 'Nadir brille. Quelque part dans cette lumière, il y a mon frère. Merci, Allumeur.'],
};
// chapitre = système. salle : ce qu'on traverse au milieu du vaisseau amiral
export const CHAPITRES = [
  { titre: 'Chapitre 1', nom: 'Le dernier Allumeur', aurore: ['a11', 'a12', 'a13'], salle: 'reacteur', fin: ['v11', 'v12'], boss: 'Le capitaine', gardes: [2, 1, 3] },
  { titre: 'Chapitre 2', nom: 'Ce que Nour cachait', aurore: ['a21', 'a22', 'a23'], salle: 'prison', milieu: ['p21', 'p22'], action: 'Libérer', fin: ['v21'], boss: 'Le geôlier', gardes: [3, 2, 3] },
  { titre: 'Chapitre 3', nom: 'Le journal de Vesk', aurore: ['a31', 'a32', 'a33'], salle: 'archives', milieu: ['p31'], action: 'Écouter', fin: ['v31'], boss: 'L\'archiviste', gardes: [3, 2, 4] },
  { titre: 'Chapitre 4', nom: 'La nuit de Nadir', aurore: ['a41', 'a42'], salle: 'coeur', debut: ['f1'], fin: ['f2'], boss: 'Vesk', gardes: [3, 3, 4], choix: true },
];
