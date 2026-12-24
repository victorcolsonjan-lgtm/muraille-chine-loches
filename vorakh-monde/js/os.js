// Le squelette du léviathan : des formes pleines sculptées par distance, puis mises en maillage.
import { THREE, clamp, lerp, lisse, bruit } from './base.js';
// ---- formes de base : distance à la surface, négative dedans
const H = Math.hypot, smin = (a, b, k) => { const h = clamp(.5 + .5 * (b - a) / k); return lerp(b, a, h) - k * h * (1 - h); }, smax = (a, b, k) => -smin(-a, -b, k);
export const capsule = (x, y, z, a, b, r0, r1 = r0) => { const dx = b[0] - a[0], dy = b[1] - a[1], dz = b[2] - a[2], t = clamp(((x - a[0]) * dx + (y - a[1]) * dy + (z - a[2]) * dz) / (dx * dx + dy * dy + dz * dz)); return H(x - a[0] - dx * t, y - a[1] - dy * t, z - a[2] - dz * t) - lerp(r0, r1, t); };
export const boule = (x, y, z, c, r) => { const u = (x - c[0]) / r[0], v = (y - c[1]) / r[1], w = (z - c[2]) / r[2], k = H(u, v, w); return (k - 1) * Math.min(r[0], r[1], r[2]) * (k < 1 ? 1 : 1); };
export { smin, smax };
// Maillage par « filets de surface » : un sommet par case traversée, normales tirées du volume.
export function filet(f, a, b, p, creux = .5) {
  const nx = Math.ceil((b[0] - a[0]) / p) + 1, ny = Math.ceil((b[1] - a[1]) / p) + 1, nz = Math.ceil((b[2] - a[2]) / p) + 1, V = new Float32Array(nx * ny * nz), id = new Int32Array(nx * ny * nz).fill(-1), P = [], I = [], at = (i, j, k) => (k * ny + j) * nx + i;
  for (let k = 0; k < nz; k++) for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) V[at(i, j, k)] = f(a[0] + i * p, a[1] + j * p, a[2] + k * p);
  for (let k = 0; k < nz - 1; k++) for (let j = 0; j < ny - 1; j++) for (let i = 0; i < nx - 1; i++) { let n = 0, x = 0, y = 0, z = 0; for (let e = 0; e < 12; e++) { const ax = e >> 2, u = e & 1, v = e >> 1 & 1, o = [0, 0, 0]; o[(ax + 1) % 3] = u; o[(ax + 2) % 3] = v; const q = o.slice(); q[ax] = 1; const s = V[at(i + o[0], j + o[1], k + o[2])], t = V[at(i + q[0], j + q[1], k + q[2])]; if (s < 0 === t < 0) continue; const w = s / (s - t); o[ax] = w; x += o[0]; y += o[1]; z += o[2]; n++; } if (n) { id[at(i, j, k)] = P.length / 3; P.push(a[0] + (i + x / n) * p, a[1] + (j + y / n) * p, a[2] + (k + z / n) * p); } }
  for (let k = 1; k < nz - 1; k++) for (let j = 1; j < ny - 1; j++) for (let i = 1; i < nx - 1; i++) { const s = V[at(i, j, k)] < 0; const q = (t, A, B, C, D) => { if (s === t < 0) return; const w = [A, B, C, D].map(c => id[c]); if (w.some(c => c < 0)) return; if (s) I.push(w[0], w[1], w[2], w[0], w[2], w[3]); else I.push(w[0], w[2], w[1], w[0], w[3], w[2]); };
    q(V[at(i + 1, j, k)], at(i, j - 1, k - 1), at(i, j, k - 1), at(i, j, k), at(i, j - 1, k)); q(V[at(i, j + 1, k)], at(i - 1, j, k - 1), at(i - 1, j, k), at(i, j, k), at(i, j, k - 1)); q(V[at(i, j, k + 1)], at(i - 1, j - 1, k), at(i, j - 1, k), at(i, j, k), at(i - 1, j, k)); }
  const N = new Float32Array(P.length), D = new Float32Array(P.length / 3 * 4), e = p * .5; for (let i = 0; i < P.length; i += 3) { const x = P[i], y = P[i + 1], z = P[i + 2]; let u = f(x + e, y, z) - f(x - e, y, z), v = f(x, y + e, z) - f(x, y - e, z), w = f(x, y, z + e) - f(x, y, z - e); const l = H(u, v, w) || 1; u /= l; v /= l; w /= l; N[i] = u; N[i + 1] = v; N[i + 2] = w; D[i / 3 * 4] = clamp(.25 + .75 * f(x + u * creux, y + v * creux, z + w * creux) / creux, .2, 1); D[i / 3 * 4 + 1] = 6; D[i / 3 * 4 + 2] = .5; }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('normal', new THREE.BufferAttribute(N, 3)); g.setAttribute('aD', new THREE.BufferAttribute(D, 4)); g.setIndex(I); return g;
}
// Vertèbre : corps creusé en taille, canal, arc, grande épine penchée vers la queue, apophyses. L'axe est x.
export function vertebre(pas = .17) {
  return filet((x, y, z) => {
    const r = H(y, z), ta = 1.62 - .34 * Math.cos(clamp(x / 1.5, -1, 1) * Math.PI * .5) + bruit(x * 1.4 + 3, y * 1.1 + z) * .10; let d = Math.max(r - ta, Math.abs(x) - 1.62) ; d = smax(r - ta, Math.abs(x) - 1.55, .35);
    d = smax(d, -(H((Math.abs(x) - 2.0) * 1.0, y * .55, z * .55) - .78), .25); // faces creuses
    d = smin(d, capsule(x, y, z, [.1, 1.4, .95], [-.2, 3.0, .35], .52, .42), .4); d = smin(d, capsule(x, y, z, [.1, 1.4, -.95], [-.2, 3.0, -.35], .52, .42), .4);
    d = smax(d, -(H(y - 2.05, z) - .52), .2); // canal
    const s = capsule(x, y, z * 1.5, [0, 2.9, 0], [-1.9, 7.4, 0], .74, .40); d = smin(d, s, .5); d = smin(d, boule(x, y, z, [-1.95, 7.5, 0], [.75, .62, .48]), .4);
    for (const q of [1, -1]) { d = smin(d, capsule(x, y, z, [0, .9, q * 1.2], [-.7, 1.7, q * 3.6], .62, .36), .5); d = smin(d, capsule(x, y, z, [.6, 1.9, q * .8], [1.9, 2.4, q * .95], .36, .26), .3); }
    return d + bruit(x * 2.1 + z, y * 2.1) * .06;
  }, [-3.2, -2.3, -4.4], [2.6, 8.5, 4.4], pas, .45);
}
// Crâne du léviathan, 20 m de long, museau vers -x ; on marche entre ses mâchoires (sol à y = 0).
export function crane() {
  const f = (x, y, z0) => {
    const z = Math.abs(z0); let d = boule(x, y, z, [4.6, 8.6, 0], [6.0, 4.4, 6.0]); // boîte
    d = smin(d, capsule(x, y, z * .80, [2, 8.0, 0], [-10.5, 5.7, 0], 3.9, 2.05), 1.6); // museau
    d = smin(d, capsule(x, y, z, [6, 6.6, 5.0], [-3.5, 6.0, 3.9], 1.05, .85), .8); // pommettes
    d = smin(d, capsule(x, y, z, [2.8, 11.0, 3.3], [-2.4, 9.8, 2.9], .95, .7), .7); // arcades
    d = smin(d, capsule(x, y, z, [8.0, 11.4, 2.4], [15.2, 15.6, 5.2], 1.25, .25), 1.1); d = smin(d, capsule(x, y, z, [8.6, 9.4, 4.4], [14.2, 10.4, 7.6], .95, .2), .9); d = smin(d, capsule(x, y, z, [7, 12.6, 0], [13, 15.0, 0], 1.0, .3), 1.2); // cornes et crête
    d = smax(d, -boule(x, y, z, [-.1, 8.5, 4.4], [2.15, 1.65, 2.6]), .5); // orbites
    d = smax(d, -boule(x, y, z, [6.0, 8.2, 6.2], [2.0, 1.4, 1.7]), .5); // fosses des tempes
    d = smax(d, -boule(x, y, z, [-9.6, 7.5, .95], [1.35, .9, .55]), .3); // narines
    d = smax(d, -Math.max(H((y - 1.0) * .92, z * 1.12) - 4.15, -x - 30), .7); // palais, au-dessus du chemin
    let m = capsule(x, y, z, [6.6, 5.2, 5.5], [5.2, -.4, 5.7], 1.15, 1.2); m = smin(m, capsule(x, y, z, [5.2, -.2, 5.7], [-9.6, -.5, 3.7], 1.25, .85), .9); d = smin(d, m, .5); // mâchoire du bas
    return d + bruit(x * .55 + z0 * .3, y * .55) * .22 + bruit(x * 1.7, y * 1.7 + z0) * .07;
  };
  const g = filet(f, [-13.5, -2.2, -9], [16.5, 17, 9], .34, .9), D = []; for (let i = 0; i < 13; i++) { const t = i / 12, x = lerp(-11.6, 1.4, t), z = lerp(1.5, 4.0, Math.sqrt(t)) + .1; D.push([x, lerp(4.4, 4.6, t), z, (i % 3 ? 1.5 : 2.5) * lerp(1.1, .8, t), 1], [x + .5, .3, lerp(3.45, 5.1, t), (i % 3 === 1 ? 2.1 : 1.3) * lerp(1.1, .7, t), -1]); }
  return [g, D];
}
// Tube souple : points [x, y, z, rayon], section ovale tournée vers l'axe donné.
export function tube(M, L, k = 6, o = {}) {
  const n = o.n || 12, c = new THREE.CatmullRomCurve3(L.map(p => new THREE.Vector3(p[0], p[1], p[2]))), m = o.m || L.length * 5, A = new THREE.Vector3(...(o.axe || [1, 0, 0])), T = new THREE.Vector3(), B = new THREE.Vector3(), N = new THREE.Vector3(), p = new THREE.Vector3(), b = M.P.length / 3, ap = o.plat || 1; M.t = .5;
  for (let i = 0; i <= m; i++) { const u = i / m, q = u * (L.length - 1), j = Math.min(L.length - 2, q | 0), r = lerp(L[j][3], L[j + 1][3], q - j) * (1 + bruit(q * 1.3 + (o.s || 0), o.s || 0) * .10); c.getPoint(u, p); c.getTangent(u, T); B.copy(A).addScaledVector(T, -A.dot(T)).normalize(); N.crossVectors(T, B); for (let l = 0; l <= n; l++) { const a = l / n * Math.PI * 2, ca = Math.cos(a), sa = Math.sin(a), x = B.x * ca * ap + N.x * sa, y = B.y * ca * ap + N.y * sa, z = B.z * ca * ap + N.z * sa; M.P.push(p.x + x * r, p.y + y * r, p.z + z * r); const nx = B.x * ca / ap + N.x * sa, ny = B.y * ca / ap + N.y * sa, nz = B.z * ca / ap + N.z * sa, h = H(nx, ny, nz); M.N.push(nx / h, ny / h, nz / h); M.D.push(o.ao || 1, k, .5, 0); } }
  for (let i = 0; i < m; i++) for (let l = 0; l < n; l++) { const a = b + i * (n + 1) + l, d = a + n + 1; M.I.push(a, a + 1, d, a + 1, d + 1, d); }
}
// Coule une géométrie dans le grand maillage.
export function couler(M, g, mat, k = 6) { const P = g.attributes.position, N = g.attributes.normal, D = g.attributes.aD, b = M.P.length / 3, v = new THREE.Vector3(), nm = new THREE.Matrix3().getNormalMatrix(mat); for (let i = 0; i < P.count; i++) { v.fromBufferAttribute(P, i).applyMatrix4(mat); M.P.push(v.x, v.y, v.z); v.fromBufferAttribute(N, i).applyMatrix3(nm).normalize(); M.N.push(v.x, v.y, v.z); M.D.push(D.getX(i), k, .5, 0); } for (const i of g.index.array) M.I.push(b + i); }
