// Ce qui se passe quand on se pose : chaque planète a son propre déroulé, et il ne ressemble à aucun autre.
// Sur beaucoup de mondes le calme et la guerre se partagent le même paysage : la guerre tombe pendant la promenade
// (« invasion ») ou bien elle est déjà là et on la chasse (guerre: true, puis « retour »). Quelques mondes restent paisibles.
import * as THREE from '../../lib/three.module.min.js';
import { TACHES_PLUS, borneDe, poserObj, oter, halo, haut, plat } from './taches_plus.js';
import { Coque, braise, matieresDedans, al } from '../forge.js';
import * as son from '../son.js';
const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z), vifs = (I, T) => I.tous.filter(e => e.vie > 0 && e.tache === T).length;
// les vagues ennemies se suivent : la prochaine arrive quand la précédente faiblit
function vagues(I, T, dt, ordre) { T.k ??= 0; T.att = (T.att ?? 2.2) - dt; if (T.k < T.n.length && T.att <= 0 && (vifs(I, T) < 3 && !I.attend(T) || T.att < -26)) { T.att = 5; I.vague(T.camp, Math.max(3, Math.round(T.n[T.k++] * (I.petit ? .75 : 1))), ordre, T, T.z); } return T.k >= T.n.length && !vifs(I, T) && !I.attend(T); }
const chute = I => { if (I.mort || I.etat !== 'jeu') return; I.vie = 0; I.mort = 1.6; };
// ce qu'on protège ou qu'on ramasse
const OBJETS = {
  oeuf: g => { const m = new THREE.Mesh(new THREE.SphereGeometry(1.1, 32, 24), new THREE.MeshStandardMaterial({ color: 0xe8d6b4, roughness: .45 })), l = new Coque(1); m.scale.set(1, 1.35, 1); m.position.y = 1.35; m.castShadow = true; const n = new Coque(1.4); for (let i = 0; i < 16; i++) { const a = i * .3927; n.capsule(Math.cos(a) * 1.35, .22 + (i % 3) * .12, Math.sin(a) * 1.35, .1, 1.3, .7, i % 2 ? 'x' : 'z', 8); } l.tore(0, 1.35, 0, 1.12, .03, 1, { rx: Math.PI / 2 }, Math.PI * 2, 32); g.add(m, n.finir(matieresDedans().meuble), l.finir(braise(0xffc060, 1.6))); },
  lampe: g => { const s = new Coque(1.4), l = new Coque(1); s.tube(0, .15, 0, .9, .7, .3, 24, 1, 'y'); s.tube(0, 1.6, 0, .14, .2, 3, 14, 1.2, 'y'); s.tube(0, 3.9, 0, .1, .7, .3, 20, 1.2, 'y'); l.geo(new THREE.SphereGeometry(.46, 20, 14), 0, 3.35, 0, 1); g.add(s.finir(matieresDedans().meuble), l.finir(braise(0xffd080, 3))); },
  coquille: g => { const p = Array.from({ length: 26 }, (_, i) => { const u = i / 25; return new THREE.Vector2(.02 + .34 * Math.sin(u * 2.6) * (1 + .12 * Math.sin(u * 40)), u * .8); }), m = new THREE.Mesh(new THREE.LatheGeometry(p, 24), new THREE.MeshStandardMaterial({ color: 0xffe0d4, roughness: .25, side: THREE.DoubleSide })); m.rotation.z = 1.1; m.position.y = .3; g.add(m); },
  lumiere: g => { const m = new THREE.Mesh(new THREE.IcosahedronGeometry(.26, 3), braise(0xbfe8ff, 3)); m.position.y = 1.1; g.add(m); g.userData.vole = true; },
  boite: g => { const s = new Coque(1.4), l = new Coque(1); s.boite(0, .32, 0, 1, .6, .6, 1.2); s.capsule(0, .72, 0, .05, .5, 1, 'x', 8); l.boite(0, .34, .31, .5, .1, .04, 1); g.add(s.finir(matieresDedans().meuble), l.finir(braise(0xff8030, 2.4))); },
};
const objet = (I, T, quoi, p) => { const g = new THREE.Group(); OBJETS[quoi](g); return poserObj(I, T, g, p); };
Object.assign(TACHES_PLUS, {
  // marcher jusqu'au beau point de vue et regarder
  regard: { debut(I, T) { T.b = V(I.belv.x, 0, I.belv.z); }, pas(I, T) { if (I.admire) return { txt: '' }; if (T.vu) return 'fini'; return { txt: T.txt || I.lieu.but, but: haut(T.b), act: plat(T.b, I.p) < 5 ? ['Regarder', () => { I.admire = { t: 0 }; T.vu = true; I.gagner(600); if (T.vue) I.parler(T.vue, false); }] : null }; } },
  // le ciel noircit, les bêtes s'enfuient, les navettes tombent
  invasion: { debut(I, T) { I.guerre(true); I.titrer(T.titre || 'Ils arrivent', '', 2.6); }, pas(I, T, dt) { return vagues(I, T, dt, { joueur: true }) ? 'fini' : { txt: T.txt || 'Repousser l\'attaque' }; } },
  // la fumée s'en va, les bêtes reviennent
  retour: { debut(I, T) { I.guerre(false); I.titrer(T.titre || 'Le calme revient', '', 3); I.gagner(800); T.q = 4.5; }, pas(I, T, dt) { return (T.q -= dt) <= 0 ? 'fini' : { txt: '' }; } },
  repartir: { pas(I, T, dt) { T.q = (T.q || 0) + dt; return { txt: 'Repartir quand tu veux', act: T.q > 2.5 ? ['Décoller', () => I.partir()] : null }; } },
  // quelque chose de fragile, et tout le monde lui tire dessus
  proteger: { fin(I, T) { I.murs = I.murs.filter(m => m !== T.mur); }, debut(I, T) { const c = I.centres[T.z]; T.p = (I.pres(c.x - 6, c.z - 3, 6) || c).clone(); T.v = 1; objet(I, T, T.quoi, T.p); I.murs.push(T.mur = { x0: T.p.x - .8, x1: T.p.x + .8, z0: T.p.z - .8, z1: T.p.z + .8, h: 2.6 }); I.guerre(true); I.titrer(T.titre || 'Protège-le', '', 2.4); },
    pas(I, T, dt) { const n = I.tous.filter(e => e.vie > 0 && plat(e.p, T.p) < 9).length; if (n && !I.mort) { T.v -= dt * .011 * Math.min(4, n); if (Math.random() < dt * 4) I.gerbe(T.p.clone().setY(1.2), 4, .6); } if (T.v <= 0) { T.v = .6; chute(I); } if (vagues(I, T, dt, { x: T.p.x, z: T.p.z, r: 5 })) return 'fini'; return { txt: `${T.txt} ${Math.ceil(T.v * 100)} %`, but: plat(T.p, I.p) > 14 ? haut(T.p) : null, rouge: n > 0 }; } },
  // des choses éparpillées dans le paysage
  ramasser: { debut(I, T) { T.l = []; for (let k = 0; k < T.nb; k++) { const c = I.centres[1 + k % 4], q = I.pres(c.x + al(24, -24), c.z + al(13, -13), 9) || c, g = objet(I, T, T.quoi, q); g.add(Object.assign(halo(.3, 3.4, 0xffe0a0, .12))); g.children[g.children.length - 1].position.y = 2.2; g.rotation.y = al(6); T.l.push({ p: V(q.x, 0, q.z), g }); } },
    pas(I, T) { for (const q of T.l) if (q.g.userData.vole) q.g.children[0].position.y = 1.1 + .25 * Math.sin(I.t * 1.6 + q.p.x); const q = T.l.reduce((m, a) => !m || plat(a.p, I.p) < plat(m.p, I.p) ? a : m, null); if (!q) return 'fini'; if (plat(q.p, I.p) < 1.9 && !I.mort) { T.l.splice(T.l.indexOf(q), 1); oter(q.g); son.jouer('etincelle', .5); I.gagner(120); } return { txt: `${T.txt} : ${T.l.length}`, but: haut(q.p) }; } },
  // le sol tremble : il faut être là-bas avant la fin du compte
  courir: { debut(I, T) { T.q = T.s; I.titrer(T.titre || 'Cours', '', 2); son.jouer('alarme'); }, pas(I, T, dt) { if (I.mort) { T.q = T.s; return { txt: T.txt }; } T.q -= dt; I.sec = Math.max(I.sec, .16 + .3 * (1 - T.q / T.s)); T.b = (T.b || 0) - dt; if (T.b <= 0) { T.b = 1.1; I.terreAuCiel(V(I.p.x + al(16, -16), 0, I.p.z + al(16, 5))); son.jouer('explosion', .3, I.p); } if (I.zi === T.z) return 'fini'; if (T.q <= 0) chute(I); return { txt: `${T.txt} ${Math.max(0, Math.ceil(T.q))} s`, but: haut(I.centres[T.z]), rouge: T.q < 8 }; } },
});

