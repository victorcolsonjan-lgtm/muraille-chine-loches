// Où l'on peut poser le pied, ce qui arrête un corps, ce qui arrête la caméra.
import { MONDE, clamp } from './base.js';
import { solTerrain, plafond, PONTS, surPont } from './terrain.js';
import { OBST } from './macon.js';
export const LP = Object.values(PONTS), HERSES = [], ARENE = { on: 0, x0: 0, x1: 0, z0: 0, z1: 0 }; // herses et murs provisoires : {x0,x1,z0,z1,y0,y1,on}
export function sol(x, z, y = 1e9) { let h = solTerrain(x, z); for (const P of LP) { const t = surPont(P, x, z); if (t >= 0) { const k = P.y(t); if (k < y + .9 && k > h - .3) h = Math.max(h, k); } } return h; }
export const tablier = (x, z, y) => LP.some(P => { const t = surPont(P, x, z, .1); return t >= 0 && Math.abs(P.y(t) - y) < 1; });
export function libre(x, z, y, x0, z0, r = .34) {
  const g = x0 !== undefined, h = sol(x, z, y); if (h < y - 1.1 || h > y + (g ? 1.2 : .8) || h < MONDE.LAVE + 2 && h < y || h < -.5 && x < -70 && h < y) return false; if (ARENE.on && x0 === undefined && y > ARENE.y - 3 && (x < ARENE.x0 || x > ARENE.x1 || z < ARENE.z0 || z > ARENE.z1)) return false; if (x < -234 || x > 246 || z < -100 || z > 92) return false;
  if (!g && !tablier(x, z, h)) { const e = .55; for (const [a, b] of [[e, 0], [-e, 0], [0, e], [0, -e]]) if (sol(x + a, z + b, y) < h - 1.15) return false; }
  const bt = o => x > o.x0 - r && x < o.x1 + r && z > o.z0 - r && z < o.z1 + r && !(g && x0 > o.x0 - r && x0 < o.x1 + r && z0 > o.z0 - r && z0 < o.z1 + r);
  for (const o of OBST) { if (y > o.y1 - .2 || y + 1.8 < o.y0) continue; if (o.r !== undefined ? (x - o.x) ** 2 + (z - o.z) ** 2 < (g ? Math.min((o.r + r) ** 2, (x0 - o.x) ** 2 + (z0 - o.z) ** 2) : (o.r + r) ** 2) : bt(o)) return false; } for (const o of HERSES) if (o.on && y < o.y1 && y + 1.8 > o.y0 && bt(o)) return false; return true;
}
export const bouche = (x, y, z) => { const t = solTerrain(x, z); if (t > y - .35 || y > plafond(x, z) - .7 && t < y) return true; for (const P of LP) { const s = surPont(P, x, z); if (s >= 0) { const k = P.y(s); if (y < k + .25 && y > k - 1.3) return true; } } for (const o of OBST) if (y > o.y0 && y < o.y1 + .2 && (o.r !== undefined ? o.r > 1 && (x - o.x) ** 2 + (z - o.z) ** 2 < (o.r * .9 + .25) ** 2 : x > o.x0 - .25 && x < o.x1 + .25 && z > o.z0 - .25 && z < o.z1 + .25)) return true; return false; };
