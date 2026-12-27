// La forge : tous les vaisseaux sont bâtis ici, plaque par plaque. L'avant est vers -Z.
import * as THREE from '../lib/three.module.min.js';
import { image, photo } from './photos.js';
import { DETAILS } from './campagne/escadres.js';
let graine = 7; export const semer = s => { graine = s; }; export const al = (a = 1, b = 0) => { graine = (graine * 16807) % 2147483647; return b + (a - b) * (graine / 2147483647); };

// brouillons réutilisés, et moules des formes qui reviennent souvent
const TA = new Float64Array(6000), TN = new Float64Array(6000), GM = new THREE.Matrix4(), GV = new THREE.Vector3(), GS = new THREE.Vector3(), GQ = new THREE.Quaternion(), GE = new THREE.Euler(), GN = new THREE.Matrix3(), GN2 = new THREE.Matrix3(), MOULES = new Map();
const moule = (k, f) => { let g = MOULES.get(k); if (!g) { if (MOULES.size > 400) MOULES.clear(); g = f(); if (g.index) g = g.toNonIndexed(); MOULES.set(k, g); } return g; };
export class Coque { // rassemble des centaines de pièces en un seul maillage
  constructor(pas) { this.p = []; this.n = []; this.t = []; this.c = []; this.pas = pas; this.m = new THREE.Matrix4(); }
  tri(a, b, c, teinte) {
    const e = b.clone().sub(a), f = c.clone().sub(a), n = e.cross(f).normalize(); const A = Math.abs(n.x), B = Math.abs(n.y), D = Math.abs(n.z);
    for (const q of [a, b, c]) { this.p.push(q.x, q.y, q.z); this.n.push(n.x, n.y, n.z); this.c.push(teinte, teinte, teinte); const [s, t] = B >= A && B >= D ? [q.x, q.z] : A >= D ? [q.z, q.y] : [q.x, q.y]; this.t.push(s / this.pas, t / this.pas); }
  }
  face(q, teinte) { for (let i = 1; i < q.length - 1; i++) this.tri(q[0], q[i], q[i + 1], teinte); }
  // solide entre deux contours de même nombre de points
  loft(A, B, teinte = 1, bouts = true, miroir = false) {
    const M = v => { const w = new THREE.Vector3(...v); if (miroir) w.x = -w.x; return w.applyMatrix4(this.m); }, a = A.map(M), b = B.map(M), n = a.length;
    const c = new THREE.Vector3(); [...a, ...b].forEach(v => c.add(v)); c.multiplyScalar(1 / (2 * n));
    const sens = q => { const e = q[1].clone().sub(q[0]), f = q[2].clone().sub(q[0]), m = e.cross(f), o = q.reduce((s, v) => s.add(v), new THREE.Vector3()).multiplyScalar(1 / q.length).sub(c); return m.dot(o) < 0 ? q.slice().reverse() : q; };
    for (let i = 0; i < n; i++) { const k = (i + 1) % n; this.face(sens([a[i], a[k], b[k], b[i]]), teinte * (.86 + .28 * ((i * 7 % 5) / 5))); }
    if (bouts) { this.face(sens(a), teinte); this.face(sens(b), teinte); }
  }
  boite(x, y, z, l, h, p, teinte = 1, { fin = 1, finh = fin, biais = 0 } = {}) { // fin : rétrécit vers l'avant ; biais : décale l'avant
    if (this.rond && Math.min(l, h, p) > (this.mince ?? .05)) return this.galet(x, y, z, l, h, p, teinte, this.rond, fin, finh, biais);
    const r = (s, t, q, e) => [[x - l / 2 * s, y - h / 2 * t + e, q], [x + l / 2 * s, y - h / 2 * t + e, q], [x + l / 2 * s, y + h / 2 * t + e, q], [x - l / 2 * s, y + h / 2 * t + e, q]];
    this.loft(r(fin, finh, z - p / 2, biais), r(1, 1, z + p / 2, 0), teinte);
  }
  // boîte aux arêtes fondues : 44 triangles, des normales continues d'une face à l'autre
  galet(x, y, z, l, h, p, teinte = 1, k = .3, fin = 1, finh = fin, biais = 0) {
    const r = Math.min(l, h, p) * k, H = [l / 2, h / 2, p / 2], P = (f, a, b, u, v) => { const q = [0, 0, 0], n = [0, 0, 0]; q[f[0]] = f[1] * H[f[0]]; n[f[0]] = f[1]; q[a] = u * (H[a] - r); q[b] = v * (H[b] - r); const w = .5 - q[2] / p, e = 1 + (fin - 1) * w, g = 1 + (finh - 1) * w; return [[x + q[0] * e, y + q[1] * g + biais * w, z + q[2]], n]; }, F = {};
    for (const f of [0, 1, 2]) for (const s of [-1, 1]) { const a = (f + 1) % 3, b = (f + 2) % 3; F[f + ',' + s] = (sa, sb) => P([f, s], a, b, sa, sb); const c = [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([u, v]) => F[f + ',' + s](u, v)); if (s < 0) c.reverse(); this.lisse(c, teinte); }
    const pt = (f, S) => { const a = (f + 1) % 3, b = (f + 2) % 3; return F[f + ',' + S[f]](S[a], S[b]); };
    for (let f = 0; f < 3; f++) { const g = (f + 1) % 3, o = (f + 2) % 3; for (const s of [-1, 1]) for (const t of [-1, 1]) { const S = q => { const v = [0, 0, 0]; v[f] = s; v[g] = t; v[o] = q; return v; }; const c = [pt(f, S(-1)), pt(g, S(-1)), pt(g, S(1)), pt(f, S(1))]; if (s * t < 0) c.reverse(); this.lisse(c, teinte); } }
    for (const a of [-1, 1]) for (const b of [-1, 1]) for (const c of [-1, 1]) { const S = [a, b, c], q = [pt(0, S), pt(1, S), pt(2, S)]; if (a * b * c < 0) q.reverse(); this.lisse(q, teinte); }
  }
  // polygone dont chaque sommet porte sa normale : [[position, normale], ...]
  lisse(q, teinte) {
    const M = this.m.elements, N = (this.nm ??= new THREE.Matrix3()).getNormalMatrix(this.m).elements, n = q.length, a = TA, b = TN; let mx = 0, my = 0, mz = 0;
    for (let i = 0; i < n; i++) { const v = q[i][0], w = q[i][1], x = v[0], y = v[1], z = v[2], u = w[0], r = w[1], s = w[2], o = i * 3, W = 1 / (M[3] * x + M[7] * y + M[11] * z + M[15]); a[o] = (M[0] * x + M[4] * y + M[8] * z + M[12]) * W; a[o + 1] = (M[1] * x + M[5] * y + M[9] * z + M[13]) * W; a[o + 2] = (M[2] * x + M[6] * y + M[10] * z + M[14]) * W; const e = N[0] * u + N[3] * r + N[6] * s, f = N[1] * u + N[4] * r + N[7] * s, g = N[2] * u + N[5] * r + N[8] * s, l = 1 / (Math.sqrt(e * e + f * f + g * g) || 1); mx += b[o] = e * l; my += b[o + 1] = f * l; mz += b[o + 2] = g * l; }
    this.poser(n, Math.abs(mx), Math.abs(my), Math.abs(mz), teinte);
  }
  poser(n, A, B, D, teinte) { const a = TA, b = TN, pas = this.pas, U = B >= A && B >= D ? 0 : A >= D ? 2 : 0, W = B >= A && B >= D ? 2 : 1; for (let i = 1; i < n - 1; i++) for (let j = 0; j < 3; j++) { const o = (j ? i + j - 1 : 0) * 3; this.p.push(a[o], a[o + 1], a[o + 2]); this.n.push(b[o], b[o + 1], b[o + 2]); this.c.push(teinte, teinte, teinte); this.t.push(a[o + U] / pas, a[o + W] / pas); } }
  // flanc lisse entre deux contours ; bouts : disques aux extrémités
  gaine(A, B, teinte = 1, b0 = true, b1 = true) {
    const N = A.length, v = p => new THREE.Vector3(...p), a = A.map(v), b = B.map(v), ca = a.reduce((s, q) => s.add(q), new THREE.Vector3()).divideScalar(N), cb = b.reduce((s, q) => s.add(q), new THREE.Vector3()).divideScalar(N), axe = cb.clone().sub(ca).normalize();
    const nor = a.map((q, i) => { const t = a[(i + 1) % N].clone().sub(a[(i + N - 1) % N]).add(b[(i + 1) % N]).sub(b[(i + N - 1) % N]), u = b[i].clone().sub(a[i]), n = t.cross(u).normalize(), o = q.clone().add(b[i]).multiplyScalar(.5).sub(ca.clone().add(cb).multiplyScalar(.5)); return n.dot(o) < 0 ? n.negate() : n; }), T = q => [q.x, q.y, q.z];
    const sens = a[1].clone().sub(a[0]).cross(b[0].clone().sub(a[0])).dot(nor[0]) > 0; for (let i = 0; i < N; i++) { const k = (i + 1) % N, q = [[A[i], T(nor[i])], [A[k], T(nor[k])], [B[k], T(nor[k])], [B[i], T(nor[i])]]; if (!sens) q.reverse(); this.lisse(q, teinte); }
    const bout = (C, n) => { const e = v(C[1]).sub(v(C[0])).cross(v(C[2]).sub(v(C[1]))), q = C.map(x => [x, T(n)]); if (e.dot(n) < 0) q.reverse(); this.lisse(q, teinte); }; if (b0) bout(A, axe.clone().negate()); if (b1) bout(B, axe);
  }
  tube(x, y, z, r0, r1, p, n = 8, teinte = 1, axe = 'z') {
    if (this.rond) n = Math.max(n, 12); const c = (r, q) => Array.from({ length: n }, (_, i) => { const a = (i + .5) / n * Math.PI * 2, u = Math.cos(a) * r, v = Math.sin(a) * r; return axe === 'z' ? [x + u, y + v, z + q] : axe === 'x' ? [x + q, y + u, z + v] : [x + u, y + q, z + v]; });
    this.gaine(c(r0, -p / 2), c(r1, p / 2), teinte);
  }
  // n'importe quelle géométrie de Three (tore, capsule, sphère), posée et teintée
  geo(g, x, y, z, teinte = 1, { rx = 0, ry = 0, rz = 0, s = [1, 1, 1] } = {}) {
    const q = g.index ? g.toNonIndexed() : g, P = q.attributes.position.array, Q = q.attributes.normal.array, m = GM.compose(GV.set(x, y, z), GQ.setFromEuler(GE.set(rx, ry, rz)), GS.set(...s)), a = TA, b = TN; GN.getNormalMatrix(m); GN2.getNormalMatrix(this.m); const N1 = GN.elements, N2 = GN2.elements; m.premultiply(this.m); const M = m.elements;
    for (let i = 0; i < P.length; i += 9) { let mx = 0, my = 0, mz = 0; for (let o = 0; o < 9; o += 3) { const X = P[i + o], Y = P[i + o + 1], Z = P[i + o + 2], u = Q[i + o], v = Q[i + o + 1], w = Q[i + o + 2]; a[o] = M[0] * X + M[4] * Y + M[8] * Z + M[12]; a[o + 1] = M[1] * X + M[5] * Y + M[9] * Z + M[13]; a[o + 2] = M[2] * X + M[6] * Y + M[10] * Z + M[14]; const e = N1[0] * u + N1[3] * v + N1[6] * w, f = N1[1] * u + N1[4] * v + N1[7] * w, h = N1[2] * u + N1[5] * v + N1[8] * w, e2 = N2[0] * e + N2[3] * f + N2[6] * h, f2 = N2[1] * e + N2[4] * f + N2[7] * h, h2 = N2[2] * e + N2[5] * f + N2[8] * h, l = 1 / (Math.sqrt(e2 * e2 + f2 * f2 + h2 * h2) || 1); mx += b[o] = e2 * l; my += b[o + 1] = f2 * l; mz += b[o + 2] = h2 * l; } this.poser(3, Math.abs(mx), Math.abs(my), Math.abs(mz), teinte); }
  }
  capsule(x, y, z, r, l, teinte = 1, axe = 'y', n = 14) { const L = Math.max(.001, l - 2 * r), c = n < 9 ? 2 : 5; this.geo(moule('c' + r + ',' + L + ',' + c + ',' + n, () => new THREE.CapsuleGeometry(r, L, c, n)), x, y, z, teinte, axe === 'z' ? { rx: Math.PI / 2 } : axe === 'x' ? { rz: Math.PI / 2 } : {}); }
  tore(x, y, z, R, r, teinte = 1, o = {}, arc = Math.PI * 2, n = 28) { this.geo(moule('t' + R + ',' + r + ',' + n + ',' + arc, () => new THREE.TorusGeometry(R, r, 10, n, arc)), x, y, z, teinte, o); }
  finir(mat) {
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(this.p, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(this.n, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(this.t, 2)); g.setAttribute('color', new THREE.Float32BufferAttribute(this.c, 3)); g.computeBoundingSphere();
    return new THREE.Mesh(g, mat);
  }
}

// ---- matières peintes : plaques, rivets, rayures ; fenêtres allumées pour les géants
const toile = n => { const c = document.createElement('canvas'); c.width = c.height = n; return [c, c.getContext('2d', { willReadFrequently: true })]; };
const texture = (c, couleur) => { const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = 8; if (couleur) t.colorSpace = THREE.SRGBColorSpace; return t; };
// clair : luminosité moyenne des plaques ; fen : couleurs des fenêtres allumées
function plaques(n, clair, fen, net, vrai = 'tole', rep = 1, fort = 1) { // net : grands panneaux propres, pour l'intérieur
  const geant = !!fen;
  const [ch, h] = toile(n), [cc, c] = toile(n), [cr, r] = toile(n), [ce, e] = toile(n);
  h.fillStyle = '#808080'; h.fillRect(0, 0, n, n); c.fillStyle = '#6d6f75'; c.fillRect(0, 0, n, n); r.fillStyle = '#6a6a6a'; r.fillRect(0, 0, n, n); e.fillStyle = '#000'; e.fillRect(0, 0, n, n);
  const coupe = (x, y, w, l, k) => {
    if (k > 0 && (w > n / (net ? 2.6 : geant ? 6 : 3.2) || l > n / (net ? 2.6 : geant ? 6 : 3.2) || al() < (net ? .13 : geant ? .5 : .3)) && Math.max(w, l) > n / (geant ? 22 : 12)) { const q = (.3 + al() * .4), v = w > l * (.7 + al() * .6); if (v) { const m = Math.round(w * q); coupe(x, y, m, l, k - 1); coupe(x + m, y, w - m, l, k - 1); } else { const m = Math.round(l * q); coupe(x, y, w, m, k - 1); coupe(x, y + m, w, l - m, k - 1); } return; }
    const g = Math.round(118 + al() * 30), t = Math.round(clair + (al() - .5) * (net ? 9 : geant ? 34 : 20)), b = Math.round(geant ? 60 + al() * 75 : 82 + al() * 34), E = Math.max(1, n / 512);
    h.fillStyle = `rgb(${g},${g},${g})`; h.fillRect(x + E, y + E, w - 2 * E, l - 2 * E); h.fillStyle = '#1c1c1c'; h.fillRect(x, y, w, E); h.fillRect(x, y, E, l);
    c.fillStyle = `rgb(${t},${t + 1},${t + 5})`; c.fillRect(x, y, w, l); c.fillStyle = 'rgba(0,0,0,.5)'; c.fillRect(x, y, w, E); c.fillRect(x, y, E, l); c.fillStyle = 'rgba(190,195,205,.16)'; c.fillRect(x + E, y + E, w - E, E);
    r.fillStyle = `rgb(${b},${b},${b})`; r.fillRect(x, y, w, l);
    if (al() < (net ? .16 : .4)) { h.fillStyle = '#3c3c3c'; for (let i = 5 * E; i < w - 5 * E; i += 11 * E) { h.fillRect(x + i, y + 4 * E, E * 2, E * 2); h.fillRect(x + i, y + l - 6 * E, E * 2, E * 2); } }
    if (al() < (net ? .05 : .22)) { h.fillStyle = '#2e2e2e'; for (let i = 6 * E; i < l - 8 * E; i += 6 * E) h.fillRect(x + w * .2, y + i, w * .6, 2 * E); }
    if (geant && al() < .34) { const f = al(), cou = fen[f < .74 ? 0 : f < .9 ? 1 : 2]; for (let j = 7 * E; j < l - 7 * E; j += 9 * E) { if (al() < .45) continue; for (let i = 6 * E; i < w - 6 * E; i += 6 * E) if (al() < .5) { const a = .25 + al() * .75; e.fillStyle = `rgba(${cou},${a})`; e.fillRect(x + i, y + j, 3 * E, 2 * E); } } }
  };
  coupe(0, 0, n, n, 9);
  for (let i = 0; i < (net ? 60 : 240); i++) { const x = al() * n, y = al() * n, l = al() * n * .1; c.strokeStyle = `rgba(${al() < .5 ? '210,210,220' : '10,10,12'},${al() * .22})`; c.beginPath(); c.moveTo(x, y); c.lineTo(x + l, y + (al() - .5) * 5); c.stroke(); r.strokeStyle = 'rgba(30,30,30,.4)'; r.beginPath(); r.moveTo(x, y); r.lineTo(x + l, y); r.stroke(); }
  for (let i = 0; i < (net ? 0 : geant ? 26 : 7); i++) { const x = al() * n, y = al() * n, q = n * (.03 + al() * .09), d = c.createRadialGradient(x, y, 0, x, y, q); d.addColorStop(0, 'rgba(8,8,9,.42)'); d.addColorStop(1, 'rgba(8,8,9,0)'); c.fillStyle = d; c.fillRect(x - q, y - q, 2 * q, 2 * q); }
  // la vraie matière par-dessus : usure et rouille photographiées, rugosité et relief mesurés
  const d = n / rep, poser = (g, s, m, a) => { const i = image(vrai + '_' + s); if (!i) return; g.save(); g.globalCompositeOperation = m; g.globalAlpha = a; for (let y = 0; y < rep; y++) for (let x = 0; x < rep; x++) g.drawImage(i, x * d, y * d, d, d); g.restore(); };
  poser(c, 'c', 'hard-light', net ? .5 : .8); poser(r, 'r', 'overlay', .9); let V = null; if (image(vrai + '_n')) { const [, g] = toile(n); poser(g, 'n', 'source-over', 1); V = g.getImageData(0, 0, n, n).data; }
  const H = h.getImageData(0, 0, n, n).data, [cn, N] = toile(n), I = N.createImageData(n, n), a = (x, y) => H[(((y + n) % n) * n + (x + n) % n) * 4] / 255;
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) { const i = (y * n + x) * 4; let dx = (a(x - 1, y) - a(x + 1, y)) * 2.2, dy = (a(x, y + 1) - a(x, y - 1)) * 2.2; if (V) { const z = fort / Math.max(40, V[i + 2] - 127.5); dx += (V[i] - 127.5) * z; dy += (V[i + 1] - 127.5) * z; } const k = 127.5 / Math.hypot(dx, dy, 1); I.data[i] = 127.5 + dx * k; I.data[i + 1] = 127.5 + dy * k; I.data[i + 2] = 127.5 + k; I.data[i + 3] = 255; }
  N.putImageData(I, 0, 0);
  return { map: texture(cc, true), roughnessMap: texture(cr), normalMap: texture(cn), ...(geant ? { emissiveMap: texture(ce, true), emissive: new THREE.Color(0xffffff), emissiveIntensity: 5 } : {}) };
}
let DEDANS = null;
export function matieresDedans() { // panneaux de coursive, sol antidérapant, mobilier
  if (DEDANS) return DEDANS; matieres(); semer(23); const n = 768, N = (m, clair, d, vrai = 'mur', rep = 1, fort = 1.6) => { const q = new THREE.MeshStandardMaterial({ vertexColors: true, ...m, ...plaques(n, clair, null, true, vrai, rep, fort) }); q.normalScale.set(d, d); q.onBeforeCompile = MAT.clair.onBeforeCompile; return q; };
  return DEDANS = { mur: N({ color: 0xc3cad6, metalness: .22, roughness: 1, envMapIntensity: .7 }, 190, .45), noir: N({ color: 0xa39ea0, metalness: .16, roughness: 1, envMapIntensity: .55 }, 158, .45, 'usee'), sol: N({ color: 0x70757f, metalness: .2, roughness: .8, envMapIntensity: .6 }, 146, .5, 'damier', 3, 1.5), meuble: N({ color: 0x9299a6, metalness: .35, roughness: .7, envMapIntensity: .8 }, 150, .5) };
}
let MAT = null;
export function matieres(petit) {
  if (MAT) return MAT; semer(5); const n = petit ? 768 : 1024;
  const base = { vertexColors: true, metalness: .62, roughness: .95, envMapIntensity: 1.25 }, chaud = [[255, 176, 96], [255, 70, 36], [255, 226, 190]], froid = [[90, 176, 255], [170, 220, 255], [255, 214, 160]], N = (m, ...a) => new THREE.MeshStandardMaterial({ ...base, ...m, ...plaques(...a) });
  const ps = document.createElement('canvas'); ps.width = 256; ps.height = 128; { const c = ps.getContext('2d'); c.fillStyle = '#c9ced8'; c.fillRect(0, 0, 256, 128); for (let i = 0; i < 16; i++) for (let j = 0; j < 8; j++) { c.fillStyle = `rgb(${10 + (i * 7 + j * 5) % 14},${34 + (i * 5 + j * 11) % 22},${96 + (i * 13 + j * 7) % 40})`; c.fillRect(i * 16 + 1, j * 16 + 1, 14, 14); } }
  MAT = { chasse: N({ color: 0x868a96, metalness: .8, roughness: .8 }, n, 128), noir: N({ color: 0x8a7f7c }, n, 118, null, false, 'usee'), geant: N({ color: 0x7d7a7a, metalness: .5 }, n, 120, chaud, false, 'usee', 3), bleu: N({ color: 0x858b99, metalness: .5 }, n, 132, froid, false, 'tole', 3),
    clair: N({ color: 0xa9aebb, metalness: .35, roughness: .8 }, n >> 1, 190), or: new THREE.MeshStandardMaterial({ vertexColors: true, color: 0xe0a648, metalness: .95, roughness: .34, envMapIntensity: 1.8 }),
    solaire: new THREE.MeshStandardMaterial({ map: texture(ps, true), metalness: .75, roughness: .25, envMapIntensity: 1.6 }), dome: new THREE.MeshStandardMaterial({ color: 0xa8dcff, metalness: .3, roughness: .05, transparent: true, opacity: .3, envMapIntensity: 2.4 }),
    verre: new THREE.MeshStandardMaterial({ color: 0x142c44, metalness: .95, roughness: .06, envMapIntensity: 3 }) };
  MAT.chasse.normalScale.set(.8, .8); // un reflet trop fort ferait un carré blanc dans le halo
  MAT.noir.userData.lisere = new THREE.Color(.26, .03, .012); MAT.chasse.userData.lisere = new THREE.Color(.07, .1, .15); // un liseré détache les silhouettes du noir
  for (const m of Object.values(MAT)) m.onBeforeCompile = s => { s.uniforms.lisere = { value: m.userData.lisere || new THREE.Color(.05, .07, .1) }; s.fragmentShader = 'uniform vec3 lisere;\n' + s.fragmentShader.replace('#include <opaque_fragment>', '#include <opaque_fragment>\n { float bord=1.-abs(dot(normalize(vViewPosition),normal)); gl_FragColor.rgb+=lisere*bord*bord*bord; } gl_FragColor.rgb=clamp(gl_FragColor.rgb,vec3(0.),vec3(1.9));'); };
  return MAT;
}
export const braise = (c, f = 5) => new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(f) });

