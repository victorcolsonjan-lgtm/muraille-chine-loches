// Le Décompte, premier boss : bourreau de la Flotte Noire. Son visage est un écran qui compte ce qui lui reste de vie, de 100 à 0.
// Il annonce chaque gros coup à voix haute : « Trois. Deux. Un. » On a donc toujours le temps de réagir.
import * as THREE from '../lib/three.module.min.js';
import { enroler } from './personnage.js';
import { coiffer } from './tetes.js';
import { Coque, braise } from './forge.js';
import { Front, onde } from './campagne/front.js';
import * as son from './son.js';
const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z), borne = (v, a, b) => Math.max(a, Math.min(b, v)), tour = a => ((a + Math.PI) % 6.28319 + 6.28319) % 6.28319 - Math.PI;
coiffer('decompte', { casque: 'cadran', tons: [0x17161a, 0x0a0a0c, 0xd8d2c4, 0x2a0a0c] });
enroler('decompte', { allure: 3, corps: 'lourd', arme: true, base: 'garde', c: 0x1c1b20, ce: 0x26242a, b: 0xc8c0ae, v: 0x7a1414, cm: 0x232228, d: 0x0c0b0e, l: 0xff1c10, lueur: 0xff1c10, taille: 2.72, pics: 2, picK: 1.25, canons: 1, canonK: 1.3, canonC: 0x1a191d, coeur: 1, cable: 0x5a1414, cape: 0x4a0a0c, tons: [0x17161a, 0x0a0a0c, 0xd8d2c4, 0x2a0a0c] });

// l'écran du visage : un chiffre rouge, qui tremble quand il encaisse
export function visage(g) {
  const c = document.createElement('canvas'); c.width = c.height = 128; const x = c.getContext('2d'), t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace;
  const m = new THREE.Mesh(new THREE.PlaneGeometry(.23, .23), new THREE.MeshBasicMaterial({ map: t, color: new THREE.Color(2.4, 2.4, 2.4), fog: false })); m.position.set(0, .15, -.186); m.rotation.y = Math.PI; g.userData.tete.add(m); g.userData.tete.scale.setScalar(1.32);
  const l = new THREE.PointLight(0xff2414, 5, 9, 1.8); l.position.set(0, .15, -.6); g.userData.tete.add(l); let vu = null;
  return { m, l, montrer(n, blanc) { const k = n + (blanc ? 'b' : ''); if (k === vu) return; vu = k; x.fillStyle = '#080203'; x.fillRect(0, 0, 128, 128); x.fillStyle = blanc ? '#fff2ea' : '#ff2a18'; x.textAlign = 'center'; x.textBaseline = 'middle'; x.font = `900 ${n > 99 ? 66 : 92}px "Arial Narrow", Arial, sans-serif`; x.fillText(n, 64, 69); x.fillStyle = 'rgba(0,0,0,.34)'; for (let y = 0; y < 128; y += 5) x.fillRect(0, y, 128, 2); t.needsUpdate = true; } };
}

