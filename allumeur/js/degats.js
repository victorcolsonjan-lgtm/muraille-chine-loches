// Ce que le combat laisse derrière lui : brûlures aux murs, éclats, plaques d'armure, barils qui sautent.
import * as THREE from '../lib/three.module.min.js';
import { Coque, matieresDedans, braise } from './forge.js';
import * as son from './son.js';
const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z), M = new THREE.Matrix4(), Q = new THREE.Quaternion(), P = V(), E = V(), C = new THREE.Color(), HAUT = V(0, 0, 1), R = Math.random;
let BRULE = null; const brule = () => BRULE ??= (() => { const c = document.createElement('canvas'); c.width = c.height = 128; const g = c.getContext('2d'); const d = g.createRadialGradient(64, 64, 2, 64, 64, 60); d.addColorStop(0, 'rgba(6,5,5,.95)'); d.addColorStop(.3, 'rgba(12,10,9,.75)'); d.addColorStop(.65, 'rgba(20,16,14,.28)'); d.addColorStop(1, 'rgba(20,16,14,0)'); g.fillStyle = d; g.fillRect(0, 0, 128, 128); g.strokeStyle = 'rgba(8,7,6,.5)'; for (let i = 0; i < 16; i++) { const a = R() * 6.28, l = 26 + R() * 32; g.lineWidth = 1 + R() * 3; g.beginPath(); g.moveTo(64 + Math.cos(a) * 9, 64 + Math.sin(a) * 9); g.lineTo(64 + Math.cos(a) * l, 64 + Math.sin(a) * l); g.stroke(); } return new THREE.CanvasTexture(c); })();
export class Degats {
  constructor(I) {
    this.I = I; this.barils = []; this.l = []; this.k = 0; this.attente = [];
    this.nm = I.petit ? 40 : 90; this.np = I.petit ? 60 : 130;
    this.m = new THREE.InstancedMesh(new THREE.PlaneGeometry(1, 1), new THREE.MeshBasicMaterial({ map: brule(), transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4 }), this.nm);
    this.p = new THREE.InstancedMesh(new THREE.CylinderGeometry(.62, .4, 1, 5), new THREE.MeshStandardMaterial({ roughness: .55, metalness: .35 }), this.np);
    this.p.setColorAt(0, C.set(0xffffff)); for (const q of [this.m, this.p]) { q.count = 0; q.frustumCulled = false; I.scene.add(q); } this.m.renderOrder = 1;
  }
  marque(p, n, s) { M.compose(P.copy(p).addScaledVector(n, .035), Q.setFromUnitVectors(HAUT, n).multiply(new THREE.Quaternion().setFromAxisAngle(HAUT, R() * 6.28)), E.set(s, s, s)); this.m.setMatrixAt(this.k % this.nm, M); this.k++; this.m.count = Math.min(this.k, this.nm); this.m.instanceMatrix.needsUpdate = true; }
  // un tir finit sa course : la paroi garde la trace, un peu de matière saute
  tir(p, v, ami) {
    const I = this.I, d = v.clone().normalize(); if (ami) for (const b of this.barils) if (!b.fini && Math.hypot(b.x - p.x, b.z - p.z) < .95 && p.y < 1.5) { if (--b.vie <= 0) this.sauter(b); return; }
    const a = p.clone(); for (let i = 0; i < 8; i++) { a.addScaledVector(d, .05); if (I.obstacle(a.x, a.y, a.z)) break; } const i = I.zoneDe(p.x, p.z), z = I.zones[i], n = V();
    if (z && !I.relief && !(I.murs || []).some(m => a.y < m.h && a.x > m.x0 - .02 && a.x < m.x1 + .02 && a.z > m.z0 - .02 && a.z < m.z1 + .02)) { const l = [[a.y, 0, 1, 0], ...(z.roche ? [] : [[a.x - z.x0, 1, 0, 0], [z.x1 - a.x, -1, 0, 0], [a.z - z.z0, 0, 0, 1], [z.z1 - a.z, 0, 0, -1]])].sort((x, y) => x[0] - y[0])[0]; const porte = l[2] === 0 && (I.portes || []).some(q => Math.hypot(q.x - a.x, q.z - a.z) < 1.9), ouvre = l[2] === 0 && z.ouvre && { o: 1, e: -1 }[z.ouvre] === l[1] && l[1] || l[2] === 0 && z.ouvre && { n: 1, s: -1 }[z.ouvre] === l[3] && l[3]; if (l[0] < .4 && !porte && !ouvre) { n.set(l[1], l[2], l[3]); const q = a.clone().addScaledVector(n, -l[0]); this.marque(q, n, .3 + R() * .22); } }
    if (!n.lengthSq()) n.copy(d).negate(); if (p.distanceToSquared(I.p) < 500) for (let k = 0; k < (I.petit ? 2 : 3); k++) this.morceau(p, n.clone().multiplyScalar(1.5 + R() * 2.5), .025 + R() * .045, 0x6a7078, 1.1);
  }
  morceau(p, v, s, c, t = 2.6) { if (this.l.length >= this.np) this.l.shift(); this.l.push({ p: p.clone(), v: v.add(V((R() - .5) * 2.6, R() * 2.4, (R() - .5) * 2.6)), s: [s * (.7 + R()), s * (.3 + R() * .4), s * (.8 + R())], a: V(R() - .5, R() - .5, R() - .5).normalize(), r: R() * 6, w: 6 + R() * 12, t, c }); }
  // un soldat tombe : des plaques se détachent
  armure(e, fort) { const I = this.I, de = V(e.p.x - I.p.x, 0, e.p.z - I.p.z); if (de.lengthSq() > 900) return; de.normalize(); const c = (e.camp === 2 ? [0x3a4a38, 0x222a22, 0x6a7a50] : [0x2a2c32, 0x15171b, 0x7a1c18]), n = (I.petit ? 5 : 8) + (fort ? 5 : 0); for (let k = 0; k < n; k++) this.morceau(V(e.p.x, .8 + R() * .8, e.p.z), de.clone().multiplyScalar(1 + R() * 3.4), .09 + R() * .11, c[k % 3], 3.2); }
  explosion(p, r) { const i = this.I.zoneDe(p.x, p.z); if (i >= 0 && !this.I.relief && p.y < 2.2) this.marque(V(p.x, 0, p.z), V(0, 1, 0), r * 1.1); for (let k = 0; k < (this.I.petit ? 9 : 18); k++) this.morceau(p, V((R() - .5) * 9, 2 + R() * 4, (R() - .5) * 9), .05 + R() * .12, k % 3 ? 0x33363c : 0x6a5040, 2.4); for (const b of this.barils) if (!b.fini && Math.hypot(b.x - p.x, b.z - p.z) < r * .85) this.attente.push([.12 + R() * .2, b]); }
  baril(z, x, w) { const g = new THREE.Group(), c = new Coque(1.6), l = new Coque(1); c.tube(0, .58, 0, .36, .36, 1.1, 18, 1, 'y'); for (const y of [.08, .4, .78, 1.1]) c.tube(0, y, 0, .395, .395, .07, 18, .45, 'y'); c.tube(0, 1.17, 0, .1, .1, .1, 10, 1.6, 'y'); g.add(c.finir(BARIL ??= matieresDedans().meuble.clone())); BARIL.color.set(0xc8321a); l.tube(0, .59, 0, .368, .368, .1, 18, 1, 'y'); g.add(l.finir(LUEUR ??= braise(0xff9a20, 1.5))); g.traverse(m => { m.castShadow = !this.I.petit; }); g.position.set(x, 0, w); z.g.add(g); const mur = { x0: x - .36, x1: x + .36, z0: w - .36, z1: w + .36, h: 1.2 }; this.I.murs.push(mur); this.barils.push({ x, z: w, g, mur, vie: 2 }); }
  sauter(b) { if (b.fini) return; b.fini = true; b.g.visible = false; const I = this.I, i = I.murs.indexOf(b.mur); if (i >= 0) I.murs.splice(i, 1); const G = I.G; if (G) { const c = I.case(b.x, b.z); for (const q of [c, c - 1, c + 1, c - G.w, c + G.w]) if (q >= 0 && q < G.l.length) { const x = G.x0 + q % G.w + .5, w = G.z0 + Math.floor(q / G.w) + .5; if (I.libreEn(x, w, .46)) G.l[q] = 1; } I.cache.clear(); } const p = V(b.x, .8, b.z); I.exploser(p, 4.4, 120, -1, true); }
  avancer(dt) {
    this.attente = this.attente.filter(a => { a[0] -= dt; if (a[0] > 0) return true; this.sauter(a[1]); return false; });
    let k = 0; this.l = this.l.filter(e => (e.t -= dt) > 0); for (const e of this.l) { if (!e.pose) { e.v.y -= 12 * dt; e.p.addScaledVector(e.v, dt); e.r += e.w * dt; const y = this.I.relief ? this.I.relief(e.p.x, e.p.z) : 0; if (e.p.y < y + .03) { e.p.y = y + .03; e.v.y *= -.38; e.v.x *= .55; e.v.z *= .55; e.w *= .5; if (Math.abs(e.v.y) < .5) e.pose = true; } } const s = Math.min(1, e.t * 3); M.compose(e.p, Q.setFromAxisAngle(e.a, e.r), E.set(e.s[0] * s, e.s[1] * s, e.s[2] * s)); this.p.setMatrixAt(k, M); this.p.setColorAt(k++, C.set(e.c)); }
    this.p.count = k; this.p.visible = k > 0; if (k) { this.p.instanceMatrix.needsUpdate = true; this.p.instanceColor.needsUpdate = true; }
  }
}
let BARIL = null, LUEUR = null;