// flamme de réacteur : cône transparent dont la lumière coule vers l'arrière
export function flamme(c, r, l) {
  const g = new THREE.CylinderGeometry(r, r * .12, l, 14, 10, true); g.rotateX(Math.PI / 2); g.translate(0, 0, l / 2); g.scale(1, 1, 1);
  const m = new THREE.Mesh(g, new THREE.ShaderMaterial({ transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending, uniforms: { c: { value: new THREE.Color(c) }, p: { value: 1 }, t: { value: 0 }, L: { value: l } },
    vertexShader: 'uniform float L,p; varying float k,h; varying vec3 n,v,x; void main(){ vec3 q=position; k=q.z/L; h=atan(q.y,q.x); q.z*=.35+p; q.xy*=(1.+.25*(1.-k)*(p-1.))*(1.+.5*k*(1.-k)); vec4 w=modelViewMatrix*vec4(q,1.); n=normalMatrix*normal; x=normalMatrix*vec3(0.,0.,1.); v=-w.xyz; gl_Position=projectionMatrix*w; }',
    // bords fondus, coeur blanc, losanges de choc et filaments qui filent vers l'arrière
    fragmentShader: `uniform vec3 c; uniform float t,p; varying float k,h; varying vec3 n,v,x;
void main(){ vec3 V=normalize(v); float A=dot(normalize(x),V), f=clamp(abs(dot(normalize(n),V))/max(.2,sqrt(1.-A*A)),0.,1.);
 float u=max(0.,1.-k), fil=.72+.28*sin(h*5.+sin(k*17.-t*23.)*1.6)*sin(k*31.-t*37.), los=pow(.5+.5*cos(k*44.),6.)*exp(-k*5.)*pow(f,3.);
 float a=(pow(u,2.4)*pow(f,1.9)*fil*.62+exp(-k*9.)*f*.5+los*.7)*smoothstep(0.,.02,k+.012);
 vec3 q=mix(c,vec3(1.),clamp(exp(-k*8.)*f*.6+los*.5,0.,1.)); gl_FragColor=vec4(q*a*(.8+p*.6),a); }` }));
  return m;
}