// l'arène : un cadran géant, six piliers, des murets
export const HORLOGE = {
  meuble_horloge(z) {
    const cx = (z.x0 + z.x1) / 2, cz = (z.z0 + z.z1) / 2, L = z.lum, arc = (r0, r1, a0, a1, n) => { for (let i = 0; i < n; i++) { const a = a0 + (a1 - a0) * i / n, b = a0 + (a1 - a0) * (i + 1) / n, q = (t, r) => V(cx + Math.cos(t) * r, .018, cz + Math.sin(t) * r); L.face([q(b, r0), q(a, r0), q(a, r1), q(b, r1)], 1); } };
    arc(12.6, 12.75, 0, 6.28319, 96); arc(4.4, 4.5, 0, 6.28319, 48); for (let i = 0; i < 60; i++) { const a = i / 60 * 6.28319, g = i % 5 === 0; arc(g ? 10.4 : 11.8, 12.3, a - (g ? .02 : .006), a + (g ? .02 : .006), 1); }
    for (let i = 0; i < 6; i++) { const a = i / 6 * 6.28319, x = cx + Math.cos(a) * 8.6, w = cz + Math.sin(a) * 8.6, d = z.deco; d.tube(x, z.h / 2, w, .7, .7, z.h, 24, .75, 'y'); for (const [y, r, h] of [[.35, 1, .7], [.8, .86, .2], [3.2, .8, .22], [6, .8, .22], [z.h - .5, 1, 1]]) d.tube(x, y, w, r, r, h, 24, 1.3, 'y'); for (let k = 0; k < 4; k++) { const b = k * 1.5708 + .785; L.boite(x + Math.cos(b) * .7, 2, w + Math.sin(b) * .7, .05, 2, .05, 1); } (this.piliers ??= []).push({ x, z: w }); this.murs.push({ x0: x - .85, x1: x + .85, z0: w - .85, z1: w + .85, h: z.h }); }
    for (const [x, w] of [[-13.4, 7], [13.4, 7], [-13.4, -7], [13.4, -7]]) this.bloc(z, cx + x, cz + w, 1.4, 1.3, 3.2, 1.1);
    // l'aiguille : elle tourne au plafond, au-dessus du combat
    const c = new Coque(2), g = new THREE.Group(); c.boite(0, 0, -4, .5, .3, 9, 1.4); c.boite(0, 0, 2.2, .9, .34, 2.4, 1.2); c.tube(0, 0, 0, .9, .9, .6, 24, 1.3, 'y'); g.add(c.finir(this.matS.or)); const f = new THREE.Mesh(new THREE.BoxGeometry(.12, .06, 8.6), braise(0xff2414, 2)); f.position.set(0, -.2, -4); g.add(f); g.position.set(cx, z.h - 1.5, cz); z.g.add(g); (this.anime ??= []).push(t => { g.rotation.y = -Math.floor(t) * .10472 - Math.min(1, (t % 1) * 9) * .10472; });
  },
};

// ---- le combat
const DUREE = [.95, .85, .72];
const baisser = (I, k) => { const B = I.jourB ??= { h: I.scene.children.find(o => o.isHemisphereLight), e: I.scene.environmentIntensity, o: I.ombre.intensity }; B.hi ??= B.h.intensity; I.penombre = k; B.h.intensity = B.hi * k; I.scene.environmentIntensity = B.e * k; I.ombre.intensity = B.o * k; };
const ligne = I => I.ligneD ??= (() => { const m = new THREE.Mesh(new THREE.PlaneGeometry(1.9, 1).rotateX(-Math.PI / 2).translate(0, 0, -.5), new THREE.MeshBasicMaterial({ color: new THREE.Color(3, .25, .1), transparent: true, opacity: .4, depthWrite: false, blending: THREE.AdditiveBlending })); I.scene.add(m); m.visible = false; return m; })();
const disque = I => I.disqueD ??= (() => { const g = new THREE.Group(), a = new THREE.Mesh(new THREE.RingGeometry(.975, 1, 80).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ color: new THREE.Color(3.2, .4, .15), transparent: true, opacity: .9, depthWrite: false })), b = new THREE.Mesh(new THREE.CircleGeometry(1, 64).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ color: new THREE.Color(1.6, .16, .06), transparent: true, opacity: .3, depthWrite: false, blending: THREE.AdditiveBlending })); g.add(a, b); g.b = b; g.position.y = .05; I.scene.add(g); g.visible = false; return g; })();
const abrite = (I, e) => !I.voit(e.p.clone().setY(1), I.p.clone().setY(1));
function dire(I, e, k) { son.annoncer(k); }
function vague(I, e, v) { const m = new THREE.Mesh(new THREE.TorusGeometry(1, .02, 8, 90).rotateX(Math.PI / 2), new THREE.MeshBasicMaterial({ color: new THREE.Color(4, .7, .2), transparent: true, opacity: .95, depthWrite: false, blending: THREE.AdditiveBlending })); m.position.copy(e.p).setY(.45); I.scene.add(m); (e.vagues ??= []).push({ m, r: 1, v, c: e.p.clone(), fait: false }); }
function vagues(I, e, dt) { if (!e.vagues) return; e.vagues = e.vagues.filter(w => { w.r += w.v * dt; w.m.scale.set(w.r, 9, w.r); w.m.material.opacity = Math.min(.95, (19 - w.r) * .25); const d = Math.hypot(I.p.x - w.c.x, I.p.z - w.c.z); if (!w.fait && Math.abs(d - w.r) < .5) { w.fait = true; if (!(I.roul > 0) && !abrite(I, { p: w.c })) I.blesser(.24); } if (w.r < 19) return true; w.m.removeFromParent(); w.m.geometry.dispose(); w.m.material.dispose(); return false; }); }
const changer = (e, m, t) => { e.m = m; e.mt = t; e.m0 = t; };
const phaseDe = e => e.vie > e.max * .66 ? 0 : e.vie > e.max * .33 ? 1 : 2;

