// La campagne : se promener librement dans l'univers de l'histoire. Pas d'ordre à suivre : des planètes où se poser,
// l'Aurore où retrouver l'équipage, une station à fouiller, des missions et des quêtes posées dans le ciel, une porte vers les autres mondes.
import * as THREE from '../../lib/three.module.min.js';
import { SYSTEMES } from '../univers.js';
import { portail } from '../feu.js';
import { SECTEURS } from './secteurs.js';
import { MISSIONS } from './missions.js';
import { QUETES } from './quetes.js';
import { Directeur } from './directeur.js';
import { assaut } from './assauts.js';
import { fabriquer, LIEUX } from './plans.js';
import { carriere, garderCarriere, ouverte } from './qg.js';
const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z), un = l => l[Math.floor(Math.random() * l.length)], melange = l => l.map(q => [Math.random(), q]).sort((a, b) => a[0] - b[0]).map(q => q[1]);
// un système de l'histoire n'a que ses astres : on lui donne des lieux et des décors
const LIEUXH = { entree: [300, 0, 0], champ: [2300, -500, -160], epaves: [1300, 1900, 300], ligne: [2700, 900, 420] };
const DECORSH = [[['rochers', 'champ', 1], ['cimetiere', 'epaves', 4]], [['cristaux', 'champ', .7], ['rochers', 'epaves', .8]], [['rochers', 'champ', 1.3], ['cimetiere', 'epaves', 3]], [['cimetiere', 'champ', 5], ['cimetiere', 'epaves', 4]]];
export const MONDES = [...SYSTEMES.map((d, i) => ({ ...d, histoire: i, eveil: d.soleil.trou ? 0 : 1, fond: 'vide', lieux: LIEUXH, decors: DECORSH[i].map(([t, ou, n]) => ({ t, ou, n })), dur: i * 1.3 })), ...SECTEURS.map((d, i) => ({ ...d, secteur: i, dur: Math.min(6, i * .7) }))]
  .map(d => ({ ...d, lieux: { ...d.lieux, comptoir: [2500, -2300, -220] }, decors: [...d.decors, { t: 'station', ou: 'comptoir', quai: 1, morte: 1 }] }));
export const mondeM = k => ({ id: 'monde', monde: k, d: MONDES[k], nom: MONDES[k].nom, camps: [1, 2], allies: { ailiers: 2, capital: 1 }, intro: [], fin: [], par: 0, libre: true, sansFin: true, balade: true, obj: [] });
// ce qui attend dans la station : jamais deux fois la même chose
const SALLES = Object.keys(LIEUX).filter(k => !['rade', 'transport'].includes(k)), STYLES = ['chantier', 'neon', 'parade', 'envol', 'ambre', 'saut', 'amiral', 'lave'], BETES = [['limier', 'Le Limier'], ['tisseuse', 'La Tisseuse'], ['fantome', 'La Fantôme'], ['bourreau', 'Le Bourreau']];
const TRAVAUX = [z => ({ t: 'nettoyer', z, n: 5, txt: 'Prendre la salle' }), z => ({ t: 'discret', z, txt: 'Passer sans être vu' }), z => ({ t: 'noir', z: [z], txt: 'Rallumer la salle' }), z => ({ t: 'air', z, txt: 'Fermer la brèche' }), z => ({ t: 'suite', z, txt: 'Trouver le code' }), z => ({ t: 'liberer', z, txt: 'Libérer les nôtres' }), z => ({ t: 'traquer', z, txt: 'Rattraper l\'officier' }), z => ({ t: 'porter', de: z, z: 0, txt: 'Prendre la batterie', txt2: 'Porter la batterie au hangar' }), z => ({ t: 'activer', z, act: 'Ouvrir le coffre', enCours: 'Ouverture', txt: 'Ouvrir le coffre', s: 5, renfort: 4 })];
const fouille = camp => { const s = melange(SALLES).slice(0, 3), [a, b] = melange(TRAVAUX), B = un(BETES); return { nomV: 'La station', salles: s, style: un(STYLES), camps: [camp], taches: [a(1), b(2), Math.random() < .5 ? { t: 'chef', z: 3, n: 1, seul: true, bete: B[0], nom: B[1], txt: 'Vaincre ' + B[1].replace(/^L/, 'l') } : { t: 'chef', z: 3, n: 3, txt: 'Vaincre le chef' }, { t: 'partir', z: 0, txt: 'Retourner au vaisseau' }] }; };
const anneau = c => { const g = new THREE.Group(), m = o => new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(2.4), transparent: true, opacity: o, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide }); g.add(new THREE.Mesh(new THREE.TorusGeometry(64, 1.8, 10, 72), m(.95)), new THREE.Mesh(new THREE.TorusGeometry(50, .7, 8, 64), m(.6)), new THREE.Mesh(new THREE.CylinderGeometry(3, 3, 900, 10, 1, true), m(.13))); return g; };

