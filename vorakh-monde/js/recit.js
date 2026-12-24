// Le Dernier Serment. Quatre serments tiennent la porte de la Citadelle ; Vaelen en défait au moins deux, dans l'ordre qu'il veut,
// et chaque choix change ce qu'on lui dit, qui l'aide, ce que devient le monde et comment tout finit.
// c : les choix de la partie. Une réplique peut être une fonction de c : elle rend alors la liste à dire.
export const QUI = { V: ['Vaelen', '#ffb27a'], X: ['La Voix', '#a8e4f2'], I: ['Isaure', '#a8e4f2'], N: ['Nymeria', '#5fd6e0'], M: ['Morvanna', '#ff7a45'], R: ['L’Armure', '#f2cd74'], S: ['Le Souverain', '#d9c48f'], C: ['Le Contremaître', '#ff9a4a'], '': ['', '#e6e0d3'] };
export const SERMENTS = ['meute', 'forge', 'nymeria', 'morvanna'];
export const defaits = c => SERMENTS.filter(s => c[s]).length, graces = c => ['meute', 'forge', 'nymeria', 'morvanna'].filter(s => c[s] === 'grace').length + (c.donjon === 'libre' ? 1 : 0);
const doux = c => graces(c) >= Math.max(1, defaits(c) - 1), voix = c => c.verite ? 'I' : 'X';
export const RECIT = {
  ouverture: [['', 'Un mort n’a pas froid. Vaelen avait froid.'], ['X', 'Debout. S’il te plaît.'], ['V', 'Qui parle ?'], ['X', 'Quelqu’un qui n’a plus que toi. J’ai soufflé sur ta braise. Elle tiendra jusqu’à l’aube.'], ['X', 'Quatre serments ferment la Citadelle du Souverain. Défais-en deux. Lesquels, c’est toi qui vois.'], ['V', 'J’ai servi le Souverain.'], ['X', 'Je sais.']],
  // ---- premiers pas dans chaque région : la voix commente ce qu'il a déjà fait
  foret: c => [[voix(c), 'La meute d’Ombre a juré de garder le nord. Son chef dort au bout du sentier.'], ...(c.morvanna === 'grace' || c.nymeria === 'grace' ? [['V', 'Je l’écouterai avant de frapper.'], [voix(c), 'Il ne parle pas, tu sais.'], ['V', 'Raison de plus.']] : [])],
  mines: c => [[voix(c), 'Les Broyeurs creusent depuis vingt ans. Plus personne ne leur a dit d’arrêter.'], ...(c.meute === 'sang' ? [[voix(c), 'Ceux-là non plus ne pourront pas te supplier.']] : [['V', 'Qu’est-ce qu’ils cherchent ?'], [voix(c), 'Le cœur. Tout le monde cherche le cœur.']])],
  cicatrice: c => [['V', 'Je connais cet endroit. Il n’y avait pas de gouffre.'], [voix(c), 'Il y avait une ville.'], ['V', 'Le Souverain a dit : frappe l’Ancien, et la guerre s’arrête. J’ai frappé.'], [voix(c), c.verite ? 'J’étais sur la place, papa.' : 'Un seul coup. Et la guerre s’est arrêtée. Il ne restait personne pour la faire.']],
  extracteurs: c => [[voix(c), 'Des Extracteurs. Ils ramassent les âmes tombées dans la plaie.'], ['V', 'Pour qui ?'], [voix(c), c.donjon ? 'Pour l’Armure. Elle les brûle pour rester debout.' : 'Pour celui qui est assis là-haut.']],
  domaine: c => [[voix(c), 'Le Domaine de Nymeria. Elle a juré que rien ne sortirait de l’eau.'], ...(c.morvanna ? [['V', 'Sa sœur m’a dit qu’elle mordait.'], [voix(c), 'Sa sœur ne ment jamais. C’est son défaut.']] : [])],
  antre: c => [[voix(c), 'L’Antre de Morvanna. Le sang de l’Ancien est tombé ici, et il s’est levé.'], ...(c.nymeria === 'sang' ? [[voix(c), 'Elle sait, pour Nymeria. Elle le sent sur ta lame.']] : [])],
  donjon: c => [[voix(c), 'Le Donjon du Souverain. N’y va pas.'], ['V', 'Pourquoi ?'], [voix(c), c.verite ? 'Parce que tu voudras tuer quelqu’un, et que ce sera juste.' : 'Parce qu’il y a quelqu’un dedans, et que tu le connais.']],
  porteFermee: c => [[voix(c), defaits(c) ? 'Un serment tient encore. Trouve-en un autre.' : 'La porte tient par quatre serments. Il faut en défaire deux.']],
  porteOuverte: c => [[voix(c), 'Écoute. La herse tombe.'], ['V', 'La Citadelle.'], [voix(c), defaits(c) === 2 && !c.donjon ? 'Tu peux monter maintenant. Ou finir de voir le monde. Il ne bougera pas, lui.' : 'Il t’attend.']],
  // ---- la meute
  alpha: c => [['X', 'C’est lui. Le premier Chasseur.'], ['V', 'Il est attaché à son serment par la peau.']].map(l => l[0] === 'X' ? [voix(c), l[1]] : l),
  alphaChoix: c => [[voix(c), 'Il ne se relèvera pas. C’est à toi de dire la fin.']],
  alphaGrace: c => [['', 'Vaelen coupa le serment, pas la gorge.'], ['V', 'File.'], [voix(c), 'Toute la meute t’a vu faire. Aucun Chasseur ne lèvera plus la griffe sur toi.']],
  alphaSang: c => [['', 'Le givre fondit d’un coup, comme un souffle qu’on lâche.'], [voix(c), 'Sa force est dans ta lame. Et la meute, elle, a entendu.']],
  // ---- la forge
  contremaitre: c => [['C', 'QUOTA. NON. ATTEINT.'], ['V', 'La guerre est finie.'], ['C', 'QUOTA. NON. ATTEINT.']],
  forgeChoix: c => [['C', 'ORDRE. SUIVANT.'], [voix(c), 'Il demande ce qu’il doit faire. Personne ne lui a parlé depuis vingt ans.']],
  forgeGrace: c => [['V', 'Quota atteint. Rentrez chez vous.'], ['C', 'CHEZ. NOUS.'], ['', 'Dans toute la mine, les foreuses s’arrêtèrent l’une après l’autre. On entendit le vent.']],
  forgeSang: c => [['V', 'Une dernière commande. Ma lame.'], ['C', 'COMMANDE. ACCEPTÉE.'], ['', 'L’acier ressortit blanc. Les Broyeurs se remirent à creuser.']],
  // ---- Nymeria
  nymeria: c => [['N', 'Bourreau. Je reconnais la lame avant l’homme.'], c.morvanna === 'sang' ? ['N', 'Et je reconnais le sang dessus. C’est celui de ma sœur.'] : c.morvanna === 'grace' ? ['N', 'Ma sœur dit que tu sais t’arrêter. Montre-moi.'] : ['V', 'Laisse-moi passer.'], c.meute === 'grace' ? ['N', 'Les loups se taisent, au nord. Qu’est-ce que tu leur as fait ?'] : ['N', 'C’est ce que tu avais dit la première fois.']],
  nymeriaMi: [['N', 'Vingt ans que je mords cette plaie pour qu’elle se taise !']],
  nymeriaChoix: c => [['N', 'J’ai juré de noyer ce qui sortirait de là. J’ai noyé des gens.'], [voix(c), 'Elle ne se défend plus.']],
  nymeriaGrace: c => [['V', 'Garde l’eau. Laisse les gens.'], ['N', 'Quand tu te battras là-haut, lève la main. La marée te doit quelque chose.']],
  nymeriaSang: c => [['N', 'Qui la tiendra, maintenant ?'], ['V', 'Tenir quoi ?'], [voix(c), 'Ne l’écoute pas.'], ['V', 'Tu as hésité.']],
  // ---- Morvanna
  morvanna: c => [['M', 'Le sang de l’Ancien m’a faite. Et le sang, c’est toi qui l’as versé.'], c.nymeria === 'sang' ? ['M', 'Ma sœur, d’abord. Moi, ensuite. Tu ranges, bourreau ?'] : c.nymeria === 'grace' ? ['M', 'Nymeria t’a cru. Moi, je suis née de ta main. Je te connais mieux.'] : ['M', 'Viens embrasser ta fille, bourreau.'], ...(c.forge === 'sang' ? [['M', 'Une lame neuve, en plus. Pour moi ? Il ne fallait pas.']] : [])],
  morvannaMi: [['M', 'Je suis née de ta main. Je brûlerai avec elle !']],
  morvannaChoix: c => [['M', 'Vas-y. Tu l’as déjà fait une fois, et c’était plus grand que moi.']],
  morvannaGrace: c => [['V', 'Je ne savais pas que tu étais née de ça.'], ['M', 'Personne ne m’avait demandé.'], ['M', 'Je te dois un incendie. Je choisirai le moment.']],
  morvannaSang: c => [['M', 'Au moins, toi, tu finis ce que tu commences.'], [voix(c), 'Il fait froid, d’un coup.']],
  // ---- la vérité : au deuxième serment, dite par celui qui vient de tomber ou par une lanterne trouvée
  verite: c => [...(c.dernier === 'nymeria' ? [['N', 'Demande-lui son nom. À ta petite voix.']] : c.dernier === 'morvanna' ? [['M', 'Demande-lui son nom, à celle qui te souffle dans l’oreille.']] : [['', c.dernier === 'forge' ? 'Au crochet du Contremaître pendait une lanterne d’enfant.' : 'Dans la tanière, sous les os, il y avait une lanterne d’enfant.'], ['V', 'Je l’ai fabriquée, celle-là.']]), ['V', 'Ton nom.'], ['X', 'Tu m’appelais Luciole.'], ['V', 'Ma fille s’appelait Isaure. Elle avait sept ans.'], ['I', 'Elle était sur la place, papa. Ce jour-là. Le cœur de l’Ancien m’a prise avant la chute.'], ['I', 'Je suis dedans. Je tiens les bords, depuis vingt ans.'], ['V', 'J’arrive.']],
  // ---- le prisonnier du Donjon
  prisonnier: c => [['S', 'Tu en as mis, du temps, Vaelen.'], ['V', 'Mon roi est sur son trône.'], ['S', 'Mon armure est sur le trône. J’ai voulu la poser, un soir. Elle n’a pas voulu.'], ['S', c.verite ? 'Ta fille me parle, parfois, la nuit. Elle a ta façon de se taire.' : 'Le cœur l’a remplie de ce que j’avais de pire. Elle règne très bien.'], ['S', 'L’ordre de frapper l’Ancien, par contre. Celui-là, c’était moi.']],
  prisonnierGrace: c => [['V', 'Lève-toi.'], ['S', 'Tu ne me pardonnes pas.'], ['V', 'Non. Lève-toi quand même.'], ['S', 'Alors je sais où me tenir, quand ce sera l’heure.']],
  prisonnierSang: c => [['V', 'Tu es bien, là.'], ['S', 'Oui. C’est ce que je me dis aussi.'], [voix(c), 'Papa… on y va.'].map((v, i) => i && !c.verite ? 'On y va.' : v)],
  // ---- l'Armure
  roi: c => [c.donjon === 'libre' ? ['R', 'Tu as ouvert le Donjon. Il t’a demandé pardon ? Il fait ça très bien.'] : c.donjon ? ['R', 'Tu l’as vu, et tu l’as laissé en bas. Nous sommes d’accord, toi et moi.'] : ['R', 'Tout le monde vient me tuer. Personne ne demande pourquoi je reste.'], ['V', 'Rends-moi ma fille.'], ['R', graces(c) >= 3 ? 'Quatre serments, et tu en as délié la moitié à mains nues. Tu n’es plus un bourreau. Dommage. J’en avais besoin.' : graces(c) === 0 ? 'Regarde ta route. Chaque porte, tu l’as ouverte dans quelqu’un. Tu es mon meilleur travail.' : 'Si je me lève, les deux bords tombent l’un dans l’autre. Elle avec.']],
  roiMi: c => c.donjon ? [['R', 'Il n’y a personne là-dedans ! Il n’y a jamais eu personne !']] : [['R', 'Regarde. Regarde à l’intérieur. Tu as servi un manteau, Vaelen.']],
  roiFin: [['R', 'Frappe comme ce jour-là. Un seul coup, et tout s’arrête !']],
  roiMort: c => [['', 'L’armure tomba à genoux. Elle était vide.'], ['I', 'Il a dit vrai sur une chose. Il faut quelqu’un pour tenir les bords.'], ['V', 'Où es-tu ?'], ['I', 'À l’autel, au bord de la Cicatrice. Prends ton temps. Enfin… pas trop.']],
  aideMeute: [['', 'Un hurlement, au nord. Le givre mord l’Armure.']], aideNymeria: [['N', 'La marée paie ses dettes.']], aideMorvanna: [['M', 'Maintenant. J’ai choisi.']],
  // ---- les fins
  finTenir: c => [['V', 'Lâche, Luciole. Je tiens.'], ['I', 'Je ne me souviendrai pas de toi. C’est le prix.'], ['V', 'Moi, si.'], ['', 'Au matin, une femme de vingt-sept ans descendit de l’autel, une lanterne à la main. Elle ne savait pas pourquoi elle pleurait.'], ['', 'Derrière elle, un chevalier tenait le monde debout.']],
  finLacher: c => [['V', 'Tu as assez tenu.'], ['I', 'Et les autres ?'], ['V', doux(c) ? 'Ils savent s’arrêter, maintenant. Je leur ai montré.' : 'Ils se débrouilleront. Ils n’ont plus peur de nous.'], ['', 'Isaure lâcha la première. La Cicatrice se referma comme une main fatiguée.'], ['', 'Personne ne vit deux braises s’éteindre ensemble.']],
  finPartager: c => [['V', 'L’Ancien avait deux cœurs. L’un veillait pendant que l’autre dormait.'], ['I', 'Qui t’a dit ça ?'], ['V', 'Lui. Il se souvient de toi. Tu lui changeais la fin des histoires.'], ['', 'Il coupa sa braise en deux. Elle ne brûla pas moins fort.'], ['', 'Un jour elle tient, un jour il tient. Entre les deux, ils marchent.']],
  finRendre: c => [['S', 'Pousse-toi, Vaelen.'], ['V', 'Vous savez ce que ça coûte ?'], ['S', 'J’ai donné l’ordre assis. Je le paierai debout.'], ['', 'Le vieux roi posa les deux mains sur le cœur, et la petite lumière en sortit, étonnée d’avoir des jambes.'], ['I', 'Papa. T’as vieilli.'], ['V', 'Toi aussi.']],
};
// Dernières lignes : ce que chaque choix a laissé derrière lui.
export const EPILOGUE = c => [c.meute === 'grace' ? 'Au nord, la meute hurle encore, mais pour elle.' : c.meute ? 'Au nord, la neige ne garde plus aucune trace.' : 'Au nord, la meute garde toujours son serment.', c.forge === 'grace' ? 'Les Broyeurs rouillent au soleil, et des oiseaux nichent dans les cheminées.' : c.forge ? 'Les Mines creusent toujours. Personne ne leur a dit d’arrêter.' : 'Sous les Mines, le quota n’est pas atteint.', c.nymeria === 'grace' ? 'Les enfants du Domaine apprennent à nager.' : c.nymeria ? 'Plus rien ne bouge dans la lagune.' : 'La lagune se tait quand on approche.', c.morvanna === 'grace' ? 'Une fois l’an, l’Antre s’allume. On dit que c’est une fête.' : c.morvanna ? 'L’Antre est froid.' : 'Morvanna attend une visite.'].join('\n');
export const FINS = { finTenir: 'Tenir', finLacher: 'Lâcher', finPartager: 'Partager', finRendre: 'Rendre' };
// ---- lieux, en pixels de la carte peinte [px, py]
export const ECLATS = [
  { id: 'e1', p: [140, 306], t: 'J’avais deux cœurs. L’un veillait pendant que l’autre dormait.' }, { id: 'e2', p: [788, 170], t: 'La neige et la cendre se haïssent. Je me suis couché entre elles. Je n’ai rien fait d’autre. C’était beaucoup.' },
  { id: 'e3', p: [533, 582], t: 'Une enfant venait au bord du puits avec une lanterne. Elle me lisait des histoires. Quand la fin était triste, elle la changeait.' }, { id: 'e4', p: [452, 718], t: 'L’homme au heaume cornu a pleuré avant de frapper. Je ne lui en ai pas voulu. On ne demande pas son avis à une lame.' },
  { id: 'e5', p: [838, 576], t: 'Le Souverain a gardé mon sang dans son armure. Une armure pleine n’a pas besoin d’un homme.' }, { id: 'e6', p: [1162, 680], t: 'Un cœur suffit pour tenir. Il en faut deux pour vivre. Dis-le-lui.' },
];
export const LANTERNES = [
  { id: 'cercle', nom: 'Le Cercle brisé', p: [214, 200] }, { id: 'foret', nom: 'La lisière d’Ombre', p: [470, 258] }, { id: 'cote', nom: 'La côte pâle', p: [184, 470] }, { id: 'mines', nom: 'Le carreau des Mines', p: [352, 552] }, { id: 'passe', nom: 'La passe du Sud', p: [646, 556] }, { id: 'plaine', nom: 'Les Marches grises', p: [772, 276] },
  { id: 'gouffre', nom: 'Le bord du Gouffre', p: [692, 440] }, { id: 'antre', nom: 'Le seuil de l’Antre', p: [728, 632] }, { id: 'est', nom: 'La rive morte', p: [968, 396] }, { id: 'autel', nom: 'L’Autel de l’Ancien', p: [1122, 528] }, { id: 'digue', nom: 'La digue noyée', p: [1153, 500] }, { id: 'donjon', nom: 'Le guet du Donjon', p: [1140, 606] }, { id: 'citadelle', nom: 'Le parvis du Souverain', p: [1018, 296] },
];
export const LIEUX = { nivharden: ['Terres de Nivharden', 'Là où la neige garde les serments'], foret: ['Les Forêts d’Ombre', 'La meute y a la parole'], mines: ['Les Mines de Vorakh', 'Le quota n’est pas atteint'], plaine: ['Les Marches grises', 'Entre la neige et la cendre'], cicatrice: ['La Cicatrice des Anciens', 'Un seul coup, vingt ans plus tôt'], antre: ['Antre de Morvanna', 'Ce que le sang a fait'], domaine: ['Domaine de Nymeria', 'Rien ne sort de l’eau'], donjon: ['Donjon du Souverain', 'Quelqu’un y dort mal'], citadelle: ['La Citadelle du Souverain', 'Le trône est occupé'] };
// ---- objectifs offerts : [texte, px, py]
export const PISTES = c => { const L = []; if (!c.meute) L.push(['meute', 'La meute d’Ombre', 552, 108]); if (!c.forge) L.push(['forge', 'Le Contremaître des Mines', 445, 472]); if (!c.nymeria) L.push(['nymeria', 'Nymeria, sur la digue', 1200, 468]); if (!c.morvanna) L.push(['morvanna', 'Morvanna, dans son Antre', 775, 672]); return L; };
export const CHOIX = {
  meute: ['Le Chasseur est à terre', ['grace', 'Couper le serment', 'La meute ne t’attaquera plus.'], ['sang', 'L’achever', 'Ta lame prend le froid : tes coups brisent mieux l’équilibre.']],
  forge: ['La forge attend un ordre', ['grace', 'Tout éteindre', 'Les Broyeurs s’arrêtent. Plus rien ne creuse.'], ['sang', 'Reforger ta lame', 'Tes coups font plus de dégâts. Les Mines continuent.']],
  nymeria: ['Nymeria ne se défend plus', ['grace', 'L’épargner', 'Elle garde l’eau, et te doit une marée.'], ['sang', 'L’achever', 'Sa vie passe dans ta braise : tu encaisses mieux.']],
  morvanna: ['Morvanna attend le coup', ['grace', 'L’épargner', 'Elle te doit un incendie.'], ['sang', 'L’achever', 'Ta braise se remplit plus vite.']],
  donjon: ['Le vrai Souverain est à genoux', ['libre', 'Ouvrir la cellule', 'Il saura où se tenir quand ce sera l’heure.'], ['laisse', 'Le laisser là', 'Il a donné l’ordre. Qu’il l’écoute.']],
};