export function preparerBoss(I, e) {
  e.max = e.vie = I.petit ? 1650 : 1800; e.face = Math.PI; e.ecran = visage(e.g); e.ecran.montrer(100); e.m = 'attend'; e.mt = 0; e.ph = 0; e.tirs = 0; e.cote = 1; e.vu = {};
  // rien ne le blesse avant le duel ; à zéro il tombe à genoux au lieu de mourir
  e.recoit = k => { if (e.m === 'attend' || e.m === 'noir' || e.m === 'fin') { return 0; } return e.m === 'sonne' ? k * 1.9 : k; };
  e.aZero = () => { if (e.m === 'fin') return; e.vie = 1; e.m = 'fin'; e.v = 0; e.genou = true; e.cible = null; e.sonne = 0; baisser(I, 1); ligne(I).visible = disque(I).visible = false; for (const w of e.vagues || []) w.m.removeFromParent(); e.vagues = []; I.tirs = []; I.sec = 1.2; e.ecran.montrer(1); son.jouer('explose', .9); if (I.surFinBoss) I.surFinBoss(e); };
  e.cerveau = cerveau;
}
export const relever = e => { e.v = 0; changer(e, 'marche', 2.5); }; // le joueur est tombé : on reprend le combat proprement

function cerveau(I, e, dt) {
  const J = I.p, d = e.p.distanceTo(J), vx = J.x - e.p.x, vz = J.z - e.p.z, a = Math.atan2(-vx, -vz), n = borne(Math.ceil(e.vie / e.max * 100), 0, 100), ph = phaseDe(e), F = e.ecran; e.mt -= dt; vagues(I, e, dt); e.sonne = 0;
  e.m !== 'onde' && e.m !== 'vise' && F.montrer(e.m === 'fin' ? 1 : n, e.touche > .08); F.l.intensity = 5 + Math.sin(I.t * 9) * 1.2; if (e.m === 'attend' || e.m === 'fin') { e.v = 0; return; }
  if (I.mort) { e.v = 0; ligne(I).visible = disque(I).visible = false; if (e.m !== 'marche') { baisser(I, 1); relever(e); } return; }
  if (ph > e.ph && e.m !== 'charge') { // un tiers de vie en moins : la lumière tombe, il disparaît, et il revient dans ton dos
    e.ph = ph; changer(e, 'noir', 1.7); e.v = 0; ligne(I).visible = disque(I).visible = false; baisser(I, .3); I.gerbe(e.p.clone().setY(1.4), 40, 1.6); son.jouer('foudre', .7); dire(I, e, ph === 1 ? 'd66' : 'd33'); return; }
  if (e.m === 'noir') { e.v = 0; if (e.mt < 1.1 && !e.part) { e.part = true; e.g.position.y = 0; const s = I.cy, z = I.zones[I.zi]; let q = null; for (const l of [6, 5, 7, 4]) { const x = J.x + Math.sin(s) * l, w = J.z + Math.cos(s) * l; if (x > z.x0 + 2 && x < z.x1 - 2 && w > z.z0 + 2 && w < z.z1 - 2 && I.libreEn(x, w, .9)) { q = V(x, 0, w); break; } } q ??= I.centres[I.zi].clone(); if (q.distanceTo(J) < 3) q = V((z.x0 + z.x1) / 2, 0, (z.z0 + z.z1) / 2); e.p.copy(q); onde(I, q.clone().setY(1.2), 0xff2010, 3); } e.face += tour(a - e.face) * Math.min(1, dt * 9); if (e.mt <= 0) { e.part = false; baisser(I, ph === 1 ? .62 : .8); changer(e, 'marche', 1.2); } return; }
  if (e.m === 'sonne') { e.v = 0; e.genou = true; if (Math.random() < dt * 12) I.gerbe(e.p.clone().setY(1.8), 3, .8); if (e.mt <= 0) { e.genou = false; changer(e, 'marche', 2.4); } return; }
  if (e.m === 'onde') { // trois, deux, un : le cercle se remplit ; dehors ou derrière un pilier, on est sauvé
    e.v = 0; e.face += tour(a - e.face) * Math.min(1, dt * 2); const D = DUREE[ph], q = Math.max(1, Math.ceil(e.mt / D)), R = 8.2 + ph * .6, o = disque(I); F.montrer(q, true); if (q !== e.dernier) { e.dernier = q; dire(I, e, 'd' + q); son.jouer('cran', 1); I.sec = Math.max(I.sec, .25); }
    o.visible = true; o.position.set(e.p.x, .05, e.p.z); o.scale.set(R, 1, R); const k = 1 - borne(e.mt / e.m0, 0, 1); o.b.scale.set(k, 1, k); o.b.material.opacity = .22 + .16 * k;
    if (e.mt <= 0) { o.visible = false; e.dernier = 0; const c = e.p.clone().setY(.5); I.degats.explosion(c, 5); for (let i = 0; i < (I.petit ? 7 : 12); i++) { const b = i / (I.petit ? 7 : 12) * 6.283; I.vue.boule(V(e.p.x + Math.cos(b) * R * .55, 1, e.p.z + Math.sin(b) * R * .55), 2.6, 0xff7a28); } onde(I, c, 0xff4a18, R); I.sec = 1.5; son.jouer('explose', 1); if (d < R && !(I.roul > 0) && !abrite(I, e)) I.blesser(.42); if (ph === 2) { vague(I, e, 9); } changer(e, 'marche', 2.6 - ph * .4); } return; }
  if (e.m === 'vise') { // une ligne rouge au sol, puis il fonce
    e.v = 0; const o = ligne(I), q = e.mt > e.m0 * .5 ? 2 : 1; F.montrer(q, true); if (q !== e.dernier) { e.dernier = q; dire(I, e, 'd' + q); son.jouer('cran', .9); } if (e.mt > .28) e.face += tour(a - e.face) * Math.min(1, dt * 7); o.visible = true; o.position.set(e.p.x, .06, e.p.z); o.rotation.y = e.face; o.scale.set(1, 1, 17); o.material.opacity = .25 + .3 * Math.abs(Math.sin(I.t * 16));
    if (e.mt <= 0) { o.visible = false; e.dernier = 0; e.dir = V(-Math.sin(e.face), 0, -Math.cos(e.face)); e.pris = false; changer(e, 'charge', .95); son.jouer('saut', .5); } return; }
  if (e.m === 'charge') { const x = e.p.x, z = e.p.z, v = 21, pas = Math.ceil(v * dt / .25); for (let i = 0; i < pas; i++) I.bouger(e.p, e.dir.x * v * dt / pas, e.dir.z * v * dt / pas, .75); e.v = 9; const f = Math.hypot(e.p.x - x, e.p.z - z); if (Math.random() < .7) I.gerbe(e.p.clone().setY(.15), 3, 1); if (!e.pris && Math.hypot(J.x - e.p.x, J.z - e.p.z) < 1.55) { e.pris = true; if (!(I.roul > 0)) { I.blesser(.34); I.sec = 1; son.jouer('crosse', 1); } }
    if (f < v * dt * .4) { changer(e, 'sonne', 2.7); I.sec = 1.1; son.jouer('explosion', 1); I.degats.explosion(e.p.clone().setY(1), 2.4); I.gerbe(e.p.clone().setY(1.6), 40, 1.6); if (!e.vu.sonne) { e.vu.sonne = true; I.titrer('Tire !', '', 1.4); } } else if (e.mt <= 0) { e.v = 0; e.enchaine = ph === 2 && !e.enchaine; e.enchaine ? changer(e, 'vise', .8) : changer(e, 'marche', 1.8); } return; }
  if (e.m === 'cercles') { e.v = 0; e.face += tour(a - e.face) * Math.min(1, dt * 4); const q = Math.ceil(e.mt / 1.15); if (q !== e.dernier && q > 0) { e.dernier = q; dire(I, e, 'd' + q); vague(I, e, 8.5); I.sec = .7; son.jouer('explosion', .7); I.gerbe(e.p.clone().setY(.3), 24, 1.6); } if (e.mt <= 0) { e.dernier = 0; changer(e, 'marche', 2.2); } return; }
  // il marche sur toi et tire ; tous les quelques pas, il annonce un gros coup
  e.genou = false; e.face += tour(a - e.face) * Math.min(1, dt * 5); const w = V(vx, 0, vz).normalize(), s = d > 8 ? 3.3 : d < 4.5 ? -1.4 : .9; if (e.t <= 0) { e.t = 1.6 + Math.random() * 1.6; e.cote *= -1; } e.t -= dt; const x = e.p.x, z = e.p.z; I.bouger(e.p, (w.x * s - w.z * e.cote * 1.8) * dt, (w.z * s + w.x * e.cote * 1.8) * dt, .75); e.v = Math.hypot(e.p.x - x, e.p.z - z) / dt; if (e.v < .5) e.cote *= -1; e.av = s >= 0 ? 1 : -1;
  e.tir -= dt; const o = V(.62 * (e.g.userData.arme.position.x < 0 ? -1 : 1), 2.55, -.7).applyAxisAngle(V(0, 1, 0), e.face).add(e.p); if (e.tir <= 0 && I.voit(o, J.clone().setY(I.torse()))) { e.tirs++; const grand = e.tirs % 4 === 0, nb = grand ? 5 + ph * 2 : 2; e.tir = grand ? 1.5 : .62 - ph * .08; for (let i = 0; i < nb; i++) { const q = J.clone().setY(I.torse()).addScaledVector(I.vit, d / 18 * .4).sub(o).applyAxisAngle(V(0, 1, 0), (i - (nb - 1) / 2) * (grand ? .15 : .06)); I.tirCamp(e, o, q, 18, 11, grand ? 1.9 : 1.5); } son.jouer(grand ? 'lourd' : 'laserEnnemi', .8); }
  if (e.mt <= 0) { e.nb = (e.nb || 0) + 1; const l = ph === 0 ? ['onde', 'onde', 'vise'] : ph === 1 ? ['vise', 'onde', 'vise', 'cercles'] : ['cercles', 'vise', 'onde']; const m = l[e.nb % l.length]; changer(e, m, m === 'onde' ? DUREE[ph] * 3 : m === 'vise' ? 1.35 - ph * .12 : 3.45); e.dernier = 0; if (!e.vu[m]) { e.vu[m] = true; I.titrer(m === 'onde' ? 'Sors du cercle' : m === 'vise' ? 'Écarte-toi' : 'Roule', '', 1.9); } son.jouer('alarme', .6); }
}

