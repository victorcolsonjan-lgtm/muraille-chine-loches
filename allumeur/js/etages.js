// Les étages. Le jeu (chemins, tirs, collisions) se calcule à plat ; ici on donne une hauteur à chaque point du sol,
// et tout ce qui se voit est soulevé d'autant : salles hautes ou basses, escaliers, galeries et estrades.
import * as THREE from '../lib/three.module.min.js';
import { Coque, matieresDedans, braise } from './forge.js';
const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z), long = z => z.z1 - z.z0 >= z.x1 - z.x0, PENTE = .42, MAX = 4.6;

// ---- une hauteur par salle ; les coursives droites entre deux salles deviennent des escaliers
export function niveler(plan, h = Math.random) {
  if (plan.niveaux) return plan; const Zs = plan.zones, bouts = Zs.map((z, i) => { if (z.t !== 'couloir') return null; const P = plan.portes.filter(p => p.a === i || p.b === i), L = long(z), a = P.filter(p => L ? p.axe === 'z' && Math.abs(p.z - z.z0) < .01 : p.axe === 'x' && Math.abs(p.x - z.x0) < .01), b = P.filter(p => L ? p.axe === 'z' && Math.abs(p.z - z.z1) < .01 : p.axe === 'x' && Math.abs(p.x - z.x1) < .01); return P.length === 2 && a.length === 1 && b.length === 1 ? { a: a[0].a === i ? a[0].b : a[0].a, b: b[0].a === i ? b[0].b : b[0].a, m: Math.min(MAX, (L ? z.z1 - z.z0 : z.x1 - z.x0) * PENTE) } : null; });
  bouts.forEach((e, i) => { if (e && (bouts[e.a] || bouts[e.b])) bouts[i] = null; });
  const G = Zs.map((_, i) => i), tete = i => G[i] === i ? i : G[i] = tete(G[i]); for (const p of plan.portes) if (!bouts[p.a] && !bouts[p.b]) G[tete(p.a)] = tete(p.b);
  const E = bouts.filter(Boolean).map(e => ({ a: tete(e.a), b: tete(e.b), m: e.m })); let Y = null;
  for (let essai = 0; essai < 240 && !Y; essai++) { const f = essai < 160 ? 1 : .5, y = { [tete(0)]: 0 }, file = [tete(0)]; while (file.length) { const n = file.shift(); for (const e of E) { const o = e.a === n ? e.b : e.b === n ? e.a : null; if (o === null || y[o] !== undefined) continue; const s = h() < .5 ? -1 : 1, d = e.m * f * (.62 + h() * .38); y[o] = Math.max(-9, Math.min(9, y[n] + s * d)); if (Math.abs(y[o] - y[n]) < 1) y[o] = y[n] - s * d; file.push(o); } } if (E.every(e => Math.abs(y[e.a] - y[e.b]) <= e.m + .01)) Y = y; }
  if (!Y) return plan; Zs.forEach((z, i) => { const e = bouts[i]; if (e) { z.ya = Y[tete(e.a)]; z.yb = Y[tete(e.b)]; if (Math.abs(z.ya - z.yb) > .3) z.pente = z.yb - z.ya; } else z.ya = z.yb = Y[tete(i)] ?? 0; }); plan.niveaux = true; return plan;
}
const base = (z, x, w) => { if (z.ya === z.yb) return z.ya || 0; const k = long(z) ? (w - z.z0) / (z.z1 - z.z0) : (x - z.x0) / (z.x1 - z.x0); return z.ya + (z.yb - z.ya) * Math.max(0, Math.min(1, k)); };
// hauteur ajoutée dans la salle : estrade, galerie, marches
export const surplus = (z, x, w) => { if (z.hauts) for (const e of z.hauts) if (x >= e.x0 && x <= e.x1 && w >= e.z0 && w <= e.z1) { if (e.y1 === undefined) return e.y; const k = e.axe === 'z' ? (w - e.z0) / (e.z1 - e.z0) : (x - e.x0) / (e.x1 - e.x0); return e.y + (e.y1 - e.y) * k; } return 0; };
export function poserNiveaux(I) {
  if (I.ami || I.relief) return; const Zs = I.zones; let der = 0;
  I.niv = (x, w) => { for (const m of [0, 1.3]) { const q = Zs[der]; if (x >= q.x0 - m && x <= q.x1 + m && w >= q.z0 - m && w <= q.z1 + m) return base(q, x, w) + surplus(q, x, w); for (let i = 0; i < Zs.length; i++) { const z = Zs[i]; if (x >= z.x0 - m && x <= z.x1 + m && w >= z.z0 - m && w <= z.z1 + m) { der = i; return base(z, x, w) + surplus(z, x, w); } } } return 0; };
}
// vecteur à plat de b vers b + q : corrigé pour que le trait, une fois soulevé, soit bien droit
export const droit = (I, b, q) => { if (I.niv) q.y += I.niv(b.x + q.x, b.z + q.z) - I.niv(b.x, b.z); return q; };

