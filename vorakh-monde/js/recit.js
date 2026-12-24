// La dette de cendre. V : Vaelen, X : la Voix, N : Nymeria, M : Morvanna, R : le Roi doré, C : les sectaires, A : l'Ancien.
export const QUI = { V: ['Vaelen', '#ffb27a'], X: ['La Voix', '#a8e4f2'], I: ['Isaure', '#a8e4f2'], N: ['Nymeria', '#5fd6e0'], M: ['Morvanna', '#ff7a45'], R: ['Le Roi doré', '#f2cd74'], C: ['Un sectaire', '#d89a78'], A: ['L’Ancien', '#d8d2c0'], '': ['', '#e6e0d3'] };
export const RECIT = {
  ouverture: [['', 'Un mort n’a pas froid. Vaelen avait froid.'], ['X', 'Debout. S’il te plaît.'], ['V', 'Qui parle ?'], ['X', 'Quelqu’un qui n’a plus que toi. J’ai soufflé sur ta braise. Elle tiendra jusqu’à l’aube.'], ['X', 'Trouve le Roi doré. Reprends-lui ce qu’il garde.'], ['V', 'Je l’ai servi.'], ['X', 'Je sais.']],
  noyes: [['X', 'Ils ne t’en veulent pas. Ils ont soif, c’est tout.']],
  leviathan: [['V', 'Ces os. Qu’est-ce que c’était ?'], ['X', 'Le dernier des Anciens. Il dormait sous les deux royaumes. Il les tenait ensemble.'], ['V', 'Qui l’a tué ?'], ['X', 'Avance. Tu prends l’eau.']],
  nymeria: [['N', 'Bourreau. Je reconnais la lame avant l’homme.'], ['V', 'Laisse-moi passer.'], ['N', 'C’est ce que tu avais dit la première fois.']],
  nymeriaMi: [['N', 'Vingt ans que je mords cette plaie pour qu’elle se taise !']],
  nymeriaMort: [['N', 'Qui la tiendra, maintenant ?'], ['V', 'Tenir quoi ?'], ['X', 'Ne l’écoute pas.'], ['V', 'Tu as hésité.']],
  cicatrice: [['V', 'Je connais cet endroit. Il n’y avait pas de pont.'], ['X', 'Il y avait une ville.'], ['V', 'Le Roi a dit : frappe l’Ancien, et la guerre s’arrête. J’ai frappé.'], ['X', 'Un seul coup. Et la guerre s’est arrêtée. Il ne restait personne pour la faire.']],
  carriere: [['C', 'Gloire au Coup ! Gloire au bras qui ouvrit la terre !'], ['V', 'Ils me prient.'], ['X', 'Ils prient le feu qui les nourrit. C’est pire.']],
  passerelle: [['X', 'La passerelle est tenue de l’autre côté. Fais le tour du puits, par le sud.']],
  morvanna: [['M', 'Le sang de l’Ancien m’a faite. Et le sang, c’est toi qui l’as versé.'], ['M', 'Viens embrasser ta fille, bourreau.']],
  morvannaMi: [['M', 'Je suis née de ta main. Je brûlerai avec elle !']],
  morvannaMort: [['M', 'Demande-lui son nom. À ta petite voix.'], ['V', 'Ton nom.'], ['X', 'Tu m’appelais Luciole.'], ['V', 'Ma fille s’appelait Isaure. Elle avait une lanterne. Elle avait sept ans.'], ['I', 'Elle était sur la place, papa. Ce jour-là.'], ['I', 'Le cœur de l’Ancien m’a prise avant la lave. Je suis dedans. Je tiens les bords, depuis vingt ans.'], ['V', 'J’arrive.']],
  roi: [['R', 'Tout le monde vient me tuer. Personne ne demande pourquoi je reste.'], ['V', 'Rends-moi ma fille.'], ['R', 'Regarde derrière moi. Ce n’est pas un trône, Vaelen. C’est un bouchon.'], ['R', 'Si je pars, les deux mondes tombent l’un dans l’autre.']],
  roiMi: [['R', 'Elle t’a réveillé pour que tu me remplaces ! Elle te l’a dit, ça ?']],
  roiFin: [['R', 'Frappe comme ce jour-là. Un seul coup, et tout s’arrête !']],
  roiMort: [['R', 'Elle pèse moins, la couronne, quand on la pose.'], ['V', 'C’est vrai, ce qu’il a dit ?'], ['I', 'Oui.'], ['I', 'Je ne te l’ai pas dit parce que tu aurais dit oui.']],
  finTenir: [['V', 'Lâche, Luciole. Je tiens.'], ['I', 'Je ne me souviendrai pas de toi. C’est le prix.'], ['V', 'Moi, si.'], ['', 'Au matin, une femme de vingt-sept ans sortit de la forge, une lanterne à la main. Elle ne savait pas pourquoi elle pleurait.'], ['', 'Derrière elle, un chevalier tenait le monde debout.']],
  finLacher: [['V', 'Tu as assez tenu.'], ['I', 'Et les autres ?'], ['V', 'La mer éteindra le feu. Le feu réchauffera la mer. Ils se débrouilleront.'], ['', 'Isaure lâcha la première. L’eau entra dans la lave, et la vapeur monta si haut qu’il plut sur la Carrière.'], ['', 'C’était la première pluie depuis vingt ans. Personne ne vit deux braises s’éteindre ensemble.']],
  finPartager: [['V', 'L’Ancien avait deux cœurs. L’un veillait pendant que l’autre dormait.'], ['I', 'Qui t’a dit ça ?'], ['V', 'Lui. Il se souvient de toi. Tu lui changeais la fin des histoires.'], ['', 'Il coupa sa braise en deux. Elle ne brûla pas moins fort.'], ['', 'Un jour elle tient, un jour il tient. Entre les deux, ils marchent.']],
};
export const ECLATS = [
  { x: -230, z: -46, y: 15, t: 'J’avais deux cœurs. L’un veillait pendant que l’autre dormait.' },
  { x: -120, z: 52, y: 14, t: 'L’eau et le feu se haïssent. Je me suis couché entre eux. Je n’ai rien fait d’autre. C’était beaucoup.' },
  { x: -90, z: 19.5, y: 1.2, t: 'Une enfant venait sur le quai avec une lanterne. Elle me lisait des histoires. Quand la fin était triste, elle la changeait.' },
  { x: 62, z: 29, y: -7.4, t: 'L’homme au heaume cornu a pleuré avant de frapper. Je ne lui en ai pas voulu. On ne demande pas son avis à une lame.' },
  { x: 186, z: -63, y: 31, t: 'Le roi a bu mon sang pour pouvoir tenir la plaie. L’or, c’est ce qui arrive aux hommes qui ne lâchent pas.' },
  { x: 235, z: 18, y: 10, t: 'Un cœur suffit pour tenir. Il en faut deux pour vivre. Dis-le-lui.' },
];
export const LANTERNES = [
  { id: 'nef', nom: 'La nef noyée', x: -219, z: -37, y: 15 }, { id: 'ouest', nom: 'La rive des Os', x: -203, z: 8, y: 9.4 }, { id: 'est', nom: 'Le parvis de la Cicatrice', x: -58, z: 4, y: 9 }, { id: 'quais', nom: 'Les égouts de cristal', x: -98, z: 50.5, y: 1.3 },
  { id: 'forge', nom: 'La forge-cathédrale', x: 36, z: 3.5, y: 10 }, { id: 'sud', nom: 'La rive du Puits', x: 156, z: 51.5, y: 10 }, { id: 'chateau', nom: 'Le château de Sang', x: 178, z: -62, y: 31 }, { id: 'fort', nom: 'Le fort des Convois', x: 226, z: 16, y: 10 },
];
export const ZONES = [[-300, -34, 'L’Ossuaire des Abysses', 'Les égouts de cristal'], [-34, 34, 'La Cicatrice des Anciens', 'Là où deux mondes se tiennent la main'], [34, 400, 'La Carrière de Sang', 'La forge où l’on prie le Coup']];
export const BUTS = { pont: ['Traverse le grand pont', -104, 0], est: ['Franchis la porte de la Cicatrice', -46, 0], carriere: ['Gagne la Carrière de Sang', 62, 3], puits: ['Contourne le puits et rejoins le plateau', 143, 5], roi: ['Retourne à la forge-cathédrale', 50, 2], fin: ['Approche du cœur', 50, -18] };