const av = (t, ...voix) => ({ ...t, voix });
const R = (...voix) => ({ t: 'retour', voix }), F = { t: 'repartir' }, regard = (voix, vue) => ({ t: 'regard', voix, vue });
const chasser = (z, n, txt) => ({ t: 'nettoyer', z, n, txt }), feux = (z, txt, act, enCours, s = 3) => ({ t: 'activer', z, n: 0, renfort: 0, txt, act, enCours, s });
const bete = (b, nom, txt, z = 3) => ({ t: 'chef', z, n: -1, seul: true, bete: b, nom, txt });
const canon = z => ({ t: 'activer', z, n: 4, act: 'Piéger le canon', enCours: 'Charge', txt: 'Canons à détruire', s: 5, renfort: 4, boum: true });
// toujours : jamais de guerre ici. guerre : on arrive en pleine bataille. Sinon, tout commence dans le calme.
export const SCRIPTS = {
  // ---- la guerre arrive pendant le calme
  Sahel: { taches: [av({ t: 'rejoindre', z: 2, txt: 'Suivre les traces' }, 'y1a'), av({ t: 'proteger', z: 2, quoi: 'oeuf', n: [5, 5, 6], txt: 'Protéger l\'œuf', titre: 'Des braconniers' }, 'y1c'), R('y1e'), regard(), F] },
  Océane: { taches: [regard(['y2a']), { t: 'invasion', n: [5, 6, 7], titre: 'Le ciel se ferme' }, R('y2c'), F] },
  Boréale: { taches: [av(feux([1, 2, 3], 'Allumer les feux', 'Allumer', 'Feu'), 'y3a'), { t: 'invasion', n: [6] , titre: 'Les feux les ont attirés' }, { t: 'tenir', z: 3, s: 35, n: 5, pause: 11, txt: 'Garder le dernier feu' }, R('y3c'), regard(), F] },
  Méduse: { taches: [av({ t: 'ramasser', quoi: 'lumiere', nb: 5, txt: 'Lumières perdues' }, 'y4a'), av({ t: 'invasion', n: [4, 5], titre: 'Voleurs de lumière' }, 'y4c'), { t: 'traquer', z: 4, txt: 'Rattraper le voleur' }, R(), regard(), F] },
  Mousse: { taches: [av({ t: 'rejoindre', z: 3, txt: 'Entrer sous les arbres' }, 'y5a'), { t: 'eveil', titre: 'Quelque chose bouge' }, av(bete('tisseuse', 'La Tisseuse des bois', 'Vaincre la Tisseuse'), 'y5c'), R(), regard(), F] },
  Prisme: { taches: [av({ t: 'suite', z: 2, txt: 'Faire sonner les cristaux' }, 'y6a'), { t: 'eveil', titre: 'Le cristal s\'ouvre' }, bete('fantome', 'Le Reflet', 'Briser le Reflet', 4), R('y6c'), regard(), F] },
  Perle: { taches: [av({ t: 'porter', de: 1, z: 3, renfort: 0, txt: 'Prendre la lanterne', txt2: 'Porter la lanterne au refuge' }, 'y7a'), av({ t: 'proteger', z: 3, quoi: 'lampe', n: [5, 6], txt: 'Protéger la lanterne', titre: 'Ils ont vu la lumière' }, 'y7c'), R(), F] },
  Marche: { taches: [av({ t: 'rejoindre', z: 1, txt: 'Rattraper le troupeau' }, 'y8a'), { t: 'eveil', titre: 'Embuscade' }, { t: 'escorter', z: 4, n: 4, pause: 14, txt: 'Accompagner la bergère' }, R('y8c'), regard(), F] },
  'Petit Sahel': { taches: [av({ t: 'ramasser', quoi: 'boite', nb: 4, txt: 'Colis tombés' }, 'y9a'), av({ t: 'courir', z: 4, s: 34, txt: 'Atteindre les rochers', titre: 'Le sol s\'ouvre' }, 'y9c'), { t: 'invasion', n: [5, 6], titre: 'Ils attendaient là' }, R(), F] },
  // ---- on arrive en pleine guerre, et l'on rend la planète à ses habitants
  Verrière: { guerre: true, taches: [av(chasser(1, 6, 'Traverser la neige'), 'y10a'), { t: 'liberer', z: [2, 3], txt: 'Libérer les nôtres' }, R('y10c'), regard(), F] },
  Dernière: { guerre: true, taches: [av({ t: 'tenir', z: 1, s: 35, n: 5, pause: 11, txt: 'Tenir la rive' }, 'y11a'), { t: 'proteger', z: 3, quoi: 'lampe', n: [6, 6], txt: 'Protéger le phare', titre: 'Le phare' }, R('y11c'), regard(), F] },
  Safran: { guerre: true, taches: [av(chasser([1, 2], 5, 'Reprendre la vallée'), 'y12a'), { t: 'traquer', z: 4, txt: 'Rattraper le capitaine' }, R('y12c'), regard(), F] },
  Lichen: { guerre: true, taches: [av({ t: 'air', z: 3, titre: 'L\'air est mauvais', travail: 'Pompe', act: 'Relancer la pompe', txt: 'Relancer la pompe', duree: 34 }, 'y13a'), chasser(4, 7, 'Chasser les empoisonneurs'), R('y13c'), regard(), F] },
  Améthyste: { guerre: true, taches: [av({ t: 'prendre', z: [1, 3], n: 6, txt: 'Reprendre les deux rives' }, 'y14a'), bete('bourreau', 'Le Tailleur', 'Vaincre le Tailleur', 4), R('y14c'), regard(), F] },
  Nacre: { guerre: true, taches: [av({ t: 'activer', z: [1, 2, 3], n: 4, renfort: 0, act: 'Éteindre', enCours: 'Coupure', txt: 'Machines à éteindre', s: 4 }, 'y15a'), { t: 'invasion', n: [7], titre: 'Dernière charge' }, R('y15c'), regard(), F] },
  // ---- toujours calmes : on souffle
  Thalassa: { toujours: true, taches: [av({ t: 'ramasser', quoi: 'coquille', nb: 5, txt: 'Coquillages pour Nour' }, 'y16a'), regard(['y16c']), F] },
  Ambre: { toujours: true, taches: [av({ t: 'suite', z: 2, renfort: 0, txt: 'Faire chanter l\'ambre' }, 'y17a'), regard(['y17c']), F] },
  Linceul: { toujours: true, taches: [av(feux([1, 2, 3, 4], 'Lanternes à allumer', 'Allumer', 'Lanterne'), 'y18a'), regard(['y18c']), F] },
  Frérot: { toujours: true, taches: [av({ t: 'porter', de: 1, z: 3, renfort: 0, txt: 'Prendre la jeune pousse', txt2: 'La planter au bosquet', travail: 'Plantation', act: 'Planter' }, 'y19a'), regard(['y19c']), F] },
  Écorce: { toujours: true, taches: [regard(['y20a']), F] },
  // ---- les mondes de guerre : le champ de bataille se tait quand on a gagné
  Fournaise: { canons: [1, 3], taches: [av(canon([1, 3]), 'y21a'), { t: 'courir', z: 0, s: 40, txt: 'Fuir la coulée', titre: 'La lave monte' }, R(), F] },
  Brasille: { canons: [], taches: [av({ t: 'porter', de: 1, z: 4, renfort: 6, txt: 'Prendre la bombe', txt2: 'Porter la bombe au fort', act: 'Poser la bombe', travail: 'Amorce' }, 'y22a'), { t: 'invasion', n: [7, 7], titre: 'Le fort se réveille' }, R(), F] },
  Grenat: { canons: [], taches: [av({ t: 'liberer', z: [2, 4], txt: 'Libérer les mineurs' }, 'y23a'), { t: 'tenir', z: 2, s: 40, n: 6, pause: 11, txt: 'Couvrir leur fuite' }, R(), F] },
  Scorie: { canons: [], taches: [av(chasser(2, 7, 'Vider les tranchées'), 'y24a'), bete('limier', 'Le Vieux Limier', 'Abattre le Vieux Limier', 4), R(), F] },
  Cendrillon: { canons: [], taches: [av({ t: 'ramasser', quoi: 'boite', nb: 5, txt: 'Boîtes noires' }, 'y25a'), { t: 'invasion', n: [6, 6], titre: 'Pilleurs' }, R(), F] },
  Karn: { canons: [2], taches: [av({ t: 'prendre', z: [1, 2], n: 7, txt: 'Prendre les tranchées' }, 'y26a'), canon(2), bete('bourreau', 'Le Champion de Karn', 'Vaincre le Champion', 4), R(), F] },
  'Le Gardien': { canons: [], taches: [av({ t: 'suite', z: 3, renfort: 5, txt: 'Trouver le code du fort' }, 'y27a'), { t: 'chef', z: 4, n: 4, nom: 'Le portier', txt: 'Vaincre le portier' }, R(), F] },
  Lisière: { canons: [], taches: [av({ t: 'tenir', z: 1, s: 30, n: 6, pause: 10, txt: 'Tenir la lisière' }, 'y28a'), { t: 'escorter', z: 4, n: 4, pause: 15, txt: 'Accompagner l\'éclaireuse' }, R(), F] },
};
TACHES_PLUS.eveil = { debut(I, T) { I.guerre(true); I.titrer(T.titre, '', 2.4); T.q = 2.5; }, pas(I, T, dt) { return (T.q -= dt) <= 0 ? 'fini' : { txt: '' }; } };
// ce qui attend sur cette planète ; déjà venu et reparti vainqueur, on la retrouve en paix une fois sur deux
const GUERRE = [1, 6, 8];
export function scenario(p, visites = 0) {
  const s = SCRIPTS[p.nom], paix = s ? !s.canons : !GUERRE.includes(p.type);
  if (!s || visites % 2 && !s.toujours) return paix ? { sol: { paix: true, canons: [] }, escouade: 0, taches: [{ t: 'balade', z: 0 }] } : { sol: { canons: [1 + Math.floor(Math.random() * 3)] }, taches: [{ t: 'flaner', z: 0 }] };
  return { sol: paix ? { paix: true, mixte: !s.toujours, guerre: !!s.guerre, canons: [] } : { canons: s.canons }, ...(s.toujours ? { escouade: 0 } : {}), taches: s.taches.map(t => ({ ...t })) };
}
