// D'autres façons de traverser un vaisseau : passer sans être vu, rallumer dans le noir, courir d'une bouche d'air à l'autre,
// composer un code, porter une charge, libérer des prisonniers, rattraper un officier qui s'enfuit.
import * as THREE from '../../lib/three.module.min.js';
import { Coque, braise, matieresDedans } from '../forge.js';
import { personnage, animer } from '../personnage.js';
import * as son from '../son.js';
const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z); export const haut = p => V(p.x, 1.8, p.z), plat = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
export const halo = (r, h, c, o = .16) => new THREE.Mesh(new THREE.CylinderGeometry(r, r, h, 18, 1, true), new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(2.2), transparent: true, opacity: o, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide }));
const COUL = [['rouge', 0xff3020], ['vert', 0x30ff60], ['bleu', 0x3080ff], ['jaune', 0xffc020]];
export const poserObj = (I, T, g, p) => { g.position.set(p.x, 0, p.z); I.scene.add(g); (T.objs ??= []).push(g); return g; };
export const oter = g => { g.removeFromParent(); g.traverse(m => m.geometry && !m.userData.garde && m.geometry.dispose()); };
const vider = T => { (T.objs || []).forEach(oter); T.objs = []; };
// une borne : socle, écran de couleur, colonne de lumière
export const borneDe = c => { const g = new THREE.Group(), s = new Coque(1.4), l = new Coque(1); s.tube(0, .5, 0, .46, .32, 1, 10, 1.2, 'y'); s.boite(0, 1.08, 0, .86, .12, .66, 1.4); l.boite(0, 1.16, 0, .62, .05, .42, 1); l.tore(0, .1, 0, .5, .04, 1, { rx: Math.PI / 2 }, Math.PI * 2, 24); g.add(s.finir(matieresDedans().meuble), l.finir(braise(c, 2.2)), Object.assign(halo(.4, 4.6, c))); g.children[2].position.y = 3.3; return g; };
const pile = () => { const g = new THREE.Group(), s = new Coque(1.4), l = new Coque(1); for (const y of [-.24, 0, .24]) s.tube(0, y, 0, .15, .15, .08, 16, 1.3, 'y'); s.capsule(.2, 0, 0, .025, .4, 1, 'y', 8); l.tube(0, 0, 0, .11, .11, .42, 16, 1, 'y'); g.add(s.finir(matieresDedans().meuble), l.finir(braise(0x50d0ff, 2.6))); return g; };
// ce qui demande de rester là quelques secondes ; vrai quand c'est fini
const garder = (I, T, p, dt, s, dire, geste) => { const d = plat(I.p, p); if (T.fait > 0) { if (d > 6 || I.mort) { T.fait = 0; return {}; } T.fait += dt; if (T.fait >= s) { T.fait = 0; son.jouer('etincelle', .6); I.gagner(150); return { fini: true }; } return { txt: `${dire} ${Math.min(99, Math.round(T.fait / s * 100))} %` }; } return d < 2.6 ? { act: [geste, () => { T.fait = .01; son.jouer('clic'); }] } : {}; };
const appeler = (I, T, n) => !n || I.paix ? [] : I.vague(T.camp, I.petit ? Math.min(n, 3) : n, { joueur: true }, null);

export function eteindre(I, k) { // k : 1 plein jour, 0 noir complet
  const B = I.jourN ??= { h: I.scene.children.find(o => o.isHemisphereLight), e: I.scene.environmentIntensity, o: I.ombre.intensity }; B.hi ??= B.h.intensity;
  I.penombre = .04 + .96 * k; B.h.intensity = B.hi * (.12 + .88 * k); I.scene.environmentIntensity = B.e * (.16 + .84 * k); I.ombre.intensity = B.o * (.06 + .94 * k); I.torche = k < .7; I.loinVu = k < .7 ? 15 : undefined; I.zones.forEach(z => { if (z.blM) z.blM.visible = k > .5; });
}

