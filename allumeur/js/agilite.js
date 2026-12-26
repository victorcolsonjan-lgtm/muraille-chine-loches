// Agilité des soldats : les mêmes gestes que le joueur, avec les mêmes règles.
// Roulade (0,55 s, intouchable, puis récupération), accroupi, couverture, tir chargé, coup de crosse, grenade ; bouclier pour les chefs.
import * as THREE from '../lib/three.module.min.js';
import * as son from './son.js';
import { tenter, assaut } from './corps.js';
import { conseil } from './conseils.js';
const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z), borne = (x, a, b) => Math.max(a, Math.min(b, x)), al = (a, b) => a + Math.random() * (b - a);
import { roule as enBoule } from './allures.js';
export const ROULADE = .55, VROULE = 8.6;
// hauteur que l'on peut toucher : debout, accroupi
export const taille = e => ((e.g && e.g.userData.haute) || (e.boss ? 2.4 : 1.95)) * (e.chute && !e.chute.leve ? .35 : 1) - (e.bas > 0 ? (e.boss ? .75 : .62) : 0);
export const torse = e => e.chute ? .3 : e.roul > 0 ? .7 : e.bas > 0 ? .85 : e.boss ? 1.5 : 1.25;
// 0 : maladroit, 1 : aussi vif que le joueur
export function adresse(I, e) { if (e.boss) return 1; const b = I.gens ? .3 + (I.dur || 0) * .075 : .38 + (I.chapitre || 0) * .16; return borne((e.camp === 0 ? .5 : b) + (e.grade ? .2 : 0), .2, .95); }
const libre = (I, e, w, l) => I.libreEn(e.p.x + w.x * l, e.p.z + w.z * l, .4) && I.libreEn(e.p.x + w.x * l * .5, e.p.z + w.z * l * .5, .4);
export function rouler(I, e, de, A) { // de : d'où vient le danger
  const w = e.p.clone().sub(de).setY(0).normalize(), c = Math.random() < .5 ? 1 : -1; for (const [a, l] of [[1.45 * c, 3], [-1.45 * c, 3], [.7 * c, 3], [-.7 * c, 3], [1.45 * c, 1.7], [-1.45 * c, 1.7]]) { const d = w.clone().applyAxisAngle(V(0, 1, 0), a); if (!libre(I, e, d, l)) continue; e.rd = d; e.roul = ROULADE; e.rpause = 1 + (1 - A) * 2.6 + Math.random() * .5; e.charge = 0; if (e.p.distanceTo(I.p) < 16) son.jouer('pas', .7, e.p); return true; } return false; }
// à appeler à chaque image ; vrai si le geste en cours prend toute la place
export function reflexes(I, e, dt, menace) {
  e.haut0 ??= e.haut; e.rpause = (e.rpause ?? al(.3, 1.4)) - dt; e.alerte = (e.alerte || 0) - dt; e.bas = Math.max(0, (e.bas || 0) - dt); e.crosseT = (e.crosseT || 0) - dt; e.haut = e.bas > 0 ? e.haut0 * .7 : e.haut0;
  if (e.roul > 0) { e.roul -= dt; const x = e.p.x, z = e.p.z; I.bouger(e.p, e.rd.x * VROULE * dt, e.rd.z * VROULE * dt, .36); e.v = Math.hypot(e.p.x - x, e.p.z - z) / dt; if (enBoule(e.g.userData.al)) { e.av = 1; e.face = Math.atan2(-e.rd.x, -e.rd.z); } else { e.av = 1; e.esqX = e.rd.x * Math.cos(e.face) - e.rd.z * Math.sin(e.face); } if (e.roul <= 0) { e.roul = 0; if (Math.random() < .5) e.bas = al(.3, .8); } return true; }
  if (e.alerte > 0) return false; const A = adresse(I, e); let de = null, fort = 0;
  for (const g of I.grenades || []) if ((g.camp || 0) !== e.camp && g.m.position.distanceTo(e.p) < 5) { de = g.m.position; fort = 1; }
  if (!de) for (const t of I.tirs) { if (t.camp !== undefined ? t.camp === e.camp : !t.ami || e.camp === 0) continue; const x = e.p.x - t.p.x, z = e.p.z - t.p.z, vv = t.v.x * t.v.x + t.v.z * t.v.z || 1, s = (x * t.v.x + z * t.v.z) / vv; if (s < .04 || s > .55 || Math.hypot(x - t.v.x * s, z - t.v.z * s) > .85) continue; de = t.p; fort = t.zone ? .3 : 0; break; }
  // il voit aussi qu'on le tient dans le viseur
  if (!de && e.camp !== 0 && I.cible === e && !I.mort) { e.vus = (e.vus || 0) + dt; if (e.vus > .55 - .3 * A && I.p.distanceTo(e.p) > 4) { de = I.p; e.vus = 0; } } else if (I.cible !== e) e.vus = 0;
  if (!de) return false; e.alerte = .35 + (1 - A) * 1.3; const r = Math.random() - fort * .5; if (r < A * .62 && e.rpause <= 0 && rouler(I, e, de, A)) return true; if (r < A * 1.05) e.bas = Math.max(e.bas, al(.5, 1.1)); return false; }
