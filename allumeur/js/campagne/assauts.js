// Les façons d'attaquer. À chaque combat on tire un plan, une formation, une direction et des effectifs : jamais deux fois de suite les mêmes.
import * as THREE from '../../lib/three.module.min.js';
const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z), al = (a, b) => a + Math.random() * (b - a), un = l => l[Math.floor(Math.random() * l.length)];
export const FORMES = ['fleche', 'ligne', 'mur', 'losange', 'colonne', 'paires', 'essaim', 'couronne'];
export const PLANS = ['tenaille', 'pique', 'embuscade', 'escorte', 'vagues', 'feinte', 'frontal', 'cercle', 'dessous'];
// ce qu'on a joué récemment reste en mémoire d'une partie à l'autre
let vus = []; try { vus = JSON.parse(localStorage.getItem('sn_assauts') || '[]'); } catch (e) { vus = []; }
export const journal = [];
export function tirer() { let k; for (let i = 0; i < 40; i++) { k = { plan: un(PLANS), forme: un(FORMES), cap: Math.floor(Math.random() * 8) }; if (!vus.slice(-3).some(v => v.startsWith(k.plan + '|')) && !vus.slice(-2).some(v => v.split('|')[1] === k.forme) && !vus.slice(-1).some(v => +v.split('|')[2] === k.cap)) break; } const s = `${k.plan}|${k.forme}|${k.cap}`; vus.push(s); vus = vus.slice(-8); journal.push(s); if (journal.length > 40) journal.shift(); try { localStorage.setItem('sn_assauts', JSON.stringify(vus)); } catch (e) { /* navigation privée */ } return k; }
const equipe = n => Array.from({ length: n }, (_, i) => i === n - 1 && n > 2 && Math.random() < .5 ? un(['lourd', 'eclaireur', 'soutien']) : i === 1 && Math.random() < .22 ? 'eclaireur' : 'chasseur');
// G : la guerre ; o : { camp, n, p, r (distance), but (point ou fonction), garde (rayon), saut, front, rochers }
export function assaut(G, o) {
  const k = tirer(), P = typeof o.p === 'function' ? o.p() : o.p, a0 = k.cap / 8 * 6.283 + al(-.35, .35), R = o.r || 1000, but = o.but || o.p, l = [], dir = (a, y = 0) => V(Math.sin(a), y, Math.cos(a)).normalize(), haut = () => al(-160, 160);
  const groupe = (n, d, x = {}) => { if (n < 1) return; const go = () => { const Q = typeof o.p === 'function' ? o.p() : o.p, p = x.p || Q.clone().addScaledVector(d, R * (x.k || 1)).add(V(0, x.y ?? haut(), 0)); const e = G.escadron({ camp: o.camp, type: x.type || equipe(n), p, dir: x.dir || Q.clone().sub(p).normalize(), ordre: { t: 'garder', p: but, r: o.garde || 380 }, saut: x.saut ?? o.saut, front: o.front, forme: x.forme || k.forme, mission: o.mission }); Object.assign(e, x.e || {}); l.push(...e.u); if (o.nes) o.nes(e.u); return e; }; if (x.t) G.plusTard(x.t, go, o.front); else go(); };
  const n = o.n, m = Math.ceil(n / 2); if (k.plan === 'tenaille') { groupe(m, dir(a0)); groupe(n - m, dir(a0 + Math.PI + al(-.4, .4))); }
  else if (k.plan === 'pique') groupe(n, dir(a0, 1.5), { y: 0, k: .9 });
  else if (k.plan === 'dessous') groupe(n, dir(a0, -1.3), { y: 0, k: .9 });
  else if (k.plan === 'embuscade') { const J = G.X.J.p, gros = (o.rochers ? o.rochers() : []).filter(c => c.s > 22 && c.p.distanceTo(P) < 1500 && c.p.distanceTo(J) > 420).sort((a, b) => b.s - a.s).slice(0, 6), c = gros.length && un(gros), p = c ? c.p.clone().add(c.p.clone().sub(J).normalize().multiplyScalar(c.s + 55)) : P.clone().addScaledVector(dir(a0), 620).add(V(0, -260, 0)); groupe(n, dir(a0), { p, saut: false, forme: 'essaim', e: { guet: p.clone() } }); }
  else if (k.plan === 'escorte') groupe(Math.max(2, n), dir(a0), { type: [un(['lourd', 'soutien', 'lourd']), ...Array(Math.max(1, n - 1)).fill('chasseur')], forme: 'couronne' });
  else if (k.plan === 'vagues') { const c = Math.max(1, Math.round(n / 3)); groupe(c, dir(a0)); groupe(c, dir(a0 + al(.6, 1.4)), { t: al(5, 8) }); groupe(n - 2 * c, dir(a0 - al(.6, 1.4)), { t: al(11, 16) }); }
  else if (k.plan === 'feinte') groupe(n, dir(a0), { e: { feinte: al(7, 11) } });
  else if (k.plan === 'cercle') for (let i = 0; i < n; i += 2) groupe(Math.min(2, n - i), dir(a0 + i / n * 6.283), { forme: 'paires' });
  else groupe(n, dir(a0), { forme: un(['mur', 'ligne', 'fleche']) }); return l; }