export const TACHES_PLUS = {
  // atteindre une salle sans se faire voir ; repéré, on finit en courant
  discret: { pas(I, T) {
    if (!T.vu && !I.mort && I.tous.some(e => e.vie > 0 && e.eveil && !e.boss)) { T.vu = true; son.jouer('alarme'); I.sec = .6; I.titrer('Repéré', '', 1.8); appeler(I, T, T.renfort ?? 5); }
    if (I.zi === T.z) { if (!T.vu) { I.titrer('Personne ne t\'a vu', '', 2); I.gagner(500); } return 'fini'; }
    return { txt: T.vu ? T.txt2 || 'Fonce' : T.txt || 'Passer sans être vu', but: haut(I.centres[T.z]) }; } },
  // plus de lumière : il faut remonter les disjoncteurs, salle après salle
  noir: { debut(I, T) { T.k = 1; T.cible = 0; T.nb = T.reste.length; son.jouer('surchauffe', .5); I.sec = .5; for (const i of T.reste) poserObj(I, T, borneDe(0xffa030), I.centres[i]); },
    pas(I, T, dt) { if (T.k !== T.cible) { T.k += Math.sign(T.cible - T.k) * Math.min(Math.abs(T.cible - T.k), dt * 1.6); eteindre(I, T.k); }
      if (!T.reste.length) return T.k >= 1 ? 'fini' : { txt: 'Le courant revient' };
      const p = I.centres[T.reste[0]], a = garder(I, T, p, dt, T.s || 4, 'Courant', 'Rallumer'); if (a.fini) { oter(T.objs.shift()); T.reste.shift(); T.cible = T.reste.length ? .3 * (1 - T.reste.length / T.nb) : 1; son.jouer('soleil', .4); appeler(I, T, T.renfort ?? 4); }
      return { txt: a.txt || (T.txt || 'Rallumer') + (T.reste.length > 1 ? ` : ${T.reste.length}` : ''), but: a.txt ? null : haut(p), act: a.act }; },
    fin(I) { eteindre(I, 1); } },
  // la coque est percée : l'air baisse, chaque bouche d'air le rend ; il faut fermer la brèche
  air: { debut(I, T) { I.air = 1; T.bouches = []; I.zones.forEach((z, i) => { if (z.t === 'couloir' || i === T.z) return; const c = I.centres[i], q = I.pres(c.x + 2.4, c.z + 2.4, 4) || c; T.bouches.push({ x: q.x, z: q.z, i }); poserObj(I, T, borneDe(0x40e0ff), q); }); poserObj(I, T, borneDe(0xff5030), I.centres[T.z]); son.jouer('alarme'); I.titrer(T.titre || 'Coque percée', 'Respire aux bornes bleues', 3); },
    pas(I, T, dt) { const J = I.p; if (I.mort) { I.air = 1; return { txt: T.titre || 'Coque percée' }; } const b = T.bouches.reduce((a, q) => { const d = plat(q, J) + 30 * I.dist[I.zi][q.i]; return d < a.d ? { d, q } : a; }, { d: 1e9 }).q, pres = b && plat(b, J) < 3;
      if (pres) { if (I.air < .95) { T.sou = (T.sou || 0) - dt; if (T.sou <= 0) { T.sou = .5; son.jouer('porte', .3); } } I.air = Math.min(1, I.air + dt * .8); } else I.air = Math.max(0, I.air - dt / (T.duree || 26)); if (I.air < .25 && !pres) { T.bip = (T.bip || 0) - dt; if (T.bip <= 0) { T.bip = .8; son.jouer('bip', .7); } }
      if (I.air <= 0) { I.vie -= dt * .16; I.mal = Math.max(I.mal || 0, .5); if (I.vie <= 0) { I.vie = 0; I.mort = 1.6; } } if (Math.random() < dt * 9) I.gerbe(J.clone().add(V((Math.random() - .5) * 7, .5 + Math.random() * 2, (Math.random() - .5) * 7)), 1, .4);
      const p = I.centres[T.z], a = garder(I, T, p, dt, T.s || 5, T.travail || 'Soudure', T.act || 'Fermer la brèche'), pc = Math.round(I.air * 100); if (a.fini) return 'fini';
      const manque = I.air < .4 && !pres && b, attend = pres && I.air < .9; return { txt: a.txt || `${manque || attend ? 'Respire' : T.txt || 'Fermer la brèche'} · air ${pc} %`, but: a.txt || attend ? null : haut(manque ? b : p), act: a.act, rouge: manque }; },
    fin(I) { I.air = undefined; } },
  // un code de couleurs à composer, une borne après l'autre
  suite: { debut(I, T) { const z = I.zones[T.z], c = I.centres[T.z], a = (z.x1 - z.x0) * .25, b = (z.z1 - z.z0) * .25; T.b = [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([x, w], i) => { const q = I.pres(c.x + x * a, c.z + w * b, 5) || c; poserObj(I, T, borneDe(COUL[i][1]), q); return { x: q.x, z: q.z, i }; }); T.code = [0, 1, 2, 3].sort(() => Math.random() - .5).slice(0, T.n || 4); T.k = 0; T.lent = 0; },
    pas(I, T, dt) { const code = T.code.slice(T.k).map(i => COUL[i][0]).join(', '); if (I.zi !== T.z) return { txt: T.txt || 'Trouver les bornes', but: haut(I.centres[T.z]) }; T.lent += dt; const b = T.b.find(q => plat(q, I.p) < 2.2), juste = b && b.i === T.code[T.k]; if (T.k >= T.code.length) return 'fini';
      return { txt: `Code : ${code}`, but: T.lent > 9 && !juste ? haut(T.b[T.code[T.k]]) : null, act: b && (juste || T.faux !== b) ? ['Appuyer', () => { T.lent = 0; if (juste) { T.k++; T.faux = b; son.jouer('clic'); son.jouer('etincelle', .5); I.gagner(80); if (T.k === 2) appeler(I, T, T.renfort ?? 4); } else { T.k = 0; T.faux = b; son.jouer('alarme'); I.titrer('Mauvais code', '', 1.6); appeler(I, T, 3); } }] : null }; } },
  // une charge lourde : on marche moins vite, on la perd en tombant
  porter: { debut(I, T) { T.g = poserObj(I, T, new THREE.Group(), I.centres[T.de]); const q = pile(), h = halo(.5, 4.6, 0x50d0ff); q.position.y = .5; h.position.y = 2.6; T.g.add(q, h); poserObj(I, T, borneDe(0xffb030), I.centres[T.z]).visible = false; },
    pas(I, T, dt) { const J = I.p, g = T.g; if (T.pris && I.mort) { T.pris = false; I.allure = 1; g.children[1].visible = true; g.children[0].position.y = .5; } if (!T.pris) return { txt: T.txt || 'Prendre la batterie', but: haut(g.position), act: plat(J, g.position) < 2.4 && !I.mort ? ['Prendre', () => { T.pris = true; I.allure = .74; g.children[1].visible = false; T.objs[1].visible = true; son.jouer('porte', .5); if (!T.lance) { T.lance = true; appeler(I, T, T.renfort ?? 5); } }] : null };
      const s = Math.sin(I.cy), c = Math.cos(I.cy); g.position.set(J.x - s * .62 - c * .42, 0, J.z - c * .62 + s * .42); g.rotation.y = I.cy; g.children[0].position.y = 1.02 + Math.sin(I.t * 7) * .012 * Math.min(1, Math.hypot(I.vit.x, I.vit.z)); const p = I.centres[T.z], a = garder(I, T, p, dt, T.s || 2.5, T.travail || 'Branchement', T.act || 'Brancher'); if (a.fini) return 'fini'; return { txt: a.txt || T.txt2 || 'Porter la batterie', but: a.txt ? null : haut(p), act: a.act }; },
    fin(I) { I.allure = 1; } },
  // des nôtres dans des cages de lumière : libres, ils prennent une arme et suivent
  liberer: { debut(I, T) { T.c = T.reste.map((i, k) => { const p = I.centres[i], g = poserObj(I, T, new THREE.Group(), p), socle = new Coque(1.4), t = (I.copains[k % Math.max(1, I.copains.length)] || {}).tenue || 'heros', h = personnage(t); for (const y of [.08, 2.75]) socle.tube(0, y, 0, .95, .95, .16, 28, 1.1, 'y'); for (let q = 0; q < 4; q++) socle.capsule(Math.cos(q * 1.571 + .785) * .9, 1.4, Math.sin(q * 1.571 + .785) * .9, .05, 2.6, 1.2, 'y', 8); const v = halo(.85, 2.6, 0xff8030, .2); v.position.y = 1.4; h.position.y = .16; g.add(socle.finir(matieresDedans().meuble), v, h); return { g, h, t, p, i }; }); },
    pas(I, T, dt) { for (const q of T.c) if (Math.abs(q.g.position.x - I.p.x) < 40) animer(q.h, dt, {}); const q = T.c[0]; if (!q) return 'fini'; const a = garder(I, T, q.p, dt, T.s || 3, 'Ouverture', 'Libérer'); if (a.fini) { T.c.shift(); oter(q.g); for (let k = 0; k < (I.petit ? 1 : 2); k++) I.soldat(0, q.p.x + k, q.p.z + 1, { ordre: { suivre: true, pres: 1.6 }, ...(k ? {} : { tenue: q.t }) }); I.titrer('Libre', '', 1.4); appeler(I, T, T.renfort ?? 4); return {}; }
      return { txt: a.txt || (T.txt || 'Libérer les nôtres') + (T.c.length > 1 ? ` : ${T.c.length}` : ''), but: a.txt ? null : haut(q.p), act: a.act }; } },
  // un officier avec la clé : il file de salle en salle et reprend son souffle quand on est loin
  traquer: { debut(I, T) { const c = I.centres[T.z], e = T.e = I.soldat(T.camp, c.x, c.z, { grade: 1, tache: T }); e.vie = e.max = T.vie || 230; e.eveil = e.prevenu = true; e.but0 = T.z; const h = poserObj(I, T, new THREE.Group(), e.p); h.add(halo(.36, 4.4, 0xff4020, .2)); h.children[0].position.y = 4.4;
      e.cerveau = (I, e, dt) => { const J = I.p, d = plat(J, e.p); if (d < 15 && !(e.court > 0)) { e.court = 5; const l = I.zones.map((z, i) => i).filter(i => i && i !== e.zone && I.zones[i].t !== 'couloir' && I.dist[e.zone][i] <= 4 && I.dist[I.zi][i] >= I.dist[I.zi][e.zone]); e.but0 = l.length ? l[Math.floor(Math.random() * l.length)] : I.loinDe(); } const p = I.centres[e.but0]; e.court = Math.max(0, (e.court || 0) - dt);
        if (plat(p, e.p) > 2.5 && (d < 24 || e.court > 0)) { e.v = I.vers(e, p.x, p.z, dt, 4.5); e.face = e.marche ?? e.face; e.av = 1; } else { e.v = 0; const a = Math.atan2(-(J.x - e.p.x), -(J.z - e.p.z)); e.face = a; e.tir -= dt; if (e.tir <= 0 && d < 26 && I.voit(V(e.p.x, e.haut, e.p.z), J.clone().setY(I.torse()))) { e.tir = .9; I.tirCamp(e, V(.18, e.haut, -.8).applyAxisAngle(V(0, 1, 0), a).add(e.p), J.clone().setY(I.torse()).sub(V(e.p.x, e.haut, e.p.z)), 24, 9); } } }; },
    pas(I, T) { const e = T.e; if (e.vie <= 0) { son.jouer('etincelle', .8); I.titrer('Clé récupérée', '', 1.8); I.gagner(300); return 'fini'; } T.objs[0].position.set(e.p.x, 0, e.p.z); return { txt: T.txt || 'Rattraper l\'officier', but: I.dist[I.zi][e.zone] > 1 ? haut(I.centres[e.zone]) : haut(e.p), rouge: true }; } },
};
// se promener : quelques caisses à trouver, des ennemis qui passent, et l'on repart quand on veut
TACHES_PLUS.flaner = { debut(I, T) { T.caisses = [1, 2, 3, 4].map(i => { const c = I.centres[i], q = I.pres(c.x + (Math.random() - .5) * 44, c.z + (Math.random() - .5) * 14, 9) || c; return { p: V(q.x, 0, q.z), g: poserObj(I, T, borneDe(0xffc040), q) }; }); T.prochain = 35; if (!I.paix) for (const i of [1, 3]) for (let k = 0; k < (I.petit ? 3 : 5); k++) I.soldat(T.camp, I.centres[i].x, I.centres[i].z, { ordre: { x: I.centres[i].x, z: I.centres[i].z, r: 9 } }); },
  pas(I, T, dt) { const J = I.p; T.prochain -= dt; if (!I.paix && T.prochain < 0 && I.zi > 0) { T.prochain = 55 + Math.random() * 30; appeler(I, T, 4); }
    const c = T.caisses.reduce((m, q) => !m || plat(q.p, J) < plat(m.p, J) ? q : m, null), n = T.caisses.length; if (c && plat(c.p, J) < 2.6 && !I.mort) return { txt: 'Caisse', act: ['Ouvrir', () => { T.caisses.splice(T.caisses.indexOf(c), 1); oter(c.g); I.gagner(1000, 'Caisse'); son.jouer('coffre', .6); I.titrer(n > 1 ? '+100 crédits' : 'Tout est trouvé', '', 1.8); }] };
    const pret = I.zi === 0 && Math.hypot(J.x - 4, J.z - 2.5) < 5.5 && !I.mort; return { txt: n ? `Caisses à trouver : ${n}` : 'Repartir quand tu veux', but: c ? haut(c.p) : V(5.4, 1.5, 2.5), act: pret ? ['Décoller', () => I.partir()] : null }; } };