// ---- se mettre à l'abri d'un bloc bas, tirer par-dessus, se cacher de nouveau
function abri(I, e, m) { let q = null, b = 9; for (const w of I.murs) { if (!(w.h >= 1 && w.h <= 1.5)) continue; const cx = (w.x0 + w.x1) / 2, cz = (w.z0 + w.z1) / 2; if (Math.hypot(cx - e.p.x, cz - e.p.z) > 9) continue; const d = V(cx - m.x, 0, cz - m.z), l = d.length(); if (l < 4.5) continue; d.divideScalar(l); const k = Math.min((w.x1 - w.x0) / 2 / Math.max(.001, Math.abs(d.x)), (w.z1 - w.z0) / 2 / Math.max(.001, Math.abs(d.z))) + .62, x = cx + d.x * k, z = cz + d.z * k; if (!I.libreEn(x, z, .42) || I.zoneDe(x, z) !== I.zoneDe(e.p.x, e.p.z)) continue; if ((I.gens || I.tous).some(o => o !== e && o.vie > 0 && o.abri && Math.hypot(o.abri.x - x, o.abri.z - z) < 1.2)) continue; const n = Math.hypot(x - e.p.x, z - e.p.z); if (n < b) { b = n; q = { x, z, t: 0, n: 0, cache: 0, sort: 0 }; } } return q; }
const canon = e => V(.18, e.haut, -.85).applyAxisAngle(V(0, 1, 0), e.face).add(e.p);
// 'bouge' : il a déjà bougé ; 'muet' : il ne tire pas maintenant ; '' : à lui de faire comme d'habitude
export function tactique(I, e, dt, c, d) {
  const A = adresse(I, e), m = c.p, joueur = c === I;
  // coup de crosse, annoncé par le bras levé
  if (e.frappe > 0) { const a = e.frappe; e.frappe -= dt / .6; e.v = 0; if (a > .45 && e.frappe <= .45 && d < 2.2) { son.jouer('crosse', joueur ? 1 : .3); if (joueur) I.blesser(e.boss ? .2 : .14); else I.frapper(c, 26, false); } return 'bouge'; }
  if (d < 1.75 && e.crosseT <= 0) { e.frappe = 1; e.crosseT = 1.9 - A * .5; e.charge = 0; if (joueur && !I.lenteur) conseil('parade', () => { I.lenteur = [.22, 1.3]; I.titrer('Tire !', 'Il lève le bras : frappe avant lui.', 1.6); }); return 'bouge'; }
  // tir chargé : la lueur grossit au bout du canon, puis un gros trait
  if (e.charge > 0) { e.charge -= dt; const k = 1 - Math.max(0, e.charge) / .95, b = canon(e), g = .07 + .26 * k; if (I.vue.halo) I.vue.halo(b, new THREE.Quaternion(), g, g, g, new THREE.Color(e.camp === 0 ? 0x48b0ff : 0xff7a20), 1.4 + k); if (e.charge <= 0) { e.charge = 0; e.tir = Math.max(e.tir, 1.1); if (I.voit(b, m.clone().setY(joueur ? I.torse() : torse(c)))) I.tirLourd(e, c, b, d); } e.v = 0; return 'bouge'; }
  e.chT = (e.chT ?? al(3, 8)) - dt; if (e.chT <= 0 && !(e.bas > 0) && d > 5 && d < 26 && !(e.abri && e.abri.cache > 0)) { e.chT = al(6, 12) - A * 3; if (Math.random() < A) { e.charge = .95; if (joueur) son.jouer('cran', borne(1 - d / 30, .1, .7), e.p); return 'bouge'; } }
  // grenade : une seule à la fois en face, un cercle montre où elle va éclater
  if (I.lancer && e.camp && joueur) { e.grT = (e.grT ?? al(5, 14)) - dt; if (e.grT <= 0) { e.grT = al(9, 16) - A * 3; if ((e.boss || e.grade || A > .55) && d > 7 && d < 19 && Math.random() < A && !I.grenades.some(g => g.camp)) { I.lancer(e, m, d); return 'muet'; } } }
  if (e.boss) return ''; if (!(e.haute || e.g.userData.haute > 2.4) && !(e.abri && e.abri.cache > 0) && assaut(I, e, dt, m, d)) return 'bouge';
  const P = e.abri; e.abT = (e.abT ?? al(0, 1.5)) - dt;
  if (!P) { if (e.abT <= 0) { e.abT = al(1.5, 3.5); if (d > 6 && Math.random() < .35 + A * .6) e.abri = abri(I, e, m); } return ''; }
  const x = P.x - e.p.x, z = P.z - e.p.z, l = Math.hypot(x, z); P.t += dt; if (d < 4 || P.t > 14 || P.n > (P.nm ??= 1 + Math.floor(Math.random() * 3))) { const la = P.la; e.abri = null; e.abT = al(2.5, 5); if (la && d > 4 && tenter(I, e, m.x - e.p.x, m.z - e.p.z)) return 'bouge'; return ''; }
  if (l > .45 && !P.la) { if (P.t > 4) { e.abri = null; e.abT = 3; return ''; } const x0 = e.p.x, z0 = e.p.z; if (l > 1.7 && I.vers) I.vers(e, P.x, P.z, dt, 4.6); else { if (l < 1.7 && l > .9 && !P.gl && (e.v || 0) > 3) { P.gl = true; e.gliss = .55; } const g = (e.gliss > 0 ? 6 : 4.6) * dt; I.bouger(e.p, x / l * Math.min(l, g), z / l * Math.min(l, g), .34); } e.v = Math.hypot(e.p.x - x0, e.p.z - z0) / dt; P.bl = e.v < .6 ? (P.bl || 0) + dt : 0; if (P.bl > .5) { e.abri = null; e.abT = 3; } e.av = Math.cos(Math.atan2(-x, -z) - e.face); return 'bouge'; }
  if (!P.la) { P.la = true; P.cache = al(.5, 1); } e.v = 0;
  if (P.cache > 0) { P.cache -= dt; e.bas = .12; if (P.cache <= 0) { P.sort = al(1.5, 2.6); P.n++; e.tir = al(.3, .5); } return 'bouge'; }
  P.sort -= dt; if (!(e.bas > 0)) e.haut = 1.52; if (P.sort <= 0) P.cache = al(.9, 2) - A * .4; return 'fixe'; }
