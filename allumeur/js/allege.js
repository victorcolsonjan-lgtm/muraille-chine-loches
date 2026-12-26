// De loin, un soldat se dessine avec bien moins de triangles : on regroupe les points voisins, la forme et les couleurs restent.
import * as THREE from '../lib/three.module.min.js';
const vus = new WeakMap();
export function alleger(g, c = .03) {
  let r = vus.get(g); if (r) return r; const P = g.attributes.position, N = g.attributes.normal, I = g.index, n = I ? I.count : P.count; if (n < 1500 || !N) { vus.set(g, g); return g; }
  const cle = new Map(), rep = new Uint32Array(P.count), C = g.attributes.color;
  for (let i = 0; i < P.count; i++) { const nx = Math.round(N.getX(i) * 1.1) + 1, ny = Math.round(N.getY(i) * 1.1) + 1, nz = Math.round(N.getZ(i) * 1.1) + 1, k = ((Math.round(P.getX(i) / c) + 512) * 1048576 + (Math.round(P.getY(i) / c) + 512) * 1024 + Math.round(P.getZ(i) / c) + 512) * 108 + (nx * 9 + ny * 3 + nz) * 4 + (C ? Math.min(3, Math.floor((C.getX(i) + C.getY(i) + C.getZ(i)) * 2)) : 0); const v = cle.get(k); if (v === undefined) { cle.set(k, i); rep[i] = i; } else rep[i] = v; }
  const l = [], faits = new Set(); for (let i = 0; i < n; i += 3) { const a = rep[I ? I.getX(i) : i], b = rep[I ? I.getX(i + 1) : i + 1], d = rep[I ? I.getX(i + 2) : i + 2]; if (a === b || b === d || a === d) continue; const m = Math.min(a, b, d), M = Math.max(a, b, d), q = (m * 1e6 + (a + b + d - m - M)) + M / 1e6; if (faits.has(q)) continue; faits.add(q); l.push(a, b, d); }
  if (l.length > n * .75) { vus.set(g, g); return g; } r = new THREE.BufferGeometry(); for (const k in g.attributes) r.setAttribute(k, g.attributes[k]); r.setIndex(l); r.boundingSphere = g.boundingSphere; r.boundingBox = g.boundingBox; vus.set(g, r); return r;
}
// loin : 0 tout, 1 allégé sans ombre
export function distance(perso, loin) { const u = perso.userData; if (u.loin === loin) return; u.loin = loin; u.mailles ??= (() => { const l = []; perso.traverse(o => { if (o.isMesh && !o.isInstancedMesh && !o.isSkinnedMesh) l.push([o, o.geometry, o.castShadow]); }); return l; })(); for (const [o, g, s] of u.mailles) { if (loin) o.geometry = alleger(g); else o.geometry = g; o.castShadow = s && !loin; } }