// les réacteurs des géants, tous dans une seule géométrie. l : [x, y, z, rayon, longueur]
export function jets(l, tours = 16) {
  const P = [], N = [], K = []; for (const [x, y, z, r, L] of l) { const g = new THREE.CylinderGeometry(r, r * .1, L, tours, tours > 9 ? 9 : 4, true).rotateX(Math.PI / 2).translate(0, 0, L / 2).toNonIndexed(), p = g.attributes.position, n = g.attributes.normal; for (let i = 0; i < p.count; i++) { const k = p.getZ(i) / L, e = 1 + .5 * k * (1 - k); P.push(x + p.getX(i) * e, y + p.getY(i) * e, z + p.getZ(i)); N.push(n.getX(i), n.getY(i), n.getZ(i)); K.push(k, Math.atan2(p.getY(i), p.getX(i))); } }
  const G = new THREE.BufferGeometry(); G.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); G.setAttribute('normal', new THREE.Float32BufferAttribute(N, 3)); G.setAttribute('kh', new THREE.Float32BufferAttribute(K, 2)); return G;
}
const temps = { value: 0 }; export const battre = m => { m.onBeforeRender = () => { temps.value = performance.now() / 1000 % 1000; }; return m; };
export const matiereJet = c => new THREE.ShaderMaterial({ transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending, uniforms: { c: { value: new THREE.Color(c) }, t: temps },
  vertexShader: `attribute vec2 kh; varying vec2 k; varying vec3 n,v,x,q; uniform vec3 c; void main(){ mat4 M=modelViewMatrix; q=c;
#ifdef USE_INSTANCING
 M=M*instanceMatrix;
#endif
#ifdef USE_INSTANCING_COLOR
 q*=instanceColor;
#endif
 k=kh; vec4 w=M*vec4(position,1.); n=mat3(M)*normal; x=mat3(M)*vec3(0.,0.,1.); v=-w.xyz; gl_Position=projectionMatrix*w; }`,
  fragmentShader: `uniform float t; varying vec2 k; varying vec3 n,v,x,q; void main(){ vec3 V=normalize(v); float A=dot(normalize(x),V),f=clamp(abs(dot(normalize(n),V))/max(.2,sqrt(1.-A*A)),0.,1.),u=max(0.,1.-k.x);
 float fil=.72+.28*sin(k.y*5.+sin(k.x*17.-t*23.)*1.6)*sin(k.x*31.-t*37.),los=pow(.5+.5*cos(k.x*38.),6.)*exp(-k.x*4.)*pow(f,3.),a=pow(u,2.2)*pow(f,1.9)*fil*.7+exp(-k.x*8.)*f*.6+los*.6;
 gl_FragColor=vec4(mix(q,vec3(1.6),clamp(exp(-k.x*8.)*f*.7+los*.5,0.,1.))*a,a); }` });