// ---- bouclier du chef : une fois, quand il faiblit
export function bouclierChef(I, e, dt) {
  if (!e.ecuFait && e.vie < e.max * .55) { e.ecuFait = true; e.ecu = 4.5; son.jouer('charge', .8); if (!I.domeChef) { I.domeChef = new THREE.Mesh(new THREE.SphereGeometry(1, 18, 12), new THREE.MeshBasicMaterial({ color: new THREE.Color(1.7, .5, .12), transparent: true, opacity: .2, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide })); I.scene.add(I.domeChef); } }
  if (!I.domeChef) return; e.ecu = Math.max(0, (e.ecu || 0) - dt); I.domeChef.visible = e.ecu > 0 && e.vie > 0; if (I.domeChef.visible) { I.domeChef.position.set(e.p.x, 1.1, e.p.z); I.domeChef.scale.setScalar(1.6); I.domeChef.material.opacity = e.touche > 0 ? .5 : e.ecu < 1 ? .1 + .1 * Math.sin(e.ecu * 30) : .2; } }
export const gestes = (e, dt) => { const x = e.p.x - (e.ox ?? e.p.x), z = e.p.z - (e.oz ?? e.p.z); e.ox = e.p.x; e.oz = e.p.z; e.lat = (e.lat || 0) + (borne((x * Math.cos(e.face) - z * Math.sin(e.face)) / Math.max(.001, dt) / 4, -1, 1) - (e.lat || 0)) * Math.min(1, dt * 8); return { roule: e.roul > 0 ? Math.max(.001, 1 - e.roul / ROULADE) : 0, esqX: e.esqX, touche: e.touche, bas: e.bas > 0, frappe: e.frappe > 0 ? e.frappe : 0, cote: e.lat }; };