// ---- la mission : traverser les cellules, l'affronter, puis sortir avant que tout saute
export class Prison extends Front {
  // on arrive au milieu du feu : gardes déjà réveillés, renforts dans la coursive, l'alarme et les murs qui sautent
  debutMission() { super.debutMission(); const T = this.T; for (let k = 0; k < (this.petit ? 5 : 7); k++) this.soldat(1, (k - 2.5) * 4.4, -9 - (k % 3) * 2.4, { tache: T, ordre: { joueur: true }, grade: k === 2 ? 1 : 0 }).eveil = true; this.vague(1, 4, { joueur: true }, T, 1); this.boumT = 1.2; son.jouer('alarme', .9); son.jouer('explosion', .8); this.sec = 1; this.cy = this.face = 0; this.p.set(6, 0, 1); this.reprise = { x: 6, z: 1 }; this.vaisseau.position.z += 7; this.amis.forEach((e, i) => e.p.set([-1, 11, 13.5][i % 3], 0, [-3, -2.4, 1.5][i % 3])); }
  // les trois premières secondes pardonnent : le temps de comprendre où l'on est
  blesser(k) { super.blesser(k * (this.t < 12 ? .3 : .75)); }
  fracas(dt) { this.boumT -= dt; if (this.boumT > 0 || this.zi > 2 && !this.fuite || this.etat !== 'jeu') return; const z = this.zones[this.zi], J = this.p; for (let i = 0; i < 8; i++) { const p = V(z.x0 + 1.5 + Math.random() * (z.x1 - z.x0 - 3), 0, z.z0 + 1.5 + Math.random() * (z.z1 - z.z0 - 3)), d = Math.hypot(p.x - J.x, p.z - J.z); if (d < 7 || d > 24) continue; this.exploser(p.setY(.6), 3.4, 34, 0, false, false); break; } this.boumT = (this.fuite ? 1.1 : 2.6) + Math.random() * 2; }
  suivante() { super.suivante(); const T = this.T; if (T && T.t === 'fuir') { this.amis.forEach(e => { e.ordre = { suivre: true, pres: 1.6 }; }); this.vague(1, 3, { joueur: true }, null, 2); this.vague(1, 3, { joueur: true }, null, 0); this.boumT = 1; } if (!T || T.t !== 'duel') return; const c = this.zones[T.z], e = this.soldat(1, 0, 0, { chef: true, tenue: 'decompte', nom: 'Le Décompte', tache: T }); e.p.set((c.x0 + c.x1) / 2, 0, (c.z0 + c.z1) / 2 - 2.5); e.zone = T.z; preparerBoss(this, e); e.face = 0; e.ecran.montrer(98); this.surFinBoss = q => this.chute(q); }
  histoire(dt, c) {
    this.fracas(dt); const T = this.T; if (!T || T.t !== 'duel') return super.histoire(dt, c); const B = this.boss, z = this.zones[T.z], p = this.portes[3], but = this.centres[T.z];
    if (!T.lance) { this.tache = { txt: 'Le trouver', but: V(but.x, 1.8, but.z), rouge: false }; if (this.zi === T.z && this.p.z < z.z1 - 3.2 && !this.mort) { T.lance = true; p.libre = false; p.verrou = true; p.ouvre = 0; this.reprise = { x: (z.x0 + z.x1) / 2, z: z.z1 - 4 }; this.tirs = []; son.jouer('porte', 1); this.basse = false; this.regarde = true; this.escouade = 0; const q = this.centres[2]; this.amis.forEach((e, i) => { e.p.set(q.x - 2 + i * 2, 0, q.z); e.zone = 2; e.ordre = { x: q.x, z: q.z, r: 5 }; }); this.tous.forEach(e => { if (e !== B && e.vie > 0 && e.zone > 2) { e.p.set(q.x, 0, q.z - 6); e.zone = 2; } }); const go = () => this.scenette(['b1', 'b2', 'b3'], () => { B.eveil = true; B.tir = .8; changer(B, 'marche', 2.6); this.sec = .8; son.jouer('colosse', .35); this.titrer('Le Décompte', '', 2.4, 'decompte'); }); const s = this.souvenir; this.souvenir = null; if (s) { this.etat = 'parole'; s(go); } else go(); } return; }
    this.tache = B.m === 'fin' ? null : { txt: 'Vaincre le Décompte', but: B.p.clone().setY(3.3), rouge: true }; }
  etat_parole(dt, c, cam) { const B = this.boss; if (B && this.T && this.T.t === 'duel') { const J = this.p, a = Math.atan2(-(J.x - B.p.x), -(J.z - B.p.z)); if (this.parlant !== 'decompte' || this.dite || B.m === 'fin') this.dite = true; B.face += tour((this.t2 = (this.t2 || 0) + dt) > .9 ? a - B.face : 0) * Math.min(1, dt * 2.6); if (B.m === 'attend') B.ecran.montrer(this.parlant === 'sacha' ? 100 : this.t2 > 1.5 ? 99 : 98); } super.etat_parole(dt, c, cam); }
  chute(B) { this.zoom = false; this.scenette(['b4', 'b5', 'b6'], () => { B.recoit = B.aZero = B.cerveau = null; B.genou = false; const p = B.p.clone().setY(1.2); this.exploser(p, 3, 0, 0, false, false); onde(this, p, 0xff3a18, 9); B.ecran.l.intensity = 0; this.sec = 1.6; son.jouer('colosse', .8); this.frapper(B, 9999, true); const q = this.portes[3]; q.verrou = false; this.portes.forEach(d => { d.libre = true; }); this.suivante(); }); }
}
Object.assign(Prison.prototype, HORLOGE);