// l'entrée d'un quai : on voit la salle derrière, avec sa vraie profondeur, sans un seul triangle de plus
export function bouche(w, h, c) {
  return new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.ShaderMaterial({ uniforms: { c: { value: new THREE.Color(c) }, d: { value: new THREE.Vector3(w / 2, h / 2, w * 1.5) } },
    vertexShader: 'varying vec3 p,o; void main(){ p=position; o=(inverse(modelMatrix)*vec4(cameraPosition,1.)).xyz; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
    fragmentShader: `uniform vec3 c,d; varying vec3 p,o; float b(float a,float x,float y){ return smoothstep(x-.02,x+.02,a)*(1.-smoothstep(y-.02,y+.02,a)); }
void main(){ vec3 r=normalize(p-o); r.z=min(r.z,-.02); vec3 a=(sign(r)*d-vec3(p.xy,0.))/(r+vec3(1e-5)); float tz=-d.z/r.z,m=min(min(a.x,a.y),tz); vec3 h=vec3(p.xy,0.)+r*m,u=h/d; float z=-u.z; vec3 q;
 if(m==tz){ float porte=b(abs(u.x),-1.,.42)*b(u.y,-1.,.35); q=mix(c*.34,vec3(1.,.95,.9)*.95,porte*(.55+.45*step(.06,abs(u.x)))); q+=c*2.*b(u.y,.55,.66)*b(abs(u.x),-1.,.7); }
 else if(m==a.y){ if(r.y>0.){ q=c*.16+vec3(2.6,2.4,2.2)*b(abs(u.x),.28,.42)*step(.35,fract(z*5.)); } else { q=mix(vec3(.10),c*.5,.35)*(.8+.2*step(.04,fract(z*6.))*step(.04,fract(u.x*3.)))+vec3(1.3,.8,.12)*b(abs(u.x),.62,.68); q+=vec3(.8)*b(abs(u.x),.22,.48)*.35; } }
 else { q=c*(.2+.12*step(.08,fract(z*4.)))+c*2.4*b(u.y,-.12,-.02)+vec3(.05); q*=.75+.25*step(.1,fract(u.y*2.+.05)); }
 q*=1.15-.45*z; q+=c*.10; gl_FragColor=vec4(q,1.); }` }));
}

// au fond de la tuyère : des ailettes sombres qui tournent devant la chambre, un cœur blanc qui gonfle avec la poussée
export const chambre = (u, r) => new THREE.ShaderMaterial({ uniforms: { c: u.c, t: u.t, p: u.p, r: { value: r * .7 } }, vertexShader: 'varying vec3 v; varying vec2 q; uniform float r; void main(){ q=position.xy/r; vec4 w=modelViewMatrix*vec4(position,1.); v=transpose(normalMatrix)*w.xyz; gl_Position=projectionMatrix*w; }',
  fragmentShader: `uniform vec3 c; uniform float t,p; varying vec3 v; varying vec2 q; void main(){ vec3 V=normalize(v); vec2 d=-V.xy/max(.25,abs(V.z)); float R=length(q), k=min(1.,.45+p*.35);
 vec2 f=q-d*.9; float F=length(f), a=atan(f.y,f.x); float al=smoothstep(.15,.75,abs(fract(a*2.0690143+F*.55-t*.7)-.5)*2.); // la chambre, plus loin derrière
 float co=exp(-F*F*(9.-3.*k)), an=exp(-pow((F-.62)*9.,2.)), vib=.92+.08*sin(t*41.+R*9.);
 vec3 o=c*(.05+.55*al*exp(-F*1.7)+.75*an*(.5+.5*al))*k*vib*1.5; o+=mix(c,vec3(1.),.8)*co*2.1*k*vib; vec2 m=q-d*.25; float moy=smoothstep(.17,.14,length(m)); o=mix(o,c*.10+.02,moy*(1.-.75*k)); o*=smoothstep(1.02,.9,R); gl_FragColor=vec4(o,1.); }` });
function reacteur(co, g, x, y, z, r, teinte, feux) { // tuyère à huit pans, anneaux et cœur
  co.tube(x, y, z - r * 1.6, r * .72, r * 1.02, r * 2.2, 14, .8); co.tube(x, y, z - r * .35, r * 1.16, r * 1.16, r * .5, 14, 1.2); for (let i = 0; i < 14; i++) { const a = (i + .5) / 14 * 6.2832, b = a + .36, R = r * 1.1, q = r * .88, p = (w, k, e) => [x + Math.cos(w) * k, y + Math.sin(w) * k, z + e]; co.loft([p(a, R, -r * .1), p(b, R, -r * .1), p(b, r * .96, -r * .1), p(a, r * .96, -r * .1)], [p(a, q * 1.08, r * .55), p(b, q * 1.08, r * .55), p(b, q, r * .55), p(a, q, r * .55)], i % 2 ? .7 : 1.1); }
  for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + Math.PI / 4; co.boite(x + Math.cos(a) * r * 1.12, y + Math.sin(a) * r * 1.12, z - r * .7, r * .34, r * .34, r * 1.7, 1.1, { fin: .5 }); }
  const an = new THREE.Mesh(new THREE.TorusGeometry(r * .74, r * .09, 6, 20), braise(teinte, 1.6)); an.rotation.z = Math.PI / 8; an.position.set(x, y, z + r * .4);
  const fl = flamme(teinte, r * .7, r * 11); fl.position.set(x, y, z + r * .4);
  const di = new THREE.Mesh(new THREE.CircleGeometry(r * .7, 24), chambre(fl.material.uniforms, r)); di.position.set(x, y, z + r * .385); g.add(an, di, fl); feux.push(fl);
}
const trait = (g, a, b, e, c) => { const A = new THREE.Vector3(...a), B = new THREE.Vector3(...b), m = new THREE.Mesh(new THREE.BoxGeometry(e, e, A.distanceTo(B)), braise(c, 1.9)); m.position.copy(A).lerp(B, .5); m.lookAt(B); g.add(m); };

const mix = (a, b, t) => a + (b - a) * t;
// Aile en lame : section en losange, blindage en écailles par-dessus, fentes lumineuses.
// r et t : [x, y, zAvant, zArriere, épaisseur] à la racine et au bout
function lame(co, g, r, t, { solide = 1, n = 5, feu = null, feux = [], teinte = 1, dessous = true, ecailles = true } = {}) {
  r = [...r]; t = [...t]; r[4] *= 1.45 * solide; t[4] = Math.max(.15, t[4] * 1.6);
  const P = (s, u, c, d, h = 0) => { const e = mix(r[4], t[4], u) / 2, k = c < .36 ? c / .36 : (1 - c) / .64, cote = Math.abs(t[1] - r[1]) > Math.abs(t[0] - r[0]); const q = [mix(r[0], t[0], u), mix(r[1], t[1], u), mix(mix(r[2], r[3], c), mix(t[2], t[3], c), u)], o = d * (e * k + h); if (cote) q[0] += o; else q[1] += o; q[0] *= s; return q; };
  for (const s of [-1, 1]) {
    const S = u => [P(s, u, 0, 1), P(s, u, .36, 1), P(s, u, 1, 1), P(s, u, .36, -1)]; const N = 4; for (let i = 0; i < N; i++) co.loft(S(i / N), S((i + 1) / N), teinte * .62, i === 0 || i === N - 1);
    if (ecailles) for (const d of dessous ? [1, -1] : [1]) for (let i = 0; i < n; i++) { const a = (i + .05) / n * .93 + .02, b = (i + .93) / n * .93 + .02, dec = .05 * (i % 2); for (const [c0, c1, tt] of [[.05, .335, 1.25], [.39, .6 + dec, 1.0], [.635 + dec, .9, .8]]) { const h = .055 + .03 * ((i + (c0 > .3 ? 1 : 0)) % 2), biais = .03; co.loft([P(s, a, c0, d, h), P(s, b, c0 + biais, d, h * .8), P(s, b, c1, d, h * .8), P(s, a, c1 - biais, d, h)], [P(s, a, c0, d, -.03), P(s, b, c0, d, -.03), P(s, b, c1, d, -.03), P(s, a, c1, d, -.03)], teinte * tt * al(1.18, .84)); } }
    // longerons : une poutre sur le bord d'attaque, une au bord de fuite, et l'attache à la coque
    const barre = (c, u0, u1, e0, e1, tt) => { const q = (u, e) => { const [x, y, z] = P(s, u, c, 1); return [[x, y - e, z - e], [x, y + e, z - e], [x, y + e, z + e], [x, y - e, z + e]]; }; for (let i = 0; i < 3; i++) { const a = mix(u0, u1, i / 3), b = mix(u0, u1, (i + .94) / 3); co.loft(q(a, mix(e0, e1, i / 3)), q(b, mix(e0, e1, (i + 1) / 3)), teinte * tt * (i % 2 ? .9 : 1.1)); } };
    if (ecailles) { barre(.03, 0, .97, r[4] * .2, .05, 1.35); barre(.95, 0, .9, r[4] * .16, .045, .6); const S2 = (u, k) => [P(s, u, .02, 1, k), P(s, u, .36, 1, k * 1.6), P(s, u, .97, 1, k), P(s, u, .97, -1, k), P(s, u, .36, -1, k * 1.6), P(s, u, .02, -1, k)]; co.loft(S2(0, .16), S2(.13, .1), teinte * 1.05); co.loft(S2(.15, .09), S2(.19, .09), teinte * .55); }
    if (feu) for (const [u0, u1, c, d, ep] of feux) trait(g, P(s, u0, c, d, .09), P(s, u1, c, d, .07), ep || .07, feu);
  }
}
// fuselage à huit pans : [z, demi-largeur, bas, haut, pan coupé]
const pan = ([z, l, b, h, k = .45]) => { const m = mix(b, h, .5); return [[-l * k, b, z], [l * k, b, z], [l, mix(b, m, .55), z], [l, mix(m, h, .35), z], [l * k, h, z], [-l * k, h, z], [-l, mix(m, h, .35), z], [-l, mix(b, m, .55), z]]; };
function fuselage(co, S, teinte = 1) { for (let i = 0; i < S.length - 1; i++) { co.loft(pan(S[i]), pan(S[i + 1]), teinte * (i % 2 ? .92 : 1.08), i === 0 || i === S.length - 2); const j = S[i + 1], e = 1.035; if (i && i < S.length - 2) { const a = [j[0] - .06, j[1] * e, j[2] * e, j[3] * e, j[4]], b = [j[0] + .06, j[1] * e, j[2] * e, j[3] * e, j[4]]; co.loft(pan(a), pan(b), teinte * .5); } } }
function verriere(g, y, z, l, h, p) { const s = new THREE.SphereGeometry(1, 24, 14, 0, Math.PI * 2, 0, Math.PI * .55), v = new THREE.Mesh(s, matieres().verre); v.scale.set(l, h, p); v.position.set(0, y, z); g.add(v); }

