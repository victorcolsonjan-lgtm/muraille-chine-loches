// Personnages en combinaison blindée : squelette articulé, armure bâtie comme les vaisseaux, mouvements calculés.
import * as THREE from '../lib/three.module.min.js';
import { Coque, matieres, braise, semer, al } from './forge.js';
import { soldat, fusil } from './kit.js';
const TENUES = {
  heros: { mat: 'chasse', ton: 1.5, tissu: 0x1a1c22, lueur: 0xff2a18, visiere: 0xff5a2a, taille: 1.8, arme: true },
  garde: { mat: 'noir', ton: 1.0, tissu: 0x0e0d10, lueur: 0xff2010, visiere: 0xff2010, taille: 1.86, arme: true },
  chef: { mat: 'noir', ton: 1.25, tissu: 0x140c0c, lueur: 0xff7a10, visiere: 0xff7a10, taille: 2.35, arme: true, cape: 0x3a0d0d, large: 1.12 },
  vesk: { mat: 'noir', ton: 1.1, tissu: 0x0d0d12, lueur: 0xffc24a, visiere: 0xffd98a, taille: 2.15, arme: true, cape: 0x1b1b24, large: 1.06 },
  nour: { mat: 'clair', ton: 1.15, tissu: 0x24344c, lueur: 0x3fa8ff, visiere: 0x8fd0ff, taille: 1.76, cape: 0x24508a },
  marine: { kit: true, lueur: 0x29b6f6, visiere: 0x1b2631, taille: 1.88, arme: true },
  vipere: { mat: 'chasse', ton: .82, tissu: 0x18240e, lueur: 0x6dff2a, visiere: 0x8dff4a, taille: 1.86, arme: true, large: .94 },
  reine: { mat: 'chasse', ton: .95, tissu: 0x101a0c, lueur: 0x8dff3a, visiere: 0xb8ff6a, taille: 2.2, arme: true, cape: 0x1c3a14, large: 1 },
  regent: { mat: 'noir', ton: 1.35, tissu: 0x100a0a, lueur: 0xffa030, visiere: 0xffd070, taille: 2.5, arme: true, cape: 0x5a1408, large: 1.16 },
  sol: { mat: 'clair', ton: .92, tissu: 0x7a4312, lueur: 0xffd060, visiere: 0xffe2a0, taille: 1.7 },
};
// manchon : plaques en couronne autour d'un os. Couches : [y, demi-largeur, demi-profondeur, décalage z]
const couronne = ([y, a, b, z = 0], n) => Array.from({ length: n }, (_, i) => { const t = (i + .5) / n * Math.PI * 2, c = Math.cos(t), s = Math.sin(t), k = 1 / Math.pow(Math.pow(Math.abs(c), 2.7) + Math.pow(Math.abs(s), 2.7), 1 / 2.7); return [c * a * k, y, s * b * k + z]; });
const manchon = (co, C, t = 1, n = 14, x = 0) => { for (let i = 0; i < C.length - 1; i++) { const f = q => couronne(q, n).map(p => [p[0] + x, p[1], p[2]]); co.loft(f(C[i]), f(C[i + 1]), t * (i % 2 ? .93 : 1.05), i === 0 || i === C.length - 2); } };
const modeles = {};
function os(tenue) {
  const T = TENUES[tenue]; if (T.kit) return { pieces: soldat(manchon), T }; const M = matieres(), t = T.ton; semer(tenue.length * 97 + 11); const pieces = {}, tissu = new THREE.MeshStandardMaterial({ color: T.tissu, roughness: .85, metalness: .1, vertexColors: true });
  const faire = (nom, armure, dessous, lum) => { const g = []; if (armure) { const c = new Coque(.9); armure(c); g.push(c.finir(M[T.mat])); } if (dessous) { const c = new Coque(.5); dessous(c); g.push(c.finir(tissu)); } if (lum) { const c = new Coque(1); lum(c); g.push(c.finir(M['lum' + T.lueur] ??= braise(T.lueur, 1.8))); } g.forEach(m => { m.castShadow = !m.material.isMeshBasicMaterial; m.receiveShadow = m.castShadow; m.userData.garde = true; }); pieces[nom] = g; };
  faire('bassin', c => { manchon(c, [[-.07, .15, .11], [.06, .17, .125], [.12, .165, .12]], t * .8); for (const s of [-1, 1]) { c.boite(s * .19, -.04, .0, .06, .17, .16, t * 1.2, { fin: .8 }); c.boite(s * .08, -.09, -.125, .1, .16, .03, t); } c.boite(0, .03, -.135, .1, .07, .04, t * 1.5); c.boite(0, .0, .14, .16, .1, .06, t * .8); }, c => manchon(c, [[-.12, .12, .1], [.14, .14, .11]]));
  faire('torse', c => { // plastron, dos, col, sac de survie
    manchon(c, [[.02, .145, .11], [.12, .155, .115]], t * .6); manchon(c, [[.13, .165, .12], [.28, .215, .15, -.01], [.4, .225, .15], [.48, .15, .11]], t * 1.05, 16); c.boite(-.09, .33, -.165, .15, .15, .05, t * 1.35, { fin: .75 }); c.boite(.09, .33, -.165, .15, .15, .05, t * 1.35, { fin: .75 }); c.boite(0, .2, -.15, .15, .1, .04, t * .9, { fin: .8 }); c.boite(0, .32, .2, .27, .34, .13, t * .85); c.tube(-.09, .32, .27, .05, .05, .32, 10, t * 1.25, 'y'); c.tube(.09, .32, .27, .05, .05, .32, 10, t * 1.25, 'y'); manchon(c, [[.47, .11, .1], [.53, .095, .09]], t * 1.3); for (const s of [-1, 1]) c.boite(s * .13, .12, .02, .03, .2, .2, t * 1.3); },
    c => manchon(c, [[-.02, .13, .1], [.5, .16, .11], [.58, .07, .07]]), c => { c.boite(0, .325, -.195, .035, .1, .015); for (const s of [-1, 1]) { c.boite(s * .175, .4, -.115, .05, .018, .05); c.boite(s * .05, .47, .275, .03, .02, .06); } });
  faire('tete', c => { manchon(c, [[.0, .08, .09], [.05, .105, .125], [.15, .12, .14, .005], [.23, .105, .12, .01], [.28, .06, .07, .015]], t * 1.1, 18); c.boite(0, .045, -.125, .11, .075, .05, t * .8, { fin: .7 }); c.boite(0, .245, -.03, .035, .05, .24, t * 1.4, { fin: .6 }); for (const s of [-1, 1]) { c.tube(s * .122, .13, .01, .042, .042, .03, 12, t * 1.4, 'x'); c.boite(s * .055, .03, -.13, .03, .035, .05, t * 1.3); } }, null, null);
  const vis = new THREE.Mesh(new THREE.SphereGeometry(1, 26, 14, Math.PI * 1.12, Math.PI * .76, Math.PI * .34, Math.PI * .26), new THREE.MeshStandardMaterial({ color: 0x0a0a10, metalness: .9, roughness: .12, emissive: T.visiere, emissiveIntensity: .55, envMapIntensity: 2 })); vis.scale.set(.124, .15, .147); vis.position.set(0, .15, .004); vis.userData.garde = true; pieces.tete.push(vis);
  faire('bras', c => { manchon(c, [[.075, .055, .07], [.05, .095, .1], [-.04, .1, .105], [-.09, .075, .085]], t * 1.25, 12); manchon(c, [[-.12, .06, .062], [-.25, .054, .058]], t * .8, 10); }, c => manchon(c, [[.03, .05, .05], [-.29, .045, .046]]), c => c.boite(0, -.015, -.106, .06, .014, .014));
  faire('avant', c => { manchon(c, [[-.01, .05, .055], [-.03, .062, .066], [-.2, .05, .053], [-.22, .056, .06]], t * 1.1, 12); c.boite(0, -.29, -.005, .075, .1, .085, t * .65); c.boite(0, -.345, -.02, .07, .05, .07, t * .55); c.boite(0, -.11, .055, .06, .16, .04, t * 1.4); }, c => manchon(c, [[.04, .046, .046], [-.26, .038, .038]]));
  faire('cuisse', c => { manchon(c, [[-.03, .085, .095], [-.08, .098, .108], [-.3, .078, .086], [-.33, .083, .09]], t, 12); c.boite(0, -.2, -.1, .09, .2, .03, t * 1.35, { fin: .8 }); }, c => manchon(c, [[.05, .085, .09], [-.42, .058, .062]]));
  faire('tibia', c => { c.boite(0, .0, -.075, .1, .12, .06, t * 1.4, { fin: .7 }); manchon(c, [[-.05, .066, .072], [-.12, .078, .088, .01], [-.32, .058, .064], [-.35, .066, .074]], t * 1.05, 12); c.boite(0, -.2, -.075, .06, .22, .03, t * 1.3); }, c => manchon(c, [[.04, .058, .06], [-.4, .045, .05]]), c => c.boite(0, .0, -.107, .04, .02, .008));
  faire('pied', c => { c.boite(0, .02, -.05, .105, .1, .27, t * .85, { fin: .8, finh: .6, biais: -.018 }); c.boite(0, -.035, -.05, .115, .035, .29, t * .45, { fin: .85 }); c.boite(0, .06, .02, .11, .07, .13, t * 1.2); });
  if (tenue === 'heros') pieces.arme = fusil().map(m => { m.geometry.scale(1.05, 1.05, 1.05); return m; }); else if (T.arme) faire('arme', c => { c.boite(0, 0, 0, .055, .1, .42, .75); c.boite(0, .02, -.36, .045, .06, .34, 1.1); c.tube(0, .02, -.58, .02, .024, .14, 10, .5); c.boite(0, .075, -.04, .03, .035, .22, 1.3); c.boite(0, -.1, .06, .035, .14, .06, .6); c.boite(0, -.1, -.12, .035, .13, .07, .9); c.boite(0, -.01, .28, .045, .1, .16, .7); }, null, c => { c.boite(0, .02, -.3, .05, .012, .22); });
  return { pieces, T };
}
const pose = (nom, o, m) => { for (const p of m.pieces[nom]) o.add(p.clone()); return o; };
export function personnage(tenue) {
  const m = modeles[tenue] ??= os(tenue), T = m.T, g = new THREE.Group(), n = (nom, parent, x, y, z = 0) => { const o = new THREE.Group(); o.position.set(x, y, z); parent.add(o); return nom ? pose(nom, o, m) : o; }, l = T.large || 1;
  const corps = n(null, g, 0, 0), bassin = n('bassin', corps, 0, .93), torse = n('torse', bassin, 0, .1), tete = n('tete', torse, 0, .55); torse.scale.set(l, 1, l);
  const bras = [-1, 1].map(s => { const b = n('bras', torse, s * .265, .41), a = n('avant', b, 0, -.29); return [b, a]; }), jambes = [-1, 1].map(s => { const c = n('cuisse', bassin, s * .1, -.05), t = n('tibia', c, 0, -.42), p = n('pied', t, 0, -.41); return [c, t, p]; });
  let arme = null; if (T.arme) arme = n('arme', torse, .12, .22, -.3);
  let cape = null; if (T.cape) { const G = new THREE.PlaneGeometry(.52 * l, 1.12, 8, 12); G.translate(0, -.56, 0); cape = new THREE.Mesh(G, new THREE.MeshStandardMaterial({ color: T.cape, roughness: .9, side: THREE.DoubleSide })); cape.position.set(0, .48, tenue === 'nour' ? .16 : .34); cape.castShadow = true; cape.userData.base = G.attributes.position.array.slice(); torse.add(cape); }
  g.scale.setScalar(T.taille / 1.82); g.userData = { tenue, corps, bassin, torse, tete, bras, jambes, arme, cape, ph: Math.random() * 6, vise: 0, chute: 0, marche: 0, t: Math.random() * 9 }; return g;
}
const va = (a, b, k) => a + (b - a) * k;
// e : { vit, avant (vers où il marche par rapport au regard, -1 à 1), cote, vise, parle, roule (0 à 1), mort, genou, touche }
export function animer(g, dt, e) {
  const u = g.userData, k = Math.min(1, dt * 10); u.t += dt; u.marche = va(u.marche, Math.min(1, (e.vit || 0) / 4.6), k); u.vise = va(u.vise, e.vise ? 1 : 0, Math.min(1, dt * 14)); const m = u.marche, sens = (e.avant ?? 1) < -.2 ? -1 : 1; u.ph += dt * sens * (e.vit || 0) * 1.9; const s = Math.sin(u.ph), c = Math.cos(u.ph), souffle = Math.sin(u.t * 1.7);
  u.chute = va(u.chute, e.mort ? 1 : 0, Math.min(1, dt * 5)); const G = u.genou = va(u.genou || 0, e.genou ? 1 : 0, Math.min(1, dt * 5));
  u.bassin.position.y = .93 - Math.abs(c) * .045 * m - G * .42 - .02 * u.vise; u.bassin.rotation.set(-.16 * m * sens, s * .13 * m, 0); u.torse.rotation.set(-.07 * m * sens + souffle * .012 - G * .4, -s * .2 * m * (1 - u.vise) + (u.vise * -.12), 0); u.tete.rotation.set(.12 * m * sens - G * .25 + (e.parle ? Math.sin(u.t * 5.1) * .05 : 0), (e.parle ? Math.sin(u.t * 1.3) * .14 : 0) + u.vise * .1, 0);
  u.jambes.forEach(([a, b, p], i) => { const q = i ? -s : s, r = i ? -c : c; a.rotation.set(va(q * .82 * m + .06, i ? 1.5 : .1, G), 0, (i ? 1 : -1) * .03); b.rotation.x = va(-(.12 + Math.max(0, r) * 1.25) * m - .1, i ? -1.5 : -1.75, G); p.rotation.x = va(Math.max(-.4, -a.rotation.x - b.rotation.x) * .6, i ? 0 : -.8, G); });
  const geste = e.parle ? 1 : 0; u.bras.forEach(([a, b], i) => { const q = i ? s : -s; let ax = q * .75 * m + souffle * .02, az = (i ? 1 : -1) * (.12 + .05 * m), bx = .25 + .75 * m, bz = 0; if (geste) { ax = va(ax, .55 + Math.sin(u.t * 2.1 + i * 2) * .3, .8); bx = va(bx, 1.15 + Math.sin(u.t * 2.7 + i) * .3, .8); } if (u.arme) { const V = u.vise, R = i ? [1.0, .1, 1.25, -.2] : [1.18, .38, .75, .45], P = i ? [.35, .14, 1.35, -.45] : [.75, .3, 1.1, .75]; ax = va(P[0] + ax * .15, R[0], V); az = va(P[1] * (i ? 1 : 1), R[1], V); bx = va(P[2], R[2], V); bz = va(P[3], R[3], V); } a.rotation.set(ax, 0, az); b.rotation.set(bx, 0, bz); });
  if (u.arme) { const V = u.vise; u.arme.position.set(va(.02, .13, V), va(.12, .3, V), va(-.25, -.34, V)); u.arme.rotation.set(va(-.45, (e.haut || 0), V), va(.75, .06, V), va(.3, 0, V)); }
  const R = e.roule || 0; u.corps.rotation.x = R ? -R * Math.PI * 2 : 0; u.corps.position.set(0, R ? Math.sin(R * Math.PI) * -.28 : 0, 0); if (R) { u.corps.position.y += (1 - Math.cos(R * 6.283)) * .42; u.corps.position.z = -Math.sin(R * 6.283) * .55; u.jambes.forEach(([a, b]) => { a.rotation.x = 1.7; b.rotation.x = -2.0; }); u.torse.rotation.x = -.7; }
  if (u.chute > .01) { u.corps.rotation.x = u.chute * 1.5; u.corps.position.y = -u.chute * .0 + .1 * u.chute; u.bras.forEach(([a]) => { a.rotation.z *= 1 + 4 * u.chute; }); }
  if (u.cape) { const P = u.cape.geometry.attributes.position, B = u.cape.userData.base; for (let i = 0; i < P.count; i++) { const h = -B[i * 3 + 1] / 1.12, x = B[i * 3]; P.setXYZ(i, x * (1 + h * .35), B[i * 3 + 1] * (1 - .12 * m), h * h * (.12 + .55 * m) + Math.sin(u.t * 3 + x * 9 + h * 5) * .035 * h * (1 + m)); } P.needsUpdate = true; u.cape.geometry.computeVertexNormals(); }
}
