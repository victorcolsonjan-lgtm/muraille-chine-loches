// Où l'on peut poser le pied, ce qui arrête un corps, ce qui arrête la caméra. Les obstacles sont rangés par cases.
import { MONDE, clamp } from './base.js';
import { solTerrain, PONTS, surPont, glace, dFaille } from './terrain.js';
import { OBST } from './macon.js';
export const LP = Object.values(PONTS), HERSES = [], ARENE = { on: 0, x0: 0, x1: 0, z0: 0, z1: 0 }; // herses et murs provisoires : {x0,x1,z0,z1,y0,y1,on}
export const MARCHES = []; // planchers en hauteur : {x0,x1,z0,z1,y} ou {x,z,r,y} ; y nombre ou fonction (x, z)
const C = 16, NX = Math.ceil(MONDE.L / C) + 2, cases = new Map(), kM = new Map(); let rangs = 0; const cle = (x, z) => Math.floor((x - MONDE.x0) / C) + 1 + (Math.floor((z - MONDE.z0) / C) + 1) * NX;
const ranger = (o, M) => { const [x0, x1, z0, z1] = o.r !== undefined ? [o.x - o.r, o.x + o.r, o.z - o.r, o.z + o.r] : [o.x0, o.x1, o.z0, o.z1]; for (let i = Math.floor((x0 - 1 - MONDE.x0) / C); i <= Math.floor((x1 + 1 - MONDE.x0) / C); i++) for (let j = Math.floor((z0 - 1 - MONDE.z0) / C); j <= Math.floor((z1 + 1 - MONDE.z0) / C); j++) { const k = i + 1 + (j + 1) * NX; let L = M.get(k); if (!L) M.set(k, L = []); L.push(o); } };
const VIDE = []; export const autour = (x, z) => { while (rangs < OBST.length) ranger(OBST[rangs++], cases); return cases.get(cle(x, z)) || VIDE; }; let rm = 0; const planchers = (x, z) => { while (rm < MARCHES.length) ranger(MARCHES[rm++], kM); return kM.get(cle(x, z)) || VIDE; };
export function sol(x, z, y = 1e9) {
  let h = solTerrain(x, z); if (h < .03 && h > -4 && glace(x, z)) h = .03; for (const P of LP) { if (Math.abs(x - P.ax) > P.L + 5 || Math.abs(z - P.az) > P.L + 5) continue; const t = surPont(P, x, z); if (t >= 0) { const k = P.y(t); if (k < y + .9 && k > h - .3) h = Math.max(h, k); } }
  for (const o of planchers(x, z)) if (o.r !== undefined ? (x - o.x) ** 2 + (z - o.z) ** 2 < o.r * o.r : x > o.x0 && x < o.x1 && z > o.z0 && z < o.z1) { const k = typeof o.y === 'function' ? o.y(x, z) : o.y; if (k < y + .9 && k > h - .3) h = Math.max(h, k); } return h;
}
export const tablier = (x, z, y) => LP.some(P => { const t = surPont(P, x, z, .1); return t >= 0 && Math.abs(P.y(t) - y) < 1; });
export function libre(x, z, y, x0, z0, r = .34) {
  const g = x0 !== undefined, h = sol(x, z, y); if (h < y - 1.1 || h > y + (g ? 1.2 : .8) || h < -.6 && h > -16 && dFaille(x, z)[0] > 3 && h < y) return false; if (ARENE.on && x0 === undefined && y > ARENE.y - 3 && (x < ARENE.x0 || x > ARENE.x1 || z < ARENE.z0 || z > ARENE.z1)) return false; if (x < MONDE.x0 + 9 || x > MONDE.x1 - 9 || z < MONDE.z0 + 9 || z > MONDE.z1 - 9) return false;
  if (!g && !tablier(x, z, h)) { const e = .55; for (const [a, b] of [[e, 0], [-e, 0], [0, e], [0, -e]]) { const k = sol(x + a, z + b, y); if (k < h - 1.15) return false; if (k > h + .78 && h > y + .02) return false; } }
  const bt = o => x > o.x0 - r && x < o.x1 + r && z > o.z0 - r && z < o.z1 + r && !(g && x0 > o.x0 - r && x0 < o.x1 + r && z0 > o.z0 - r && z0 < o.z1 + r);
  for (const o of autour(x, z)) { if (y > o.y1 - .2 || y + 1.8 < o.y0) continue; if (o.r !== undefined ? (x - o.x) ** 2 + (z - o.z) ** 2 < (g ? Math.min((o.r + r) ** 2, (x0 - o.x) ** 2 + (z0 - o.z) ** 2) : (o.r + r) ** 2) : bt(o)) return false; } for (const o of HERSES) if (o.on && y < o.y1 && y + 1.8 > o.y0 && bt(o)) return false; return true;
}
export const bouche = (x, y, z) => { const t = solTerrain(x, z); if (t > y - .35) return true; for (const P of LP) { const s = surPont(P, x, z); if (s >= 0) { const k = P.y(s); if (y < k + .25 && y > k - 1.3) return true; } } for (const o of planchers(x, z)) if (o.r !== undefined ? (x - o.x) ** 2 + (z - o.z) ** 2 < (o.r + .2) ** 2 : x > o.x0 && x < o.x1 && z > o.z0 && z < o.z1) { const k = typeof o.y === 'function' ? o.y(x, z) : o.y; if (y < k + .3 && y > k - (o.ep || 1.5)) return true; } for (const o of autour(x, z)) if (y > o.y0 && y < o.y1 + .2 && (o.r !== undefined ? o.r > 1 && (x - o.x) ** 2 + (z - o.z) ** 2 < (o.r * .9 + .25) ** 2 : x > o.x0 - .25 && x < o.x1 + .25 && z > o.z0 - .25 && z < o.z1 + .25)) return true; return false; };