export function vaisseau(id, teinte, plus = {}) {
  const g = new THREE.Group(), M = matieres(), co = new Coque(3.1), feux = [], T = teinte; co.rond = .34; co.mince = .1; semer(id.length * 31 + 3); let canons;
  if (id === 'corbeau') { // l'aile noire de la grande image
    fuselage(co, [[-7.6, .10, -.12, .04], [-6.6, .34, -.24, .16], [-4.6, .74, -.42, .5, .4], [-2.4, 1.05, -.62, .86, .4], [.2, 1.3, -.78, 1.0, .45], [2.4, 1.36, -.8, .98, .5], [4.0, 1.1, -.6, .8, .5]]);
    verriere(g, .5, -3.5, .42, .5, 1.45); co.boite(0, 1.02, -1.0, .8, .36, 2.6, 1.3, { fin: .55, finh: .5 }); co.boite(0, 1.2, 1.6, .5, .5, 3.0, 1.0, { fin: .4, finh: .3, biais: -.1 }); co.boite(0, 1.42, 2.7, .16, .5, 1.3, .7, { fin: .4 });
    for (const s of [-1, 1]) { // épaules blindées, entrées d'air, nacelles
      co.boite(s * 1.55, .32, .2, 1.1, .8, 3.8, 1.2, { fin: .6, finh: .45, biais: -.15 }); co.boite(s * 1.62, .78, .9, .74, .24, 2.2, 1.45, { fin: .7 }); co.boite(s * 1.7, -.3, -1.0, .72, .62, 2.6, .55, { fin: .7 }); co.boite(s * .92, .62, -2.1, .3, .22, 2.2, 1.35, { fin: .3 }); co.boite(s * 1.72, .02, 2.6, 1.3, 1.3, 2.4, .85, { fin: .85 }); co.boite(s * 1.72, .74, 2.5, .8, .2, 1.8, 1.4, { fin: .75 }); co.boite(s * .7, -.86, .6, .5, .24, 4.4, .7, { fin: .3 });
      co.boite(s * .34, -.06, -7.4, .1, .1, 1.8, 1.2, { fin: .3 }); trait(g, [s * 1.1, .68, -1.15], [s * 1.2, .9, -.2], .06, T); trait(g, [s * 2.3, -.15, 1.8], [s * 2.38, -.12, 3.3], .09, T); trait(g, [s * .8, -.98, -.8], [s * .8, -.98, 1.6], .06, T); trait(g, [s * .3, .2, -6.1], [s * .56, .42, -4.9], .035, T); }
    lame(co, g, [1.7, .1, -1.6, 2.9, .62], [8.7, -1.15, -4.2, -3.7, .05], { n: 6, feu: T, feux: [[.28, .62, .8, 1, .085], [.34, .8, .93, 1, .06], [.3, .75, .8, -1, .08]] });
    lame(co, g, [1.6, .35, 1.2, 3.8, .42], [6.9, 1.35, .7, 1.2, .05], { n: 4, feu: T, feux: [[.3, .82, .7, 1, .07]], teinte: .9 });
    lame(co, g, [1.5, -.5, 1.0, 3.7, .36], [3.3, -3.1, 3.4, 4.1, .05], { n: 3, feu: T, feux: [[.2, .85, .5, 1, .09], [.2, .85, .5, -1, .09]], teinte: .85 });
    reacteur(co, g, -1.72, .02, 4.25, .72, T, feux); reacteur(co, g, 1.72, .02, 4.25, .72, T, feux); reacteur(co, g, 0, .1, 4.4, .42, T, feux); canons = [[-4.4, -.45, -3.4], [4.4, -.45, -3.4]];
  } else if (id === 'faucon') { // fin, tout en longueur, ailes en croissant
    fuselage(co, [[-9.2, .06, -.07, .03], [-7.2, .3, -.2, .16], [-4.4, .6, -.36, .42, .4], [-1.6, .82, -.5, .72, .4], [1.4, .95, -.56, .74, .5], [4.2, .8, -.42, .6, .5]], 1.15);
    verriere(g, .4, -3.9, .34, .44, 1.7); co.boite(0, .86, .4, .5, .34, 3.4, 1.35, { fin: .4, finh: .3 });
    for (const s of [-1, 1]) { co.boite(s * 1.25, .05, 1.4, .95, .95, 5.0, 1.0, { fin: .55, finh: .5 }); co.boite(s * 1.25, .58, 1.8, .55, .2, 3.0, 1.5, { fin: .6 }); trait(g, [s * .62, .6, -1.4], [s * .7, .74, .8], .05, T); trait(g, [s * 1.75, .05, .2], [s * 1.75, .05, 3.0], .06, T); }
    lame(co, g, [1.3, .1, -.8, 3.1, .5], [5.6, .45, .1, 1.7, .2], { n: 4, feu: T, feux: [[.2, .95, .78, 1, .07]] }); lame(co, g, [5.6, .45, .1, 1.7, .2], [7.7, .95, -4.6, -4.2, .04], { n: 3, feu: T, feux: [[.05, .8, .8, 1, .06]] }); lame(co, g, [1.0, .4, 2.2, 4.2, .24], [2.1, 2.7, 4.2, 5.2, .05], { n: 3, feu: T, feux: [[.25, .9, .6, 1, .06]] }); lame(co, g, [.5, -.05, -6.0, -4.6, .14], [2.1, .05, -4.9, -4.5, .04], { n: 2 });
    reacteur(co, g, -1.25, .05, 4.5, .66, T, feux); reacteur(co, g, 1.25, .05, 4.5, .66, T, feux); canons = [[-5.6, .45, -1], [5.6, .45, -1]];
  } else if (id === 'spectre') { // faux inversée : ailes vers l'avant, dos creusé
    fuselage(co, [[-6.0, .3, -.2, .1], [-4.8, .7, -.42, .5, .4], [-2.2, 1.1, -.6, .86, .4], [1.0, 1.15, -.62, .8, .5], [3.6, .8, -.42, .56, .5]], .9);
    verriere(g, .42, -3.1, .46, .56, 1.5); co.boite(0, .84, .8, .6, .4, 3.4, 1.3, { fin: .35, finh: .3 });
    for (const s of [-1, 1]) { co.boite(s * 1.5, 0, 1.6, 1.1, .9, 4.6, 1.05, { fin: .6, finh: .5 }); co.boite(s * 1.5, .52, 2.0, .6, .22, 2.6, 1.5, { fin: .6 }); co.boite(s * .6, -.1, -6.4, .12, .12, 2.6, 1.3, { fin: .3 }); trait(g, [s * .74, .62, -2.0], [s * .9, .84, 1.4], .06, T); trait(g, [s * 2.06, 0, .2], [s * 2.06, 0, 3.4], .07, T); }
    lame(co, g, [1.5, 0, .2, 3.6, .55], [7.4, .5, -5.4, -4.2, .06], { n: 6, feu: T, feux: [[.2, .9, .8, 1, .08], [.2, .9, .3, -1, .06]] }); lame(co, g, [1.2, .3, 1.6, 3.8, .3], [4.2, 2.6, 4.6, 5.4, .05], { n: 3, feu: T, feux: [[.2, .9, .6, 1, .07]] }); lame(co, g, [1.2, -.3, 1.6, 3.6, .3], [3.8, -2.0, 4.4, 5.0, .05], { n: 3 });
    reacteur(co, g, -1.5, 0, 4.2, .7, T, feux); reacteur(co, g, 1.5, 0, 4.2, .7, T, feux); canons = [[-.6, -.1, -7.4], [.6, -.1, -7.4]];
  } else if (id === 'souverain') { // vaisseau de commandement : croix de quatre ailes, quatre réacteurs
    fuselage(co, [[-8.4, .16, -.16, .08], [-6.6, .55, -.38, .34], [-4.0, 1.1, -.7, .8, .45], [-.6, 1.5, -.92, 1.12, .5], [2.8, 1.55, -.92, 1.12, .55], [4.6, 1.2, -.7, .86, .5]], 1.12);
    verriere(g, .72, -3.7, .52, .54, 1.5); co.boite(0, 1.25, .2, .9, .5, 4.2, 1.35, { fin: .4, finh: .3, biais: -.1 }); co.boite(0, 1.75, 2.2, .18, 1.1, 2.4, 1, { fin: .4, finh: .4, biais: -.2 });
    for (const v of [-1, 1]) { for (const s of [-1, 1]) { co.boite(s * 1.75, v * .75 + .1, 2.2, 1.0, 1.0, 4.4, 1, { fin: .6 }); trait(g, [s * 2.28, v * .75 + .1, .8], [s * 2.28, v * .75 + .1, 3.8], .07, T); reacteur(co, g, s * 1.75, v * .75 + .1, 4.5, .56, T, feux); if (v > 0) trait(g, [s * .4, .2, -7.4], [s * .8, .72, -4.6], .05, T); } lame(co, g, [1.6, v * .5, -.6, 3.4, .5], [7.6, v * 3.1, -2.4, -1.2, .06], { n: 5, feu: T, feux: [[.15, .9, .75, v, .08]] }); }
    canons = [[-7.4, 3.0, -2.6], [7.4, 3.0, -2.6]];
  } else { // forteresse volante
    fuselage(co, [[-6.6, .7, -.4, .1, .6], [-5.2, 1.15, -.7, .55, .5], [-2.6, 1.6, -1.0, 1.0, .5], [.6, 1.9, -1.15, 1.2, .55], [3.4, 1.9, -1.1, 1.15, .55], [4.6, 1.5, -.8, .9, .5]]);
    verriere(g, .55, -3.9, .62, .62, 1.15); co.boite(0, 1.4, .6, 1.5, .6, 3.6, 1.25, { fin: .55, finh: .4, biais: -.15 }); co.tube(0, 1.9, .4, .5, .42, .4, 12, 1.1, 'y'); co.boite(-.18, 2.0, -1.0, .13, .13, 2.4, .7); co.boite(.18, 2.0, -1.0, .13, .13, 2.4, .7);
    for (const s of [-1, 1]) { co.boite(s * 5.6, -.05, .6, 1.3, 1.4, 7.4, 1.0, { fin: .45, finh: .5 }); co.boite(s * 5.6, .74, 1.2, .9, .3, 4.4, 1.4, { fin: .5 }); co.boite(s * 6.3, -.05, 1.0, .24, .8, 4.6, 1.3, { fin: .6 }); co.boite(s * 2.3, .5, .4, .9, 1.0, 4.8, 1.2, { fin: .6 }); for (let i = 0; i < 4; i++) co.tube(s * (2.7 + (i % 2) * .55), -.75 - (i >> 1) * .5, -.4, .23, .23, 2.6, 10, i % 2 ? .8 : 1.2); trait(g, [s * 5.6, .92, -.8], [s * 5.6, .92, 2.8], .08, T); trait(g, [s * 6.46, 0, -.6], [s * 6.46, 0, 2.6], .08, T); trait(g, [s * 1.75, .98, -1.6], [s * 2.05, 1.06, 2.2], .06, T); co.tube(s * 3.9, -.5, -3.0, .17, .2, 4.2, 10, .7); }
    lame(co, g, [2.0, .15, -2.6, 3.4, 1.0], [5.2, .05, -1.0, 3.0, .7], { n: 3, feu: T, feux: [[.1, .9, .8, 1, .08]] }); lame(co, g, [5.9, .1, -1.6, 2.4, .4], [8.6, -.7, .6, 1.6, .06], { n: 3, feu: T, feux: [[.15, .8, .7, 1, .07]] }); lame(co, g, [1.4, .8, 2.0, 4.4, .3], [2.4, 2.7, 3.8, 5.0, .08], { n: 2 });
    for (const [x, y, r] of [[-1.0, 0, .7], [1.0, 0, .7], [-5.6, -.05, .64], [5.6, -.05, .64]]) reacteur(co, g, x, y, 5.0, r, T, feux); canons = [[-3.9, -.5, -5.2], [3.9, -.5, -5.2]];
  }
  if (id === 'corbeau') { const n = k => plus[k] || 0; for (const s of [-1, 1]) { // chaque amélioration se voit sur la coque
      if (n('canon')) { const l = 1.8 + n('canon') * .32; co.tube(s * 4.4, -.45, -3.1, .1, .13, l, 14, 1.1); co.tube(s * 4.4, -.45, -3.1 - l / 2, .15, .15, .28, 14, 1.5); trait(g, [s * 4.4, -.3, -3.6], [s * 4.4, -.3, -2.6], .035, T); } if (n('jumeaux')) { co.tube(s * 3.2, -.62, -3.0, .11, .14, 2.8, 14, 1.2); co.tube(s * 3.2, -.62, -4.3, .16, .16, .3, 14, 1.5); }
      for (let i = 0; i < n('coque'); i++) co.boite(s * (1.62 + i * .03), .96 + i * .035, -1.1 + i * .72, .86, .1, .6, 1.5, { fin: .8 }); if (n('missiles')) for (let i = 0; i < Math.min(4, n('missiles')); i++) co.tube(s * (2.5 + i * .5), -.72, .7 + i * .2, .13, .1, 1.7, 12, i % 2 ? 1.5 : .9); if (n('virage')) lame(co, g, [8.4, -1.1, -3.9, -3.3, .06], [8.9, -.1 + n('virage') * .16, -3.2, -2.7, .03], { n: 2, feu: T, feux: [[.1, .95, .8, 1, .05]] }); if (n('mun')) co.tube(s * 1.05, -.7, -1.4, .24, .24, 1 + n('mun') * .2, 16, 1.3); if (n('moteur')) for (let i = 0; i < n('moteur'); i++) co.tube(s * 1.72, .02, 3.3 + i * .2, .8 + i * .012, .8 + i * .012, .07, 22, 1.6); } if (n('bouclier')) for (const s of [-1, 1]) trait(g, [s * 1.98, .5, -.6], [s * 2.0, .48, .3 + n('bouclier') * .3], .07, 0x4aa8ff); if (n('etrave')) co.tube(0, -.02, -6.6, .05, .3 + n('etrave') * .06, 2, 16, 1.6); if (n('nova')) trait(g, [0, -.4, -6], [0, -.5, -4], .06, 0xff7a30); }
  const Z = id === 'titan' ? 4.55 : id === 'faucon' ? 4.1 : 3.95; for (let i = 0; i < 26; i++) co.boite(al(.85, -.85), al(.5, -.45), Z + al(.12, 0), al(.42, .1), al(.3, .08), al(.4, .15), al(1.5, .5)); for (const s of [-1, 1]) for (let i = 0; i < 3; i++) co.tube(s * (.35 + i * .16), -.5 + i * .1, Z - .6, .06, .06, 1.7, 6, 1.3);
  g.add(co.finir(M.chasse)); g.userData = { feux, canons }; return g;
}