// marcher jusqu'au bord de l'eau, regarder, repartir : rien d'autre à faire
TACHES_PLUS.balade = { debut(I, T) { T.b = V(I.belv.x, 0, I.belv.z); },
  pas(I, T, dt) { const J = I.p; T.apres = (T.apres || 0) + dt; if (I.admire) { T.apres = 0; return { txt: '' }; }
    if (!T.vu) { const pres = plat(T.b, J) < 5; return { txt: I.lieu.but, but: haut(T.b), act: pres ? ['Regarder', () => { I.admire = { t: 0 }; T.vu = true; I.gagner(1000); if (T.vue) I.parler(T.vue, false); }] : null }; }
    return { txt: 'Repartir quand tu veux', act: T.apres > 2.5 ? ['Décoller', () => I.partir()] : null }; } };
export function jouerPlus(I, T, dt) { const K = TACHES_PLUS[T.t]; if (!T.pret) { T.pret = true; if (K.debut) K.debut(I, T); } const r = K.pas(I, T, dt); if (r === 'fini') { vider(T); if (K.fin) K.fin(I, T); } return r; }

// les ponts de l'histoire : chaque chapitre a son vaisseau, ses salles et son problème
// deux ponts par vaisseau : le second est gardé par une bête, jamais la même
export const PONTS = [
  [{ nom: 'Le pont des voyageurs', style: 'envol', salles: ['quartiers', 'salon', 'verriere', 'controle'], taches: [{ t: 'discret', z: 2, txt: 'Passer sans être vu', voix: ['pn1'] }, { t: 'suite', z: 4, txt: 'Trouver le code de l\'ascenseur' }, { t: 'monter', z: 4, txt: 'Prendre l\'ascenseur' }] },
    { nom: 'Le chenil', style: 'chantier', salles: ['envol', 'coeur'], taches: [{ t: 'porter', de: 1, z: 2, txt: 'Prendre la batterie', txt2: 'Porter la batterie à l\'ascenseur', renfort: 3 }, { t: 'chef', z: 2, n: 1, seul: true, bete: 'limier', nom: 'Le Limier', txt: 'Abattre le Limier' }, { t: 'monter', z: 2, txt: 'Prendre l\'ascenseur' }] }],
  [{ nom: 'Le pont percé', style: 'ambre', salles: ['soute', 'atrium', 'infirmerie'], taches: [{ t: 'air', z: 2, txt: 'Fermer la brèche', voix: ['pn2'] }, { t: 'porter', de: 2, z: 3, txt: 'Prendre la batterie', txt2: 'Porter la batterie à l\'ascenseur' }, { t: 'monter', z: 3, txt: 'Prendre l\'ascenseur' }] },
    { nom: 'Le nid', style: 'neon', salles: ['cryo', 'serre', 'atrium'], taches: [{ t: 'liberer', z: 1, txt: 'Libérer les nôtres' }, { t: 'chef', z: 3, n: 0, seul: true, bete: 'tisseuse', nom: 'La Tisseuse', txt: 'Vaincre la Tisseuse' }, { t: 'monter', z: 3, txt: 'Prendre l\'ascenseur' }] }],
  [{ nom: 'Le pont éteint', style: 'saut', salles: ['neons', 'prison', 'observatoire'], taches: [{ t: 'noir', z: [1, 3], txt: 'Rallumer le vaisseau', voix: ['pn3'] }, { t: 'liberer', z: 2, txt: 'Libérer les nôtres' }, { t: 'monter', z: 3, txt: 'Prendre l\'ascenseur' }] },
    { nom: 'La salle vide', style: 'parade', salles: ['verriere', 'carte', 'salon'], taches: [{ t: 'activer', z: 2, act: 'Voler les cartes', enCours: 'Copie', txt: 'Voler les cartes', s: 6, renfort: 4 }, { t: 'chef', z: 3, n: 0, seul: true, bete: 'fantome', nom: 'La Fantôme', txt: 'Trouver la Fantôme' }, { t: 'monter', z: 3, txt: 'Prendre l\'ascenseur' }] }],
  [{ nom: 'Le pont du cœur', style: 'amiral', salles: ['controle', 'atrium', 'coeur'], taches: [{ t: 'traquer', z: 2, txt: 'Rattraper l\'officier', voix: ['pn4'] }, { t: 'tenir', z: 3, s: 35, n: 5, pause: 11, txt: 'Attendre l\'ascenseur' }, { t: 'monter', z: 3, txt: 'Prendre l\'ascenseur' }] },
    { nom: 'La dernière porte', style: 'lave', salles: ['quartiers', 'batterie', 'puits'], taches: [{ t: 'activer', z: 2, act: 'Piéger les canons', enCours: 'Charge', txt: 'Piéger les canons', s: 5, renfort: 5 }, { t: 'chef', z: 3, n: 1, seul: true, bete: 'bourreau', nom: 'Le Bourreau', txt: 'Vaincre le Bourreau' }, { t: 'monter', z: 3, txt: 'Prendre l\'ascenseur' }] }],
];