// ---- le décor fixe
export function matriceDe(z) { const m = new THREE.Matrix4(), L = long(z), a = (z.yb - z.ya) / (L ? z.z1 - z.z0 : z.x1 - z.x0); m.elements[L ? 9 : 1] = a; m.elements[13] = z.ya - a * (L ? z.z0 : z.x0); return m; }
export function dresser(I) { // à la fin de la construction
  if (!I.niv) return; for (const z of I.zones) { if (z.pente) marches(I, z); z.g.matrixAutoUpdate = false; z.g.matrix.copy(matriceDe(z)); z.g.matrixWorldNeedsUpdate = true; if (z.pente) for (const o of z.g.children) if (o.userData.droit) { o.matrixAutoUpdate = false; o.matrix.copy(z.g.matrix).invert(); }
    if (z.hauts) for (const o of z.g.children) if (o.position.lengthSq() && !o.userData.pose) o.position.y += surplus(z, o.position.x, o.position.z); }
  for (const p of I.portes) p.g.position.y = I.niv(p.x, p.z);
}
let LISERE = null;
function marches(I, z) { // de vraies marches, un nez lumineux, une main courante de chaque côté
  const c = new Coque(2.2), l = new Coque(1), L = long(z), T = L ? z.z1 - z.z0 : z.x1 - z.x0, D = z.yb - z.ya, n = Math.max(3, Math.round(Math.abs(D) / .2)), W = (L ? z.x1 - z.x0 : z.z1 - z.z0) - .5, m = L ? (z.x0 + z.x1) / 2 : (z.z0 + z.z1) / 2, o = L ? z.z0 : z.x0, B = (k, u, y, la, h, p, t) => L ? k.boite(m, y, o + u, la, h, p, t) : k.boite(o + u, y, m, p, h, la, t); c.rond = .2; c.mince = .1;
  for (let i = 0; i < n; i++) { const u = (i + .5) * T / n, y = z.ya + D * (i + .5) / n, s = Math.sign(D); B(c, u, y - .11, W, .22, T / n + .06, i % 2 ? .9 : 1.05); B(c, u - s * (T / n / 2 - .03), y - .02, W, .05, .07, .5); if (i % 2 === 0) B(l, u - s * (T / n / 2 + .02), y - .05, W * .82, .022, .03, 1); }
  const M = matieresDedans(), a = c.finir(I.matS ? M.sol : M.sol), b = l.finir(LISERE ??= braise(0xffd9a0, 1.4)); LISERE.userData.un = true; a.receiveShadow = true; for (const q of [a, b]) { q.userData.droit = true; z.g.add(q); }
  const d = new Coque(2.2); d.rond = .4; for (const s of [-1, 1]) { const w = s * (W / 2 - .12); for (const y of [.95, .52]) L ? d.capsule(m + w, y, o + T / 2, y > .8 ? .045 : .028, T - .5, 1.5, 'z', 10) : d.capsule(o + T / 2, y, m + w, y > .8 ? .045 : .028, T - .5, 1.5, 'x', 10); const k = Math.round(T / 1.6); for (let i = 0; i <= k; i++) { const u = .3 + i * (T - .6) / k; L ? d.capsule(m + w, .48, o + u, .032, .96, 1.2, 'y', 8) : d.capsule(o + u, .48, m + w, .032, .96, 1.2, 'y', 8); } }
  z.g.add(d.finir(I.matS && I.matS.or || M.meuble));
}
// galerie le long d'un mur : plancher surélevé, garde-corps, un escalier à chaque bout (ou à un seul)
export function galerie(I, z, n, { p = 3.6, y = 2, deux = true, bord = 1.2, W = 2.2 } = {}) {
  const ns = n === 'n' || n === 's', A = ns ? z.x0 : z.z0, B = ns ? z.x1 : z.z1, lm = y / .5, a = A + bord + lm, b = deux ? B - bord - lm : B - .45; if (b - a < 5) return false;
  const f = n === 'n' ? z.z0 : n === 's' ? z.z1 : n === 'o' ? z.x0 : z.x1, s = n === 'n' || n === 'o' ? 1 : -1, v = (u0, u1, q0, q1) => { const w0 = Math.min(f + s * q0, f + s * q1), w1 = Math.max(f + s * q0, f + s * q1); return ns ? { x0: u0, x1: u1, z0: w0, z1: w1 } : { x0: w0, x1: w1, z0: u0, z1: u1 }; };
  // rien ne doit déjà être là, ni une porte
  const R = v(A, B, 0, p + 1.4), i = I.zones.indexOf(z); if (I.portes.some(q => (q.a === i || q.b === i) && q.x > R.x0 - .1 && q.x < R.x1 + .1 && q.z > R.z0 - .1 && q.z < R.z1 + .1)) return false;
  const H = z.hauts ??= [], ax = ns ? 'x' : 'z'; H.push({ ...v(a, b, 0, p), y }, { ...v(a - lm, a, p - W, p), y: 0, y1: y, axe: ax }); if (deux) H.push({ ...v(b, b + lm, p - W, p), y, y1: 0, axe: ax });
  const mur = (u0, u1, q0, q1, h) => I.murs.push({ ...v(u0, u1, q0, q1), h, fin: true }); mur(a, b, p - .06, p + .06, 1); mur(a - .06, a + .06, 0, p - W, 1); mur(a - lm, a, p - .06, p + .06, .9); mur(a - lm, a, p - W - .06, p - W + .06, .9); if (deux) { mur(b - .06, b + .06, 0, p - W, 1); mur(b, b + lm, p - .06, p + .06, .9); mur(b, b + lm, p - W - .06, p - W + .06, .9); }
  // dessin
  const d = new Coque(2.4), l = new Coque(1), o = new Coque(2), m = (u, q, h, lu, lq, lh, t, k = d) => ns ? k.boite(u, h, f + s * q, lu, lh, lq, t) : k.boite(f + s * q, h, u, lq, lh, lu, t), bar = (u0, h0, u1, h1, q, r = .04) => { const n2 = Math.max(1, Math.round(Math.abs(u1 - u0) / 1.7)); for (const e of [.98, .55]) { const P = (u, h) => ns ? V(u, h + e, f + s * q) : V(f + s * q, h + e, u); tige(o, P(u0, h0), P(u1, h1), e > .8 ? r : r * .65); } for (let k = 0; k <= n2; k++) { const u = u0 + (u1 - u0) * k / n2, h = h0 + (h1 - h0) * k / n2; ns ? o.capsule(u, h + .49, f + s * q, .03, .98, 1, 'y', 8) : o.capsule(f + s * q, h + .49, u, .03, .98, 1, 'y', 8); } }, trav = (u, q0, q1) => { for (const e of [.98, .55]) { const P = q => ns ? V(u, y + e, f + s * q) : V(f + s * q, y + e, u); tige(o, P(q0), P(q1), e > .8 ? .04 : .026); } };
  o.rond = .4; d.rond = .16; d.mince = .12; const N = Math.round((b - a) / 2); for (let k = 0; k < N; k++) m(a + (k + .5) * (b - a) / N, p / 2, y - .07, (b - a) / N - .03, p - .02, .14, k % 2 ? .85 : 1.05); m((a + b) / 2, p - .1, y - .2, b - a, .24, .42, 1.25);
  // dessous : panneaux en retrait, contreforts, lumière rasante
  m((a + b) / 2, p - .55, y / 2 - .1, b - a - .1, .2, y - .2, .55); for (let k = 0; k <= N; k += 2) m(a + .12 + k * (b - a - .24) / N, p - .3, (y - .3) / 2, .26, .42, y - .3, 1.15); m((a + b) / 2, p - .32, y - .43, b - a - .5, .05, .04, 1, l); m((a + b) / 2, p + .03, y - .03, b - a - .1, .03, .03, 1, l);
  bar(a, y, b, y, p); if (p - W > .4) { trav(a, .1, p - W); if (deux) trav(b, .1, p - W); }
  for (const [u0, u1] of deux ? [[a - lm, a], [b + lm, b]] : [[a - lm, a]]) { const k = Math.round(y / .2); for (let j = 0; j < k; j++) { const u = u0 + (u1 - u0) * (j + .5) / k, h = y * (j + 1) / k; m(u, p - W / 2, h - .1, lm / k + .05, W - .1, .1, j % 2 ? .9 : 1.05); if (j % 2) m(u - Math.sign(u1 - u0) * (lm / k / 2 + .03), p - W / 2, h - .07, .025, W * .8, .02, 1, l); } for (const q of [p - .05, p - W + .05]) { const P = h => (u => ns ? V(u, h, f + s * q) : V(f + s * q, h, u)); tige(d, P(.02)(u0), P(y - .12)(u1), .1); bar(u0, 0, u1, y, q); } }
  const M = matieresDedans(); for (const [c, mt, om] of [[d, M.meuble, 1], [o, I.matS && I.matS.or || M.meuble, 0], [l, LISERE ??= braise(0xffd9a0, 1.4), 0]]) { const g = c.finir(mt); g.castShadow = !!om; g.receiveShadow = !!om; g.userData.pose = true; z.g.add(g); } LISERE.userData.un = true; z.galerie = n; z.mil = null; return { u: [a, b], y, p, n, v, f, s, ns };
}
const tige = (c, a, b, r) => { const d = b.clone().sub(a), g = new THREE.CapsuleGeometry(r, d.length(), 3, 8), q = new THREE.Quaternion().setFromUnitVectors(V(0, 1, 0), d.normalize()), e = new THREE.Euler().setFromQuaternion(q), m = a.clone().add(b).multiplyScalar(.5); c.geo(g, m.x, m.y, m.z, 1, { rx: e.x, ry: e.y, rz: e.z }); };
// ce qui a été posé à plat sur une galerie est monté avec elle
export function monter(z, coques) { if (!z.hauts) return; for (const c of coques) for (let i = c.pris || 0; i < c.p.length; i += 9) { const x = (c.p[i] + c.p[i + 3] + c.p[i + 6]) / 3, w = (c.p[i + 2] + c.p[i + 5] + c.p[i + 8]) / 3, y = Math.max(c.p[i + 1], c.p[i + 4], c.p[i + 7]); if (y > z.h - 1.6) continue; const k = surplus(z, x, w); if (k) for (const j of [1, 4, 7]) c.p[i + j] += k; } for (const e of z.ecrans || []) e.m.elements[13] += surplus(z, e.m.elements[12], e.m.elements[14]); }

// ---- ce qui bouge : soulevé juste pour l'image, reposé avant le calcul suivant
export function deplier(I, cam) { if (!I.leves) return; for (const [o, d] of I.leves) o.position.y -= d; I.leves = null; cam.position.y -= I.levCam; }
export function plier(I, cam) {
  if (!I.niv || I.jete) return; const L = I.leves = [], N = I.niv, h = N(I.p.x, I.p.z); for (const o of I.scene.children) { if (o.isInstancedMesh || o.userData.fixe) continue; const p = o.position, d = o === I.ombre || o === I.ombre.target || o === I.meteo ? h : p.x || p.z ? N(p.x, p.z) : 0; if (d) { p.y += d; L.push([o, d]); } }
  I.levCam = N(cam.position.x, cam.position.z); cam.position.y += I.levCam; cam.updateMatrixWorld();
}