let TOLE2 = null; const modeles = {}; // chasseurs : une géométrie par camp
export function chasseur(ami, type = 'ch1') {
  const k = ami ? 'ami' : type === 'ch1' ? 'noir' : type; if (!modeles[k]) {
    const g = new THREE.Group(), co = new Coque(3.4), feux = [], T = ami ? 0x2f9bff : 0xff2a10; semer(ami ? 91 : 77);
const lum = new Coque(1); DETAILS[ami ? 'ch0' : type](co, lum); const m = co.finir(TOLE2 ??= (() => { const q = matieres().chasse.clone(); q.onBeforeCompile = matieres().chasse.onBeforeCompile; q.side = THREE.DoubleSide; return q; })()), e = lum.finir(braise(T, 2.2)); m.geometry.scale(.58, .58, .58); e.geometry.scale(.58, .58, .58); if (!ami) { const C = m.geometry.attributes.color; for (let i = 0; i < C.count; i++) C.setXYZ(i, C.getX(i) * 1.15, C.getY(i) * .8, C.getZ(i) * .78); } g.add(m, e); for (const s of [-1, 1]) { const f = flamme(ami ? 0x3fa8ff : 0xff4a18, .5, 6.5); f.position.set(s * (ami ? 1.45 : 1.02), 0, ami ? 3.75 : 3.2); g.add(f); feux.push(f); } modeles[k] = g;
  }
  const c = modeles[k].clone(true); c.userData = { nom: k }; c.scale.setScalar(type === 'commandant' ? 2.1 : 1.7); return c;
}