export class Monde extends Directeur {
  // en plus de X : lancer(quoi, i) et carte()
  constructor(X, m, d, A, dur) {
    super(X, m, d, A, dur); const S = X.S, J = X.J; this.balade = true; this.sites = []; this.paye = 0; this.assautT = 40; for (const c of this.aurore) { c.vit = 5; c.but = null; }
    this.o = { t: 'balade', txt: 'Explorer', u: [], p: J.p, t0: 0, fait: 0 };
    S.planetes.forEach((p, i) => { const q = p.userData.p; if (!q.lune) this.sites.push({ t: 'planete', nom: q.nom, pos: p.position, r: p.userData.r, i }); });
    if (this.aurore[0]) this.sites.push({ t: 'aurore', nom: 'L\'Aurore', pos: this.aurore[0].g.position, r: 260 }); if (this.station) this.sites.push({ t: 'station', nom: 'Station', pos: this.station.position, r: 300 });
    const balise = (nom, c, a, b, h, faire) => { const g = anneau(c), p = g.position.copy(this.dev(a, b, h)); X.guerre.bloquer(p, 110); X.S.g.add(g); this.sites.push({ t: 'balise', nom, pos: p, r: 0, g, faire }); };
    if (d.secteur !== undefined && ouverte(d.secteur)) balise(MISSIONS[d.secteur].nom, 0xffb040, 1500, 640, 160, () => X.lancer('mission', d.secteur));
    const Q = QUETES.map((q, i) => [q, i]).filter(([q, i]) => d.secteur !== undefined ? q.secteur === d.secteur : i % 4 === d.histoire); melange(Q).sort((a, b) => !!carriere.quetes[a[0].id] - !!carriere.quetes[b[0].id]).slice(0, 2).forEach(([q, i], k) => balise(q.nom, 0x50c8ff, 1250 + k * 1500, k ? 1500 : -900, k ? 520 : 260, () => X.lancer('quete', i)));
    const P = this.porte = portail(un(MONDES).ciel); P.position.copy(this.dev(-1500, -700, 160)); X.guerre.bloquer(P.position, 200); P.lookAt(A.pos); X.S.g.add(P); this.sites.push({ t: 'porte', nom: 'La porte des mondes', pos: P.position, r: 0, faire: () => X.carte() });
  }
  commencer() { this.o.t0 = this.temps; }
  suivant() { /* ici, personne ne donne d'ordre */ }
  dernier() { return false; }
  but() { return null; }
  jauge() { return null; }
  gagner(n, t) { super.gagner(n, t); this.payer(); }
  payer() { const c = Math.floor((this.points - this.paye) / 10); if (c > 0) { this.paye += c * 10; carriere.credits += c; this.sale = true; } }
  // l'endroit que l'on regarde
  vise() { const J = this.X.J; let m = null, b = .3; for (const s of this.sites) { const d = s.pos.clone().sub(J.p), n = d.length(); if (n < 60) continue; const k = d.divideScalar(n).angleTo(J.avant) - Math.min(.12, s.r / n * .5); if (k < b) { b = k; m = s; } } return m; }
  abordable() {
    const J = this.X.J; if (J.mort) return null; const vu = this.vise(); for (const s of vu ? [vu, ...this.sites.filter(s => s !== vu)] : this.sites) { const d = s.pos.distanceTo(J.p);
      if (s.faire) { if (d < (s.t === 'porte' ? 300 : 260)) return { nom: s.t === 'porte' ? 'Choisir un monde' : 'Commencer : ' + s.nom, quai: true, faire: s.faire }; }
      else if (s.t === 'planete') { if (d < s.r + (s === vu ? 1000 : 420)) return { nom: 'Se poser sur ' + s.nom, quai: true, i: 0, site: s, get g() { return s.sol; } }; }
      else { const g = s.t === 'aurore' ? this.aurore[0].g : this.station; if (!g.userData.quais || s.t === 'aurore' && !this.aurore[0].vie) continue; const l = g.userData.quais.map((q, i) => ({ i, d: g.localToWorld(V(...q)).distanceTo(J.p) })).sort((a, b) => a.d - b.d)[0]; if (l.d < (s === vu ? 620 : 300)) return { nom: s.t === 'aurore' ? 'Monter à bord de l\'Aurore' : 'Fouiller la station', quai: true, g, i: l.i, ami: s.t === 'aurore', site: s }; } }
    return null;
  }
  destination() { const a = this.abordable(); if (a) return a; const s = this.vise(); if (!s || s.pos.distanceTo(this.X.J.p) < s.r + 2200) return null; return { nom: s.nom, saut: true, auto: false, pos: s.pos.clone(), r: s.r * (s.t === 'planete' ? 1.15 : 1) }; }
  // juste avant de se poser : un endroit où toucher le sol, et ce qu'on y trouvera
  preparer(q) {
    const s = q.site, o = this.o; if (s.t === 'planete') { s.sol?.removeFromParent(); const g = s.sol = new THREE.Group(), d = this.X.J.p.clone().sub(s.pos); d.y *= .4; d.normalize(); g.position.copy(s.pos).addScaledVector(d, s.r + 190); g.quaternion.setFromUnitVectors(V(-1, 0, 0), d); g.userData.quais = [[0, 0, 0]]; this.X.S.g.add(g); g.updateMatrixWorld(true); const calme = [0, 2, 3, 4, 5, 7].includes(s.type ?? this.X.S.planetes[s.i].userData.p.type); o.ponts = [{ sol: calme ? { paix: true, canons: [] } : { canons: [1 + Math.floor(Math.random() * 3)] }, ...(calme ? { escouade: 0 } : {}), planeteI: s.i, camps: [1 + (s.i + (this.d.secteur || 0)) % 2], taches: [{ t: calme ? 'balade' : 'flaner', z: 0, txt: 'Explorer' }] }]; }
    else o.ponts = q.ami ? [{}] : [fouille(1 + Math.floor(Math.random() * 2))];
  }
  bordFini() { this.o.ponts = null; this.payer(); garderCarriere(); }
  vie(o, dt) {
    const J = this.X.J, s = this.vise(); o.txt2 = s ? s.nom : 'Explorer'; for (const q of this.sites) if (q.g) { q.g.children[0].rotation.z += dt * .4; q.g.lookAt(J.p.x, q.pos.y, J.p.z); const d = q.pos.distanceTo(J.p); q.g.scale.setScalar(Math.max(1, d / 1500)); }
    if (this.sale && (this.garde = (this.garde || 0) + dt) > 8) { this.garde = 0; this.sale = false; garderCarriere(); }
    if ((this.assautT -= dt) < 0) { this.assautT = 55 + Math.random() * 40; const G = this.G; if (G.u.length < (this.X.petit ? 30 : 60)) { const p = this.lieux[un(Object.keys(this.lieux).filter(k => !['entree', 'avantposte'].includes(k)))]; for (const camp of [0, un(this.m.camps)]) assaut(G, { camp, n: 4 + Math.floor(Math.random() * 3), p, r: 340, garde: 300, saut: true, rochers: this.X.rochers }); } }
  }
}
