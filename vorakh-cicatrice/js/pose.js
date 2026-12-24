// Poses et mouvements : on décrit la main, la lame, le buste et les appuis ; bras et jambes sont résolus par cinématique inverse.
// Repère du personnage : x- = sa droite, z+ = devant lui, y = hauteur depuis le sol.
import { THREE, V3, Q4, clamp, lerp } from './base.js';
const v = n => Array.from({ length: n }, () => new V3()), M = new THREE.Matrix4(), QA = new Q4(), QB = new Q4(), E = new THREE.Euler();
const NUL = { b: [0, 0, 0], br: [0, 0, 0], t: [0, 0, 0], h: [0, 0, 0], te: [0, 0, 0], m: [-.3, 1, .2], d: [0, 0, 1], g: [.3, 1, .2], u: 1, pD: [-.15, 0, 0, -.15], pG: [.15, 0, 0, .15] };
export const pose = (o, base) => ({ ...NUL, ...(base || {}), ...o });
// u = 1 : deux mains sur la poignée ; u = 0 : la main gauche va en g.
const cat = (a, b, c, d, t, n) => { const o = []; for (let i = 0; i < n; i++) { const p = a[i], q = b[i], r = c[i], s = d[i], m0 = (r - p) * .5, m1 = (s - q) * .5, t2 = t * t, t3 = t2 * t; o.push((2 * t3 - 3 * t2 + 1) * q + (t3 - 2 * t2 + t) * m0 + (3 * t2 - 2 * t3) * r + (t3 - t2) * m1); } return o; };
const sph = (a, b, t) => { let c = clamp(a[0] * b[0] + a[1] * b[1] + a[2] * b[2], -1, 1); const o = Math.acos(c), s = Math.sin(o); if (s < 1e-3) return a.map((q, i) => lerp(q, b[i], t)); const p = Math.sin((1 - t) * o) / s, q = Math.sin(t * o) / s; return a.map((x, i) => x * p + b[i] * q); };
const uni = d => { const l = Math.hypot(...d) || 1; return d.map(x => x / l); };
export function lireClip(c, t) {
  const K = c.k, n = K.length; if (t <= K[0][0]) return K[0][1]; if (t >= K[n - 1][0]) return K[n - 1][1]; let i = 0; while (t > K[i + 1][0]) i++; const [ta, A, , ] = K[i], [tb, B, e] = K[i + 1]; let s = (t - ta) / (tb - ta); s = e === 1 ? s * s : e === 2 ? 1 - (1 - s) * (1 - s) : e === 3 ? s : s * s * (3 - 2 * s); const Z = K[Math.max(0, i - 1)][1], D = K[Math.min(n - 1, i + 2)][1], o = {}, l = e === undefined;
  for (const k of ['b', 'br', 't', 'h', 'te', 'g', 'pD', 'pG']) o[k] = A[k].map((q, j) => lerp(q, B[k][j], s)); o.m = l ? A.m.map((q, j) => lerp(q, B.m[j], s)) : cat(Z.m, A.m, B.m, D.m, s, 3); o.d = sph(uni(A.d), uni(B.d), s); o.u = lerp(A.u, B.u, s); return o;
}
export const melePose = (A, B, s) => { const o = {}; for (const k of ['b', 'br', 't', 'h', 'te', 'm', 'g', 'pD', 'pG']) o[k] = A[k].map((q, j) => lerp(q, B[k][j], s)); o.d = sph(uni(A.d), uni(B.d), s); o.u = lerp(A.u, B.u, s); return o; };
const [S, T, X, Y, Z, C, F, P, W, G, D] = v(11);
const base = (y, z, q) => { Z.copy(z).addScaledVector(y, -z.dot(y)).normalize(); X.crossVectors(y, Z); return q.setFromRotationMatrix(M.makeBasis(X, y, Z)); };
const mondeQ = (o, q) => o.getWorldQuaternion(q);
// membre à deux os : de l'articulation o vers le point T (monde), coude/genou poussé vers P ; s = +1 si la face avant suit P (genou), -1 (coude)
export function deuxOs(a, b, L1, L2, cible, pole, s, w) {
  a.getWorldPosition(S); C.subVectors(cible, S); let l = C.length(); const e = a.userData.ech || 1, l1 = L1 * e, l2 = L2 * e; C.normalize(); l = clamp(l, Math.abs(l1 - l2) + .02, (l1 + l2) * .9985); const x = (l1 * l1 - l2 * l2 + l * l) / (2 * l), h = Math.sqrt(Math.max(0, l1 * l1 - x * x)); F.copy(pole).addScaledVector(C, -pole.dot(C)).normalize();
  G.copy(S).addScaledVector(C, x).addScaledVector(F, h); D.copy(S).addScaledVector(C, l); // coude, bout
  Y.subVectors(S, G).normalize(); base(Y, W.copy(F).multiplyScalar(s), QA); mondeQ(a.parent, QB).invert(); QA.premultiply(QB); w >= .999 ? a.quaternion.copy(QA) : a.quaternion.slerp(QA, w); a.updateMatrixWorld(true);
  a.parent.updateWorldMatrix(true, false); Y.subVectors(G, D).normalize(); W.copy(F).multiplyScalar(s).addScaledVector(C, .0); base(Y, W, QA); mondeQ(b.parent, QB).invert(); QA.premultiply(QB); w >= .999 ? b.quaternion.copy(QA) : b.quaternion.slerp(QA, w); b.updateMatrixWorld(true);
}
const [Gp, Bd, Wr, Ev, Po, Fo] = v(6), QM = new Q4(), QP = new Q4(), qe = (o, r, w) => { QA.setFromEuler(E.set(r[0], r[1], r[2], 'YXZ')); o.quaternion.slerp(QA, w); };
function main(J, n, cible, dir, w, s, sgn) { // place le poing sur la poignée : axe z de la main le long de dir
  const br = J['bras' + n], av = J['avant' + n], ma = J['main' + n]; br.getWorldPosition(S); Fo.subVectors(cible, S).normalize(); Po.set(sgn * .62, -.70, -.45).applyQuaternion(QP).normalize(); const ech = br.userData.ech || 1;
  for (let i = 0; i < 2; i++) { Y.copy(Fo).multiplyScalar(-1); Z.copy(dir); Y.addScaledVector(Z, -Y.dot(Z)).normalize(); X.crossVectors(Y, Z); QM.setFromRotationMatrix(M.makeBasis(X, Y, Z)); Wr.set(0, -.06 * ech, .02 * ech).applyQuaternion(QM).multiplyScalar(-1).add(cible); br.getWorldPosition(S); // coude approché
    C.subVectors(Wr, S); const l = Math.min(C.length(), .56 * ech); C.normalize(); F.copy(Po).addScaledVector(C, -Po.dot(C)).normalize(); const x = (.09 - .0702) * ech * ech / (2 * Math.max(.1, l)) + l / 2, h = Math.sqrt(Math.max(0, .09 * ech * ech - x * x)); G.copy(S).addScaledVector(C, x).addScaledVector(F, h); Fo.subVectors(Wr, G).normalize(); }
  Ev.copy(Wr); deuxOs(br, av, .30, .265, Ev, Po, -1, w); mondeQ(ma.parent, QB).invert(); QA.copy(QM).premultiply(QB); ma.quaternion.slerp(QA, w); ma.updateMatrixWorld(true);
}
// p : pose ; w : poids du haut du corps ; wj : poids des jambes ; sol(n, x, z) : hauteur du terrain sous un pied
export function appliquer(J, g, p, w, wj, sol, ech = 1, recul = .175) {
  if (wj > 0) { J.bassin.position.lerp(W.set(p.b[0], 1 + p.b[1], p.b[2]), wj); qe(J.bassin, p.br, wj); } qe(J.torse, p.t, w); qe(J.haut, p.h, w); qe(J.tete, p.te, w); g.updateMatrixWorld(true); g.getWorldQuaternion(QP);
  if (wj > 0) for (const [n, k] of [['D', p.pD], ['G', p.pG]]) { Gp.set(k[0], k[1] + .10, k[2]); g.localToWorld(Gp); Gp.y += sol ? clamp(sol(Gp.x, Gp.z), -.4, .4) : 0; Po.set(Math.sin(k[3]) * .8, 0, Math.cos(k[3])).applyQuaternion(QP).normalize(); deuxOs(J['jambe' + n], J['tibia' + n], .44, .40, Gp, Po, 1, wj); QM.setFromEuler(E.set(k[4] || 0, k[3], 0, 'YXZ')).premultiply(QP); mondeQ(J['pied' + n].parent, QB).invert(); J['pied' + n].quaternion.slerp(QM.premultiply(QB), wj); J['pied' + n].updateMatrixWorld(true); }
  if (w <= 0) return; const dy = wj > .5 ? 0 : J.bassin.position.y - 1 - p.b[1] * (1 - wj); Bd.set(...p.d).normalize().applyQuaternion(QP); Gp.set(p.m[0], p.m[1] + dy, p.m[2]); g.localToWorld(Gp); const K = Gp.clone(), B = Bd.clone(); main(J, 'D', K, B, w, 1, -1); J.arme && J.arme.quaternion.slerp(QA.identity(), w);
  // la main gauche suit la poignée réelle, ou son propre but
  Gp.set(p.g[0], p.g[1] + dy, p.g[2]); g.localToWorld(Gp); if (p.u > 0) { (J.arme || J.mainD).getWorldPosition(W); if (!J.arme) W.copy(K); W.addScaledVector(B, -recul * ech); Gp.lerp(W, p.u); } const dg = p.dg ? new V3(...p.dg).applyQuaternion(QP) : B; main(J, 'G', Gp.clone(), dg, w, 1, 1);
}
// ---- Vaelen : les cinq mouvements des planches, et ce qui les relie. Temps en secondes ; préparation, frappe, reprise = 12, 6, 18 images.
const I30 = 1 / 30, G0 = pose({ b: [-.02, -.105, 0], br: [0, -.22, 0], t: [.05, -.06, 0], h: [.04, -.08, 0], te: [0, .34, 0], m: [-.19, 1.24, .36], d: [-.42, .90, -.02], pD: [-.33, 0, -.16, -.62], pG: [.29, 0, .18, .28] });
const A = o => pose(o, G0);
export const POSES = {
  garde: G0,
  repos: A({ b: [0, 0, 0], br: [0, 0, 0], t: [0, .0, 0], h: [0, 0, 0], te: [.06, .0, 0], m: [-.03, 1.235, .345], d: [.0, -1, .05], u: 1, pD: [-.19, 0, .0, -.38], pG: [.19, 0, .04, .38] }), // épée plantée, mains sur la poignée
  genou: A({ b: [0, -.46, -.04], br: [.06, 0, 0], t: [.16, 0, 0], h: [.14, 0, 0], te: [.34, 0, 0], m: [-.03, 1.02, .46], d: [0, -1, .03], pD: [-.15, .02, -.42, -.1, .9], pG: [.17, 0, .28, .15] }),
  parade: A({ b: [.02, -.13, -.05], br: [0, -.36, 0], t: [-.02, -.16, .03], h: [-.03, -.20, .02], te: [.02, .55, 0], m: [-.24, 1.34, .35], d: [-.14, .985, .06], pD: [-.34, 0, -.24, -.7], pG: [.28, 0, .22, .2] }),
  course: A({ t: [.20, .12, 0], h: [.12, .10, 0], te: [-.20, -.14, 0], m: [-.45, 1.00, -.06], d: [.10, -.52, .62], u: 0, g: [.34, 1.24, .20] }),
};
const c = (k, o) => ({ T: k[k.length - 1][0], k, ...o }), W1 = A({ b: [-.05, -.14, -.05], br: [0, -.55, 0], t: [.02, -.40, .02], h: [0, -.42, .03], te: [0, 1.10, 0], m: [-.40, 1.42, -.02], d: [-.35, .30, -.88], pD: [-.32, 0, -.24, -.95], pG: [.27, 0, .24, .2] });
const M1 = A({ b: [.02, -.16, .08], br: [0, .05, 0], t: [.08, .05, 0], h: [.05, .05, 0], te: [0, .05, 0], m: [-.12, 1.36, .56], d: [-.62, .02, .78], pD: [-.32, 0, -.24, -.8], pG: [.27, 0, .34, .2] }), F1 = A({ b: [.07, -.15, .12], br: [0, .50, 0], t: [.06, .34, 0], h: [.02, .34, 0], te: [0, -.75, 0], m: [.28, 1.46, .46], d: [.90, .05, .42], pD: [-.32, 0, -.22, -.4], pG: [.30, 0, .38, .55] }), S1 = A({ b: [.07, -.13, .10], br: [0, .62, 0], t: [.05, .42, 0], h: [.02, .42, 0], te: [0, -1.0, 0], m: [.42, 1.42, .16], d: [.70, .22, -.68], pD: [-.31, 0, -.20, -.35], pG: [.31, 0, .36, .6] });
const M2 = A({ b: [.02, -.17, .14], br: [0, .10, 0], t: [.10, .05, 0], h: [.05, .0, 0], te: [0, .0, 0], m: [.02, 1.18, .58], d: [.35, -.06, .93], pD: [-.31, 0, -.05, -.5], pG: [.31, 0, .30, .5] }), F2 = A({ b: [-.05, -.15, .16], br: [0, -.40, 0], t: [.06, -.30, 0], h: [.0, -.32, 0], te: [0, .75, 0], m: [-.40, 1.30, .40], d: [-.93, .12, .20], pD: [-.31, 0, .30, -.5], pG: [.31, 0, .06, .3] });
const H0 = A({ b: [0, -.02, -.06], br: [-.06, -.14, 0], t: [-.16, -.08, 0], h: [-.18, -.06, 0], te: [.26, .20, 0], m: [-.06, 1.98, .02], d: [-.08, .30, -.95], pD: [-.26, 0, -.28, -.6], pG: [.22, 0, .20, .2] }), H1 = A({ b: [0, -.10, .06], br: [.06, 0, 0], t: [.10, 0, 0], h: [.08, 0, 0], te: [.0, 0, 0], m: [-.03, 1.76, .46], d: [0, .58, .81], pD: [-.28, 0, -.24, -.6], pG: [.24, 0, .34, .2] }), H2 = A({ b: [0, -.27, .14], br: [.24, .05, 0], t: [.26, .05, 0], h: [.24, .05, 0], te: [-.24, 0, 0], m: [.03, .90, .66], d: [.10, -.52, .85], pD: [-.31, 0, -.28, -.7], pG: [.27, 0, .46, .25] });
const E0 = A({ b: [0, -.12, -.10], br: [0, -.5, 0], t: [.05, -.3, 0], h: [0, -.3, 0], te: [0, 1.0, 0], m: [-.34, 1.28, -.02], d: [.12, -.02, 1], pD: [-.3, 0, -.3, -.8], pG: [.26, 0, .24, .1] }), E1 = A({ b: [.02, -.24, .30], br: [.10, .12, 0], t: [.16, .1, 0], h: [.10, .1, 0], te: [-.16, -.2, 0], m: [-.04, 1.20, .78], d: [.03, .0, 1], pD: [-.29, 0, -.34, -.7], pG: [.24, 0, .62, .1] });
export const CLIPS = {
  // 03 — entaille horizontale, arc de 180°
  leger1: c([[0, G0], [.20, W1], [.26, W1], [.32, M1, 3], [.38, F1, 3], [.46, S1, 2], [.66, S1], [.86, G0]], { av: .24, a: [.27, .41], fin: .52, deg: 1, pas: 1.0 }),
  leger2: c([[0, S1], [.16, S1], [.24, F1, 1], [.30, M2, 3], [.37, F2, 3], [.46, A({ ...W1, m: [-.48, 1.32, .06], d: [-.75, .22, -.62] }), 2], [.64, A({ ...W1, m: [-.46, 1.32, .06], d: [-.72, .25, -.62] })], [.84, G0]], { a: [.24, .40], fin: .50, deg: 1.05, pas: .9 }),
  leger3: c([[0, G0], [.20, A({ ...H0, m: [-.26, 1.86, -.04], d: [-.35, .30, -.88] })], [.30, A({ ...H1, m: [-.10, 1.70, .46], d: [-.25, .52, .81] }), 1], [.36, A({ ...M2, m: [.08, 1.20, .60], d: [.25, -.10, .96] }), 3], [.42, A({ ...S1, m: [.30, .98, .42], d: [.62, -.38, .55] }), 3], [.62, A({ ...S1, m: [.32, .98, .36], d: [.68, -.36, .42] })], [.90, G0]], { a: [.28, .43], fin: .60, deg: 1.35, pas: 1.3, lourd: .5 }),
  // 04 — écrasement : 12, 6, 18 images à trente par seconde
  lourd: c([[0, G0], [9 * I30, H0], [12 * I30, H0], [15 * I30, H1, 1], [17 * I30, H2, 3], [25 * I30, A({ ...H2, m: [.03, .88, .64] })], [36 * I30, G0]], { a: [12.6 * I30, 17.4 * I30], choc: 17 * I30, fin: 27 * I30, deg: 2.6, pas: 1.3, lourd: 1 }),
  estoc: c([[0, G0], [.18, E0], [.26, E0], [.34, E1, 3], [.52, E1], [.80, G0]], { a: [.27, .40], fin: .52, deg: 1.5, pas: 2.6, pointe: 1 }), // au sortir d'une course ou d'une esquive
  execution: c([[0, G0], [.30, E0], [.46, E0], [.54, A({ ...E1, m: [-.04, 1.24, .74], d: [.02, .06, 1] }), 3], [1.05, A({ ...E1, m: [-.03, 1.26, .70], d: [.02, .12, 1] })], [1.25, A({ ...E0, m: [-.20, 1.26, .26] }), 1], [1.45, S1, 2], [1.80, G0]], { a: [.46, .60], fin: 1.55, deg: 8, pas: .6, exec: 1 }),
  // 05 — parade et renvoi
  parade: c([[0, G0], [.07, POSES.parade, 2], [.30, POSES.parade], [.46, G0]], { fin: .34 }),
  renvoi: c([[0, POSES.parade], [.07, A({ ...POSES.parade, b: [.02, -.10, -.10], m: [-.12, 1.44, .40], d: [.30, .94, .10], h: [-.06, .10, 0], te: [0, .20, 0] }), 2], [.34, A({ ...POSES.parade, m: [-.14, 1.42, .40], d: [.2, .95, .10] })], [.52, G0]], { fin: .26 }),
  boire: c([[0, G0], [.30, A({ u: 0, g: [.10, 1.50, .30], m: [-.40, 1.02, .16], d: [-.05, -.62, .60], te: [-.24, 0, 0], h: [-.08, .10, 0], b: [0, -.05, 0] })], [1.0, A({ u: 0, g: [.07, 1.62, .27], m: [-.40, 1.02, .16], d: [-.05, -.62, .60], te: [-.34, 0, 0], h: [-.12, .10, 0], b: [0, -.05, 0] })], [1.35, G0]], { fin: 1.2 }),
  touche: c([[0, G0], [.08, A({ b: [0, -.16, -.12], br: [-.05, -.1, 0], t: [-.10, .20, .06], h: [-.16, .26, .10], te: [-.10, -.3, .1], m: [-.28, 1.16, .30], d: [-.60, .72, .25] }), 2], [.42, G0]], { fin: .34 }),
  choute: c([[0, G0], [.16, A({ b: [0, -.40, -.30], br: [-.5, 0, 0], t: [-.2, 0, 0], h: [-.1, 0, 0], te: [.4, 0, 0], u: 0, m: [-.62, 1.0, .10], d: [-.8, .3, .5], g: [.60, 1.0, .0], pD: [-.25, .1, .25, -.3], pG: [.25, .16, .40, .3] }), 2], [.36, A({ b: [0, -.76, -.36], br: [-1.25, 0, 0], t: [-.1, 0, 0], h: [.1, 0, 0], te: [.4, 0, 0], u: 0, m: [-.66, .16, -.40], d: [-.9, .02, .4], g: [.62, .14, -.55], pD: [-.24, .02, .38, -.4], pG: [.24, .02, .42, .4] }), 1], [.80, A({ b: [0, -.76, -.36], br: [-1.25, 0, 0], t: [-.1, 0, 0], h: [.1, 0, 0], te: [.4, 0, 0], u: 0, m: [-.66, .16, -.40], d: [-.9, .02, .4], g: [.62, .14, -.55], pD: [-.24, .02, .38, -.4], pG: [.24, .02, .42, .4] })], [1.25, POSES.genou], [1.6, G0]], { fin: 1.45 }),
  mort: c([[0, G0], [.5, A({ ...POSES.genou, te: [.5, 0, 0], h: [.2, 0, 0] })], [1.5, A({ ...POSES.genou, te: [.6, 0, 0], h: [.28, 0, 0], t: [.22, 0, 0] })], [2.3, A({ b: [0, -.80, .10], br: [1.38, .2, 0], t: [.1, 0, 0], h: [.05, 0, 0], te: [-.1, .7, 0], u: 0, m: [-.55, .10, .72], d: [-.4, .0, .9], g: [.48, .10, .80], pD: [-.20, .06, -.68, -.3, 1.3], pG: [.20, .06, -.70, .3, 1.3] }), 1]], { fin: 9 }),
};
// ---- créatures à forme humaine : une arme, l'autre main libre
const E0_ = pose({ b: [0, -.10, .02], br: [.05, -.2, 0], t: [.14, 0, 0], h: [.12, 0, 0], te: [-.12, .2, 0], u: 0, m: [-.42, 1.06, .26], d: [-.12, .55, .80], g: [.40, 1.08, .34], dg: [0, .4, .9], pD: [-.22, 0, -.16, -.5], pG: [.22, 0, .18, .25] }), e_ = o => pose(o, E0_);
export const GARDE_E = E0_, PORT_E = e_({ m: [-.36, .92, .10], d: [-.05, -.30, .95], g: [.34, .95, .12] });
const w1 = e_({ b: [-.03, -.10, -.06], br: [0, -.5, 0], t: [.02, -.3, 0], h: [0, -.35, 0], te: [0, .9, 0], m: [-.46, 1.72, -.06], d: [-.25, .75, -.60], g: [.30, 1.2, .42] }), f1 = e_({ b: [.03, -.20, .16], br: [.1, .35, 0], t: [.2, .25, 0], h: [.14, .25, 0], te: [-.1, -.5, 0], m: [.06, .95, .58], d: [.5, -.45, .74], g: [.42, 1.0, -.10], pG: [.22, 0, .40, .2] });
const w2 = e_({ br: [0, -.6, 0], t: [.05, -.35, 0], h: [0, -.4, 0], te: [0, 1.0, 0], m: [-.55, 1.30, -.10], d: [-.80, .10, -.58], g: [.24, 1.15, .40] }), f2 = e_({ b: [.03, -.16, .14], br: [.05, .4, 0], t: [.12, .3, 0], h: [.05, .35, 0], te: [0, -.7, 0], m: [.22, 1.20, .50], d: [.86, .0, .50], g: [.48, 1.05, -.12], pG: [.22, 0, .36, .2] });
const w3 = e_({ b: [0, -.02, -.10], br: [-.08, 0, 0], t: [-.2, 0, 0], h: [-.2, 0, 0], te: [.3, 0, 0], m: [-.16, 1.98, -.06], d: [0, .35, -.93], g: [.14, 1.90, .0], u: .0 }), f3 = e_({ b: [0, -.30, .20], br: [.25, 0, 0], t: [.3, 0, 0], h: [.25, 0, 0], te: [-.3, 0, 0], m: [-.06, .78, .62], d: [0, -.35, .93], g: [.18, .80, .52], pG: [.2, 0, .46, .2] });
export const CLIPS_E = {
  taille: c([[0, E0_], [.42, w1], [.56, w1], [.64, f1, 3], [.92, f1], [1.2, E0_]], { sig: .30, a: [.57, .70], fin: 1.05, pas: 1.1 }),
  revers: c([[0, E0_], [.36, w2], [.50, w2], [.58, f2, 3], [.86, f2], [1.12, E0_]], { sig: .24, a: [.51, .64], fin: 1.0, pas: 1.0 }),
  double: c([[0, E0_], [.36, w2], [.48, w2], [.56, f2, 3], [.72, f2], [.86, w1], [.98, w1], [1.06, f1, 3], [1.36, f1], [1.6, E0_]], { sig: .22, a: [.49, .61], a2: [.99, 1.11], fin: 1.45, pas: 1.6 }),
  ecrase: c([[0, E0_], [.55, w3], [.80, w3], [.90, f3, 3], [1.40, f3], [1.75, E0_]], { sig: .45, a: [.82, .95], fin: 1.65, pas: 1.3, rouge: 1, choc: .9 }),
  jette: c([[0, E0_], [.50, w1], [.66, w1], [.76, f1, 3], [1.0, f1], [1.3, E0_]], { sig: .40, lance: .70, fin: 1.2, pas: 0 }),
  touche: c([[0, E0_], [.07, e_({ b: [0, -.14, -.16], br: [-.1, .3, 0], t: [-.18, .25, .1], h: [-.25, .3, .14], te: [-.2, -.4, .2], m: [-.52, 1.12, .0], d: [-.6, .3, .6], g: [.55, 1.2, .0] }), 2], [.44, E0_]], { fin: .40 }),
  chancelle: c([[0, E0_], [.15, e_({ b: [0, -.24, -.12], br: [.2, .2, 0], t: [.35, .1, 0], h: [.35, .1, 0], te: [.4, .2, .1], m: [-.38, .72, .20], d: [-.2, -.5, .84], g: [.30, .74, .30] }), 2], [2.3, e_({ b: [0, -.26, -.12], br: [.2, .1, 0], t: [.38, 0, 0], h: [.36, 0, 0], te: [.45, .0, -.1], m: [-.36, .70, .22], d: [-.2, -.5, .84], g: [.30, .72, .32] })], [2.6, E0_]], { fin: 2.5 }),
  mort: c([[0, E0_], [.18, e_({ b: [0, -.2, -.2], br: [-.3, .4, .1], t: [-.3, .2, 0], h: [-.3, .3, .1], te: [-.4, .3, .2], m: [-.7, 1.2, -.1], d: [-.8, .4, .3], g: [.6, 1.3, -.1] }), 2], [.75, e_({ b: [0, -.84, -.42], br: [-1.4, .3, 0], t: [-.05, 0, 0], h: [.05, 0, 0], te: [-.1, .4, .1], m: [-.72, .10, -.62], d: [-.9, .0, .3], g: [.6, .10, -.75], pD: [-.24, .04, .34, -.6, -.6], pG: [.22, .04, .44, .5, -.6] }), 1], [3, e_({ b: [0, -.86, -.42], br: [-1.45, .3, 0], t: [0, 0, 0], h: [.0, 0, 0], te: [-.1, .4, .1], m: [-.72, .06, -.62], d: [-.9, .0, .3], g: [.6, .06, -.75], pD: [-.24, .04, .34, -.6, -.6], pG: [.22, .04, .44, .5, -.6] })]], { fin: 9 }),
};