// ---- les géants : croiseur et station. Rend { groupe, moities, boites, noyaux }
function hérisser(co, x0, x1, y, z0, z1, n, h, sens) { for (let i = 0; i < n; i++) { const w = al(14, 2), p = al(26, 4), t = al(h, 1); co.boite(al(x1, x0), y + sens * t / 2, al(z1, z0), w, t, p, al(1.35, .6)); } }
export function croiseur(taille, noyaux, g0, ami, abord) {
  semer(1000 + g0 * 77); const M = matieres(), g = new THREE.Group(), moities = [], boites = [], pts = [], L = 230 * taille, l = 34 * taille, h = 20 * taille;
  for (const k of [-1, 1]) {
    const co = new Coque(70), m = new THREE.Group();
    if (k < 0) { co.loft([[-2, -2, -L], [2, -2, -L], [2, 2, -L], [-2, 2, -L]], [[-l * .62, -h * .5, -L * .42], [l * .62, -h * .5, -L * .42], [l * .45, h * .5, -L * .42], [-l * .45, h * .5, -L * .42]], .9); co.loft([[-l * .62, -h * .5, -L * .42], [l * .62, -h * .5, -L * .42], [l * .45, h * .5, -L * .42], [-l * .45, h * .5, -L * .42]], [[-l * .9, -h * .62, 0], [l * .9, -h * .62, 0], [l * .6, h * .62, 0], [-l * .6, h * .62, 0]], .85); }
    else { co.loft([[-l * .9, -h * .62, 0], [l * .9, -h * .62, 0], [l * .6, h * .62, 0], [-l * .6, h * .62, 0]], [[-l, -h * .7, L * .72], [l, -h * .7, L * .72], [l * .7, h * .75, L * .72], [-l * .7, h * .75, L * .72]], .85); co.boite(0, h * 1.0, L * .42, l * .8, h * .8, L * .42, 1.05, { fin: .6, finh: .5, biais: -h * .15 }); co.boite(0, h * 1.6, L * .5, l * .42, h * .7, L * .16, 1.2, { fin: .7 }); co.boite(0, h * 2.4, L * .52, 3 * taille, h * 1.5, 8 * taille, .8, { fin: .5 }); for (const s of [-1, 1]) { co.boite(s * l * 1.15, -h * .1, L * .38, l * .5, h * .6, L * .5, .75, { fin: .4, finh: .6 }); co.boite(s * l * .32, h * 2.0, L * .54, 1.6, h, 4, .8); } }
    const a = k < 0 ? -L * .8 : 0, b = k < 0 ? 0 : L * .7, W = k < 0 ? .4 : .62;
    hérisser(co, -l * W, l * W, h * .52, a, b, 90, 7 * taille, 1); hérisser(co, -l * W, l * W, -h * .5, a, b, 70, 9 * taille, -1); for (let i = 0; i < 50; i++) { const z = al(b, a), s = al() < .5 ? -1 : 1, q = l * (k < 0 ? .3 + .5 * (1 + z / L) : .88); co.boite(s * q, al(h * .35, -h * .35), z, al(9, 3), al(7, 2), al(34, 6), al(1.35, .6)); } for (let i = 0; i < 9; i++) co.boite(al(l * .4, -l * .4), h * .7 + 8, al(b, a), .8, al(34, 12) * taille, .8, .7);
    m.add(co.finir(ami ? M.bleu : M.geant)); g.add(m); moities.push(m); for (const s of [-1, 1]) for (let i = 0; i < 4; i++) { const z = k * L * (.12 + i * .15), q = k < 0 ? l * mix(.76, .5, i / 3) : l * .98; trait(m, [s * q, h * .12, z], [s * q * (k < 0 ? .93 : 1), h * .12, z + L * .07], 1.5, ami ? 0x3aa6ff : 0xff3c18); }
    if (k > 0) for (const [x, y, r] of [[-l * .55, 0, 9], [l * .55, 0, 9], [0, h * .1, 12]]) { const R = r * taille, f = flamme(ami ? 0x2f8cff : 0xff4a1a, R * .9, 90 * taille), d = new THREE.Mesh(new THREE.CircleGeometry(R, 32), chambre(f.material.uniforms, R / .7)); d.position.set(x, y, L * .727); f.position.copy(d.position); const bo = new Coque(30); bo.tore(x, y, L * .728, R * 1.08, R * .16, 1.25, {}, Math.PI * 2, 30); bo.tore(x, y, L * .728 + R * .28, R * 1.2, R * .09, .8, {}, Math.PI * 2, 30); for (let i = 0; i < 10; i++) { const a = i * .6283; bo.boite(x + Math.cos(a) * R * 1.2, y + Math.sin(a) * R * 1.2, L * .728 + R * .12, R * .2, R * .2, R * .62, i % 2 ? 1.3 : .8); } m.add(bo.finir(ami ? M.bleu : M.geant), d, f); }
  }
  let quais = null; if (ami || abord || noyaux > 5) { const co = new Coque(40), z = L * .05, p = L * .06, x = l * 1.02; quais = [-1, 1].map(s => [s * l * 1.32, -h * .02, z]); for (const s of [-1, 1]) { co.boite(s * x, h * .42, z, l * .6, h * .16, p * 2.3, 1.2); co.boite(s * x, -h * .46, z, l * .6, h * .16, p * 2.3, 1.2); for (const e of [-1, 1]) co.boite(s * x, -h * .02, z + e * p * 1.05, l * .6, h, p * .22, 1.1); const e = bouche(p * 1.9, h * .74, ami ? 0x7cc4ff : 0xff6a3a); e.position.set(s * l * 1.12, -h * .02, z); e.rotation.y = s * Math.PI / 2; g.add(e); for (let i = 0; i < 6; i++) { const b = new THREE.Mesh(new THREE.BoxGeometry(l * .05, h * .03, p * .1), braise(0xffffff, 3)); b.position.set(s * l * 1.33, h * .36, z + (i - 2.5) * p * .32); g.add(b); } } g.add(co.finir(ami ? M.bleu : M.geant)); }
  boites.push([0, 0, -L * .45, l * .55, h * .75, L * .5], [0, h * .3, L * .36, l * 1.1, h * 1.3, L * .38]);
  if (noyaux) for (let i = 0; i < noyaux; i++) { const f = noyaux === 1 ? .5 : i / (noyaux - 1), z = -L * .5 + f * L * 1.05, haut = i % 2 === 0; const av = z < 0, o = noyau(taille); o.position.set(haut ? 0 : (i % 4 === 1 ? 1 : -1) * l * (av ? .75 : 1.1), haut ? h * (av ? 1.0 : z > L * .3 ? 2.4 : z > -L * .06 ? 1.95 : 1.1) : 0, z); moities[av ? 0 : 1].add(o); pts.push(o); }
  g.userData = { moities, boites, noyaux: pts, rayon: L, quais, demi: l }; return g;
}
export function noyau(t) { const g = new THREE.Group(), a = new THREE.Mesh(new THREE.IcosahedronGeometry(6.5 * t, 1), braise(0xff2a12, 3.2)), b = new THREE.Mesh(new THREE.TorusGeometry(9.5 * t, 1.1 * t, 6, 20), matieres().chasse), c = b.clone(); a.name = 'coeur'; b.geometry.setAttribute('color', new THREE.Float32BufferAttribute(new Float32Array(b.geometry.attributes.position.count * 3).fill(1), 3)); c.rotation.x = Math.PI / 2; g.add(a, b, c); g.userData = { vie: 130, max: 130, r: 13 * t }; return g; }

export function station() { // la cité en anneaux : ponts blindés, tours, serre sous verre, lumières bleues
  semer(4242); const M = matieres(), co = new Coque(64), clair = new Coque(26), or = new Coque(18), g = new THREE.Group();
  const arc = (c, R, e, y, ep, n = 96, pas = 1) => { for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2, b = (i + (i % 8 === 7 ? .9 : 1)) / n * Math.PI * 2, s = (q, r, z) => [Math.cos(q) * r, z, Math.sin(q) * r], k = q => [s(q, R - e, y - ep * .5), s(q, R - e * .8, y - ep), s(q, R + e * .8, y - ep), s(q, R + e, y - ep * .4), s(q, R + e, y + ep * .4), s(q, R + e * .8, y + ep), s(q, R - e * .8, y + ep), s(q, R - e, y + ep * .5)]; if (i % pas === 0) c.loft(k(a), k(b), [1.15, .9, 1.05, .8][i % 4], false); } };
  const pose = (c, a, r, y, l, h, p, t) => { c.m.makeRotationY(-a).setPosition(Math.cos(a) * r, y, Math.sin(a) * r); c.boite(0, 0, 0, l, h, p, t); c.m.identity(); };
  arc(co, 232, 30, 0, 10); arc(clair, 262, 3, 3, 3, 96); arc(clair, 236, 10, 12, 2.4, 96); arc(clair, 201, 2.5, 6, 3); arc(co, 150, 18, 4, 7); arc(clair, 150, 6, 12, 2); arc(co, 78, 24, 8, 8); arc(or, 118, 3, 2, 2.5, 72, 2); arc(co, 214, 12, -20, 8); arc(or, 243, 5, -13, 3, 96, 2);
  for (let i = 0; i < 48; i++) { const a = i / 48 * Math.PI * 2; pose(clair, a, 232 + al(14, -14), 13 + al(4, 0), al(22, 9), al(7, 3), al(14, 6), al(1.4, .8)); if (i % 2) pose(co, a, 262, 0, 9, al(18, 9), 8, 1); if (i % 3 === 0) pose(or, a, 150 + al(8, -8), 14, 9, 5, 7, 1); }
  for (let i = 0; i < 8; i++) { const a = i / 8 * Math.PI * 2 + .2; pose(co, a, 170, 2, 130, 7, 13, .95); pose(clair, a, 170, 7, 126, 2, 5, 1.3); pose(or, a, 170, -4, 120, 2, 4, 1);
    const R = 236, H = i % 2 ? 70 : 118, x = Math.cos(a) * R, z = Math.sin(a) * R; co.tube(x, H / 2 - 4, z, 17, 9, H, 8, 1, 'y'); clair.tube(x, H * .7, z, 13.5, 12, 6, 8, 1.3, 'y'); co.tube(x, H + 14, z, 7, 3, 40, 8, .9, 'y'); clair.tube(x, H + 52, z, 1.4, .3, 50, 6, .8, 'y'); co.tube(x, -36, z, 5, 14, 50, 8, .9, 'y'); for (let j = 0; j < 5; j++) pose(j % 2 ? clair : co, a, R + al(16, -16), al(H * .6, 10), al(12, 5), al(24, 8), al(12, 5), al(1.3, .7)); }
  // flèche centrale
  let y = 0; for (const [r0, r1, h, c] of [[56, 48, 34, co], [51, 50, 5, clair], [40, 32, 56, co], [35, 34, 5, clair], [26, 20, 74, co], [23, 22, 4, or], [15, 9, 80, co], [10, 9, 4, clair], [6, 2, 90, co], [1.4, .2, 70, clair]]) { c.tube(0, 14 + y + h / 2, 0, r0, r1, h, 12, 1, 'y'); y += h; }
  for (let i = 0; i < 12; i++) { const a = i / 12 * 6.283; pose(co, a, 34, 60 + al(20, 0), 10, al(110, 50), 8, al(1.2, .8)); pose(clair, a, 24, 130, 5, al(80, 40), 4, 1.2); }
  y = 0; for (const [r0, r1, h, c] of [[44, 58, 40, co], [30, 40, 46, co], [33, 33, 4, or], [12, 24, 60, co], [1, 9, 70, clair]]) { c.tube(0, -4 - y - h / 2, 0, r0, r1, h, 12, .95, 'y'); y += h; }
  // panneaux solaires et serres
  for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + .6; for (const e of [-1, 1]) { const p = new THREE.Mesh(new THREE.BoxGeometry(110, .8, 34), M.solaire); p.position.set(Math.cos(a) * 335 - Math.sin(a) * e * 22, 2, Math.sin(a) * 335 + Math.cos(a) * e * 22); p.rotation.y = -a; g.add(p); } pose(clair, a, 320, 2, 130, 3, 4, 1.2);
    const s = new THREE.Mesh(new THREE.SphereGeometry(17, 32, 14, 0, 6.2832, 0, Math.PI / 2), M.dome), b = a + .52; s.position.set(Math.cos(b) * 150, 11, Math.sin(b) * 150); const v = new THREE.Mesh(new THREE.SphereGeometry(13, 14, 7, 0, 6.2832, 0, Math.PI / 2), new THREE.MeshStandardMaterial({ color: 0x2f7a3c, emissive: 0x1c6a34, emissiveIntensity: .8, roughness: 1, flatShading: true })); v.scale.y = .55; v.position.copy(s.position); g.add(v, s); }
  const L = new THREE.InstancedMesh(new THREE.SphereGeometry(1.5, 8, 6), braise(0x49b4ff, 5), 104), m4 = new THREE.Matrix4(); for (let i = 0; i < 104; i++) { const a = i / 104 * 6.2832; L.setMatrixAt(i, m4.makeTranslation(Math.cos(a) * 263, i % 2 ? 6 : -5, Math.sin(a) * 263)); } g.add(L);
  g.add(co.finir(M.bleu), clair.finir(M.clair), or.finir(M.or)); g.userData = { rayon: 262, boites: [[0, 100, 0, 46, 260, 46]] }; return g;
}
// une roche lisse : les sommets confondus partagent la même normale, sinon chaque triangle prend sa propre lumière
export function lisser(g) { g.computeVertexNormals(); const P = g.attributes.position, N = g.attributes.normal, T = new Map(), K = []; for (let i = 0; i < P.count; i++) { const c = Math.round(P.getX(i) * 2e3) + ',' + Math.round(P.getY(i) * 2e3) + ',' + Math.round(P.getZ(i) * 2e3); let e = T.get(c); if (!e) T.set(c, e = [0, 0, 0]); e[0] += N.getX(i); e[1] += N.getY(i); e[2] += N.getZ(i); K.push(e); } K.forEach((e, i) => { const l = Math.hypot(...e) || 1; N.setXYZ(i, e[0] / l, e[1] / l, e[2] / l); }); return g; }
// le grain : bosses, fissures et poussière calculées au pixel, à la taille du rocher
export function matiereRoche(o, ech = 1) { const m = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: .95, metalness: .04, ...o }), pho = { value: photo('roche_c') }; m.onBeforeCompile = s => { s.uniforms.pho = pho;
  s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vRoc, vNro;').replace('#include <begin_vertex>', `#include <begin_vertex>\nvNro = normal; vRoc = position * ${ech.toFixed(3)};\n#ifdef USE_INSTANCING\nvRoc *= clamp(length(instanceMatrix[0].xyz) * .09, 1., 3.2); vRoc += fract(float(gl_InstanceID) * .37) * 9.;\n#endif`);
  s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>
varying vec3 vRoc, vNro; uniform sampler2D pho; vec3 poids;
vec3 rocP(vec3 p) { p *= .85; return texture2D(pho, p.zy).rgb * poids.x + texture2D(pho, p.xz).rgb * poids.y + texture2D(pho, p.xy).rgb * poids.z; }
float rh(vec3 p) { p = fract(p * .3183 + .1); p *= 17.; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float rn(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(mix(rh(i), rh(i + vec3(1, 0, 0)), f.x), mix(rh(i + vec3(0, 1, 0)), rh(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(rh(i + vec3(0, 0, 1)), rh(i + vec3(1, 0, 1)), f.x), mix(rh(i + vec3(0, 1, 1)), rh(i + 1.), f.x), f.y), f.z); }
float rocH(vec3 p) { return rn(p * 3.1) * .42 + dot(rocP(p), vec3(.36)); }
float rocV;`).replace('#include <color_fragment>', `#include <color_fragment>
poids = pow(abs(normalize(vNro)), vec3(4.)); poids /= poids.x + poids.y + poids.z; vec3 ph = rocP(vRoc); rocV = rn(vRoc * 3.1) * .42 + dot(ph, vec3(.36)); diffuseColor.rgb *= mix(vec3(1.), ph / max(.05, dot(ph, vec3(.333))), .4); { float veine = smoothstep(.62, .75, rn(vRoc * 2.3 + 7.)); diffuseColor.rgb *= .12 + 1.9 * rocV * rocV * 2.; diffuseColor.rgb = mix(diffuseColor.rgb, diffuseColor.rgb * vec3(1.35, 1.02, .78), veine * .6); }`).replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>
{ vec3 px = dFdx(vViewPosition), py = dFdy(vViewPosition), qx = dFdx(vRoc), qy = dFdy(vRoc); float pas = length(qx) + length(qy), loin = 1. - smoothstep(.05, .22, pas);
if (loin > .01) { vec3 r1 = cross(py, normal), r2 = cross(normal, px); float dt = dot(px, r1) * faceDirection, u = (length(px) + length(py)) / max(1e-6, pas) * .13; vec3 gr = sign(dt) * u * ((rocH(vRoc + qx) - rocV) * r1 + (rocH(vRoc + qy) - rocV) * r2); normal = normalize(abs(dt) * normal - gr * loin); } }`); }; m.customProgramCacheKey = () => 'roche' + ech; return m; }
// bruit doux en 3D, pour la forme des roches
const hR = (x, y, z) => { const s = Math.sin(x * 127.1 + y * 311.7 + z * 74.7) * 43758.5453; return s - Math.floor(s); }, bR = (x, y, z) => { const X = Math.floor(x), Y = Math.floor(y), Z = Math.floor(z), d = t => t * t * (3 - 2 * t), a = d(x - X), b = d(y - Y), c = d(z - Z), m = (p, q, t) => p + (q - p) * t; return m(m(m(hR(X, Y, Z), hR(X + 1, Y, Z), a), m(hR(X, Y + 1, Z), hR(X + 1, Y + 1, Z), a), b), m(m(hR(X, Y, Z + 1), hR(X + 1, Y, Z + 1), a), m(hR(X, Y + 1, Z + 1), hR(X + 1, Y + 1, Z + 1), a), b), c); };
// un bloc arraché à plus gros que lui : des cassures planes, des arêtes émoussées, des cratères, puis le détail
export function roc(k, fin = 5, forme = [1.15, .86, 1], crateres = 7) {
  const g = new THREE.IcosahedronGeometry(1, fin), p = g.attributes.position, v = new THREE.Vector3(), c = [], hz = () => new THREE.Vector3(al() - .5, al() - .5, al() - .5).normalize(); semer(300 + k * 19); const plans = [], cr = []; for (let i = 0; i < 15; i++) plans.push([hz(), al(1.02, .74)]); for (let i = 0; i < crateres; i++) cr.push([hz(), al(.42, .13)]);
  for (let i = 0; i < p.count; i++) { v.fromBufferAttribute(p, i).normalize(); let m = 0, o = 0; for (const [n, d] of plans) { const q = Math.max(0, v.dot(n)) / d; m += q ** 18; } let r = Math.min(1.16, 1.02 / Math.max(.8, m ** (1 / 18))); const x = v.x + k * 3.7, y = v.y, z = v.z, b = bR(x * 2.3, y * 2.3, z * 2.3) - .5, f = 1 - Math.abs(bR(x * 4.6 + 9, y * 4.6, z * 4.6) * 2 - 1), d = bR(x * 11, y * 11 + 5, z * 11) - .5; r += b * .22 - f ** 4 * .07 + d * .05; o += f ** 4 * .3 - d * .22;
    for (const [n, s] of cr) { const a = v.angleTo(n) / s; if (a < 1.5) { r += (a < 1 ? -.3 * (1 - a * a) : 0) * s + Math.exp(-((a - 1.02) ** 2) * 45) * .09 * s; if (a < 1) o += .34 * (1 - a * a); else o -= .1 * Math.exp(-((a - 1.02) ** 2) * 45); } } v.multiplyScalar(r); p.setXYZ(i, v.x * forme[0], v.y * forme[1], v.z * forme[2]); const t = Math.max(.25, .84 - o); c.push(t, t * .965, t * .925); }
  g.setAttribute('color', new THREE.Float32BufferAttribute(c, 3)); return lisser(g);
}
export const rocher = (k, fin = 5) => roc(k, fin); // les astéroïdes contre lesquels on se cogne
