// L'Allumeur : la partie. Chaque système : trois planètes tenues par la Flotte Noire, trois étincelles, un soleil à rallumer, un passage.
import * as THREE from '../lib/three.module.min.js';
import { EffectComposer } from '../lib/EffectComposer.js';
import { RenderPass } from '../lib/RenderPass.js';
import { UnrealBloomPass } from '../lib/UnrealBloomPass.js';
import { OutputPass } from '../lib/OutputPass.js';
import { SYSTEMES, VAISSEAUX } from './univers.js';
import { faireCiel, faireSoleil, faireTrou, fairePlanete, grain, ECART, ECHELLE } from './astres.js';
import { matieres, vaisseau, chasseur, croiseur, station, rocher } from './forge.js';
import { Lasers, Feux, poussiere, portail } from './feu.js';
import { cmd, options, brancher, lire, placer, taille, viseur, debout } from './commandes.js';
import { Tunnel } from './tunnel.js';
import * as son from './son.js';
import * as bord from './bord.js';

const $ = i => document.getElementById(i), V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z), C = h => new THREE.Color(h);
const q = new URLSearchParams(location.search), petit = cmd.tactile || q.has('petit'), borne = (v, a, b) => Math.max(a, Math.min(b, v)), doux = t => t * t * t * (t * (t * 6 - 15) + 10);
const NTEX = +q.get('tex') || (petit ? 640 : 1024), NCIEL = +q.get('tex') || (petit ? 1024 : 1536);

// ---- rendu
const rendu = new THREE.WebGLRenderer({ canvas: $('toile'), powerPreference: 'high-performance', antialias: false });
rendu.toneMapping = THREE.ACESFilmicToneMapping; rendu.toneMappingExposure = 1.05; rendu.shadowMap.enabled = true; rendu.shadowMap.type = THREE.PCFSoftShadowMap;
const scene = new THREE.Scene(), cam = new THREE.PerspectiveCamera(62, 2, .8, 90000);
const jour = new THREE.DirectionalLight(0xffffff, 3), contre = new THREE.HemisphereLight(0x9fc4ff, 0x20242c, .55); const appoint = new THREE.DirectionalLight(0xbcd4ff, .9); scene.add(jour, jour.target, contre, appoint, appoint.target);
jour.castShadow = true; jour.shadow.mapSize.set(1024, 1024); Object.assign(jour.shadow.camera, { left: -26, right: 26, top: 26, bottom: -26, near: 1, far: 160 }); jour.shadow.bias = -.0012; jour.shadow.normalBias = .06;
const comp = new EffectComposer(rendu, new THREE.WebGLRenderTarget(4, 4, { type: THREE.HalfFloatType, samples: petit ? 2 : 4 }));
const passe = new RenderPass(scene, cam), eclat = new UnrealBloomPass(new THREE.Vector2(4, 4), .62, .55, 1.0); comp.addPass(passe); comp.addPass(eclat); comp.addPass(new OutputPass());
let nettete = +q.get('net') || Math.min(devicePixelRatio || 1, petit ? 1.5 : 1.75), plafond = nettete, LX = 1, LY = 1;
function retailler() { placer(); [LX, LY] = taille(); cam.aspect = LX / LY; cam.updateProjectionMatrix(); rendu.setPixelRatio(nettete); rendu.setSize(LX, LY, false); comp.setPixelRatio(nettete); comp.setSize(LX, LY); eclat.setSize(LX * nettete * .5, LY * nettete * .5); bord.tailler(LX, LY, Math.min(2, devicePixelRatio || 1)); }
addEventListener('resize', retailler); addEventListener('orientationchange', () => setTimeout(retailler, 250));

// ---- monde
matieres(petit); const bruit = grain(), lasers = new Lasers(scene), feux = new Feux(scene, petit ? 800 : 1300), poudre = poussiere(scene, petit ? 260 : 460), pmrem = new THREE.PMREMGenerator(rendu), tunnel = new Tunnel();
const eblouir = (() => { const c = document.createElement('canvas'); c.width = c.height = 256; const g = c.getContext('2d'), d = g.createRadialGradient(128, 128, 0, 128, 128, 128); d.addColorStop(0, 'rgba(255,255,255,1)'); d.addColorStop(.08, 'rgba(255,255,255,.55)'); d.addColorStop(.3, 'rgba(255,255,255,.13)'); d.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = d; g.fillRect(0, 0, 256, 256); const t = new THREE.CanvasTexture(c); const s = () => { const m = new THREE.Sprite(new THREE.SpriteMaterial({ map: t, blending: THREE.AdditiveBlending, depthTest: false, depthWrite: false, transparent: true })); m.renderOrder = 20; scene.add(m); return m; }; return [s(), s()]; })();
let S = null, etape = 'charge', phase = 0, temps = 0, lent = 1, lentFin = 0, secousse = 0, touche = 0, mal = 0, fondu = 1;
const partie = { sys: 0, faits: [], v: 0, fini: false };
try { Object.assign(partie, JSON.parse(localStorage.getItem('allumeur') || '{}')); Object.assign(options, JSON.parse(localStorage.getItem('allumeur-o') || '{}').o || {}); Object.assign(son.reglage, JSON.parse(localStorage.getItem('allumeur-o') || '{}').s || {}); } catch (e) { /* stockage fermé */ }
const garder = () => { try { localStorage.setItem('allumeur', JSON.stringify(partie)); localStorage.setItem('allumeur-o', JSON.stringify({ o: options, s: son.reglage })); } catch (e) { /* stockage fermé */ } };
if (q.has('sys')) { partie.sys = +q.get('sys'); partie.faits = []; partie.fini = false; }
const attendre = () => new Promise(r => { let ok = false; const f = () => { if (!ok) { ok = true; r(); } }; requestAnimationFrame(f); setTimeout(f, 60); });
function jeter(o) { o.traverse(m => { if (m.geometry) m.geometry.dispose(); if (m.material && !Object.values(matieres()).includes(m.material)) m.material.dispose(); }); o.removeFromParent(); }

async function batir(n, avance = () => {}) {
  const d = SYSTEMES[n], g = new THREE.Group(); let k = 0; const total = 6 + d.planetes.length * 16, souffle = async () => { avance(Math.min(1, ++k / total)); await attendre(); };
  const ciel = await faireCiel(rendu, d, NCIEL, souffle), env = pmrem.fromCubemap(ciel.userData.rt.texture); g.add(ciel);
  const soleil = faireSoleil(d.soleil.trou ? { ...d.soleil, mort: 0x401008, vif: 0xffd9a0, r: 700 } : d.soleil); let trou = null;
  if (d.soleil.trou) { trou = faireTrou(d.soleil, ciel.userData.rt.texture); soleil.scale.setScalar(.001); soleil.visible = false; g.add(trou); } g.add(soleil);
  const planetes = []; for (const p of d.planetes) { const m = await fairePlanete(rendu, p, NTEX, bruit, souffle); g.add(m); planetes.push(m); }
  return { n, d, g, ciel, env, soleil, trou, planetes, vie: 0, portail: null };
}
function installer(s) { S = s; scene.add(s.g); scene.environment = s.env.texture; scene.environmentIntensity = 1.5; son.ambiance(s.d.accord); allumer(partie.fini ? 1 : 0); }
function demonter(s) { s.planetes.forEach(p => p.userData.rts.forEach(r => r.dispose())); s.ciel.userData.rt.dispose(); s.env.dispose(); jeter(s.g); if (s === S) S = null; }
function allumer(v) { S.vie = v; const c = C(S.d.soleil.mort).lerp(C(0xffd2a8), .72).lerp(C(S.d.soleil.vif).lerp(C(0xffffff), .35), v); S.ciel.material.uniforms.vie.value = v; S.soleil.userData.un.vie.value = v; if (S.trou) { const k = borne(v * 2.2, 0, 1); S.trou.userData.un.rs.value = S.d.soleil.r * .5 * (1 - k) + .01; S.trou.visible = k < 1; S.soleil.visible = v > .35; S.soleil.scale.setScalar(Math.max(.001, doux(borne((v - .35) / .65, 0, 1)))); } for (const p of S.planetes) { p.userData.com.lum.value.copy(c); p.userData.com.force.value = .85 + .5 * v; } jour.color.copy(c); jour.intensity = 3.1 + 1.6 * v; }

// ---- vaisseau du joueur
const J = { p: V(), v: V(), cap: 0, pente: 0, rCap: 0, rPente: 0, roule: 0, vit: 60, coque: 1, bouclier: 1, missiles: 8, tir: 0, repos: 0, g: null, d: null, mort: 0, turbo: 0, cote: 0, avant: V(0, 0, -1) }, camP = V(), camQ = new THREE.Quaternion(), camV = V();
function choisir(i) { partie.v = (i + VAISSEAUX.length) % VAISSEAUX.length; if (J.g) jeter(J.g); J.d = VAISSEAUX[partie.v]; J.g = vaisseau(J.d.id, J.d.teinte); J.g.traverse(m => { if (m.material && m.material.isMeshStandardMaterial) m.castShadow = m.receiveShadow = true; }); scene.add(J.g); J.missiles = J.d.missiles; $('vNom').textContent = J.d.nom; $('vDit').textContent = J.d.dit; }
const eul = new THREE.Euler(0, 0, 0, 'YXZ'); const orient = (c, p, r = 0) => new THREE.Quaternion().setFromEuler(eul.set(p, c, r, 'YXZ')), vers = d => [Math.atan2(-d.x, -d.z), Math.asin(borne(d.y, -1, 1))];
function poserCam() { const o = orient(J.cap, J.pente); camQ.copy(o); camP.copy(J.p).add(V(0, 5.2, 23).applyQuaternion(o)); }

// point d'arrivée devant une planète : elle remplit le bas à gauche, le soleil se lève sur son bord
function arrivee(pl) { const { r, soleil: s, p } = pl.userData, haut = V(0, 1, 0), dr = V().crossVectors(s, haut).normalize(), t = haut.clone().multiplyScalar(.62).addScaledVector(dr, .78).normalize(), k = p.anneaux ? 2.6 : 1.2; const pos = pl.position.clone().addScaledVector(t, r * k).addScaledVector(s, -r * (p.anneaux ? .9 : .42)); const av = s.clone().addScaledVector(dr, p.anneaux ? -.12 : .12).normalize(); return { pos, av, droite: V().crossVectors(av, haut).normalize() }; }

// ---- flotte
let F = null;
const rochers = (() => { const a = [], mat = new THREE.MeshStandardMaterial({ vertexColors: true, color: 0x6e6862, roughness: .96, metalness: .05 }); for (let k = 0; k < 4; k++) { const m = new THREE.InstancedMesh(rocher(k), mat, petit ? 34 : 60); m.frustumCulled = false; m.count = 0; scene.add(m); a.push(m); } return a; })(); let cailloux = [];
function lacherFlotte() { if (!F) return; F.ch.forEach(c => c.g && c.g.removeFromParent()); F.gros.forEach(c => jeter(c.g)); if (F.st) jeter(F.st); F = null; cailloux = []; rochers.forEach(r => r.count = 0); }
function lancerFlotte(i) {
  if (F && F.i === i) return; lacherFlotte(); const pl = S.planetes[i]; if (pl.userData.p.lune) return; const A = arrivee(pl), rang = S.n * 3 + (S.d.planetes.filter(p => !p.lune).indexOf(pl.userData.p)), fait = partie.faits.includes(i), haut = V(0, 1, 0);
  const lieu = (av, dr, h) => A.pos.clone().addScaledVector(A.av, av).addScaledVector(A.droite, dr).addScaledVector(haut, h); F = { i, A, rang, centre: lieu(900, 60, 0), ch: [], gros: [], st: null, fait, etincelle: null, vu: false };
  if (rang % 3 !== 1) { F.st = station(); F.st.position.copy(lieu(1050, 560, 70)); F.st.rotation.y = 1; scene.add(F.st); }
  if (!fait) {
    const nb = 1 + (rang >= 4 ? 1 : 0) + (rang >= 8 ? 1 : 0); for (let k = 0; k < nb; k++) { const c = croiseur(1 + (rang % 4) * .1, rang < 2 ? 3 : 4, rang * 3 + k); c.position.copy(lieu([680, 1250, 1500][k], [190, -330, 260][k], [-80, 90, 210][k])); c.rotation.y = Math.atan2(-A.av.x, -A.av.z) + [2.05, 1.3, -1.9][k]; scene.add(c); F.gros.push({ g: c, vie: true, t: 0, tir: 2 + k * 2 }); }
    for (let k = 0; k < pl.userData.p.gardes; k++) { const g = chasseur(), a = k * 2.4; g.position.copy(lieu(560 + (k % 4) * 120, Math.cos(a) * 190, Math.sin(a) * 110 + 20)); scene.add(g); const vv = 34 + rang * 2; F.ch.push({ g, p: g.position, v: A.av.clone().multiplyScalar(-60), vie: vv, max: vv, r: 9, mode: 'rode', t: Math.random() * 3, tir: 1 + Math.random() * 2, but: V(), a, flammes: g.children.filter(m => m.material.uniforms) }); }
  }
  let h = 17 + rang * 7; const al = () => { h = h * 16807 % 2147483647; return h / 2147483647; }; h = h * 7919; cailloux = []; const n = petit ? 116 : 200;
  for (let k = 0; k < n; k++) { const s = k % 9 === 0 ? 16 + al() * 26 : 3 + al() * al() * 15, p = lieu(60 + al() * 1500, (al() - .56) * 1000, (al() - .55) * 480); if (p.distanceTo(A.pos) < 70 + s) p.addScaledVector(A.droite, -140); if (F.st && p.distanceTo(F.st.position) < 330 || F.gros.some(c => p.distanceTo(c.g.position) < 150)) continue; cailloux.push({ p, s, r: s * 1.02, m: k % 4, vie: s * 5, axe: V(al() - .5, al() - .5, al() - .5).normalize(), w: (al() - .5) * .5, a: al() * 6, q: new THREE.Quaternion() }); }
}
const vivants = () => F ? F.ch.filter(c => c.vie > 0).length + F.gros.reduce((s, c) => s + c.g.userData.noyaux.filter(n => n.userData.vie > 0).length, 0) : 0;
const enCombat = () => F && !F.fait && vivants() > 0 && J.p.distanceTo(F.centre) < 3200;

// ---- objectifs
const principales = () => S.d.planetes.map((p, i) => i).filter(i => !S.d.planetes[i].lune), reste = () => principales().filter(i => !partie.faits.includes(i));
function but() { if (S.portail) return { nom: 'Passage', pos: S.portail.position, portail: true }; const r = reste(); if (!r.length) return null; const i = F && r.includes(F.i) ? F.i : r[0]; return { i, nom: S.d.planetes[i].nom, pos: S.planetes[i].position }; }
function destination() { let m = null, a = .3; S.planetes.forEach((p, i) => { const d = p.position.clone().sub(J.p), g = d.length(); if (g < p.userData.r * 3.4) return; const k = d.normalize().angleTo(J.avant); if (k < ((S.d.planetes[i].lune || partie.faits.includes(i)) ? Math.min(a, .11) : a)) { a = k; m = { i, nom: S.d.planetes[i].nom }; } }); if (m) return m; const b = but(); if (!b) return null; if (!b.portail && J.p.distanceTo(arrivee(S.planetes[b.i]).pos) < 2600) return null; return b; }
let motFin = 0; function dire(t, s = 4.5) { $('mot').textContent = t; $('mot').classList.add('vif'); motFin = temps + s; }
let titreFin = 0; function titrer(t, st = '', s = 4) { $('titre').firstChild.textContent = t; $('titre').lastChild.textContent = st; $('titre').classList.add('vif'); titreFin = temps + s; }
const aller = e => { etape = e; phase = 0; $('bandes').classList.toggle('vif', e === 'eveil'); $('titre').classList.toggle('bas', e === 'eveil'); };

// ---- voyage entre planètes
const W = {};
function voyager(d) { let A; if (d.portail) { const dir = S.portail.position.clone().sub(J.p).normalize(); A = { pos: S.portail.position.clone().addScaledVector(dir, -420), av: dir }; } else { A = arrivee(S.planetes[d.i]); lancerFlotte(d.i); } W.d = d; W.A = A; W.a = J.p.clone(); W.b = A.pos.clone().addScaledVector(A.av, -160); W.c0 = J.cap; W.p0 = J.pente;
  const L = W.a.distanceTo(W.b); W.k1 = W.a.clone().addScaledVector(J.avant, L * .22); W.k2 = W.b.clone().addScaledVector(A.av, -L * .3); const pt = t => new THREE.CubicBezierCurve3(W.a, W.k1, W.k2, W.b).getPoint(t);
  for (let e = 0; e < 10; e++) { let ok = true; for (let i = 1; i < 40; i++) { const p = pt(i / 40); for (const [c, r] of [[V(), S.d.soleil.r * (S.trou ? 5 : 2)], ...S.planetes.map(m => [m.position, m.userData.r * 1.15])]) { const o = p.clone().sub(c), l = o.length(); if (l < r) { ok = false; o.y += .2 * l; o.normalize().multiplyScalar((r - l) * 1.2 + r * .15); (i < 20 ? W.k1 : W.k2).add(o); } } } if (ok) break; }
  W.f = new THREE.CubicBezierCurve3(W.a, W.k1, W.k2, W.b); W.duree = borne(3.6 + L / 9000, 4, 6); lasers.vider(); son.jouer('charge'); aller('voyage'); }

// ---- coups
function bloquer(p, r, frapper) { // coques, anneaux, rochers, astres ; renvoie la force du choc
  let choc = 0; const l = V(), pousse = (n, k) => { p.addScaledVector(n, k); choc = Math.max(choc, k); if (frapper) { const v = frapper.dot(n); if (v < 0) frapper.addScaledVector(n, -1.3 * v); } };
  const boites = (o, b) => { o.updateMatrixWorld(); l.copy(p); o.worldToLocal(l); for (const [x, y, z, a, h, c] of b) { const dx = a + r - Math.abs(l.x - x), dy = h + r - Math.abs(l.y - y), dz = c + r - Math.abs(l.z - z); if (dx > 0 && dy > 0 && dz > 0) { const n = dx < dy && dx < dz ? V(Math.sign(l.x - x), 0, 0) : dy < dz ? V(0, Math.sign(l.y - y), 0) : V(0, 0, Math.sign(l.z - z)); pousse(n.transformDirection(o.matrixWorld), Math.min(dx, dy, dz)); return true; } } return false; };
  if (F) { for (const c of F.gros) if (c.vie && c.g.position.distanceTo(p) < c.g.userData.rayon * 1.2) boites(c.g, c.g.userData.boites); if (F.st && F.st.position.distanceTo(p) < 420) { boites(F.st, F.st.userData.boites); l.copy(p); F.st.worldToLocal(l); const h = Math.hypot(l.x, l.z), dx = h - 230, k = 24 + r - Math.abs(dx), y = 13 + r - Math.abs(l.y); if (k > 0 && y > 0) pousse((y < k ? V(0, Math.sign(l.y), 0) : V(l.x / h, 0, l.z / h).multiplyScalar(Math.sign(dx))).transformDirection(F.st.matrixWorld), Math.min(k, y)); } }
  for (const c of cailloux) { const d = p.distanceTo(c.p); if (d < c.r + r) pousse(p.clone().sub(c.p).normalize(), c.r + r - d); }
  if (S) for (const m of S.planetes) { const d = p.distanceTo(m.position), R = m.userData.r + 22 + r; if (d < R) pousse(p.clone().sub(m.position).normalize(), R - d); } return choc;
}
function blesser(k) { if (etape !== 'libre' || J.mort) return; J.repos = 2.6; mal = Math.min(1, mal + .35 + k); secousse = Math.max(secousse, .35 + k * 2); son.jouer('degat', .8); k *= 100 / J.d.coque; if (J.bouclier > 0) { const b = Math.min(J.bouclier, k); J.bouclier -= b; k -= b; } J.coque -= k; if (J.coque < .3 && J.coque > 0) son.jouer('alarme'); if (J.coque <= 0) { J.coque = 0; J.mort = 2.6; J.g.visible = false; feux.boum(J.p, 1.6); son.jouer('explosion', 1.1); } }
const ralentir = (k, s) => { lent = k; lentFin = s; };
function abattre(c) { c.vie = 0; feux.boum(c.p, 1.25, c.v.clone().multiplyScalar(.4)); son.jouer('explosion', borne(1.15 - J.p.distanceTo(c.p) / 1500, .2, 1)); secousse = Math.max(secousse, borne(.7 - J.p.distanceTo(c.p) / 500, 0, .7)); ralentir(.25, .07); c.g.removeFromParent(); }
function frapperNoyau(gr, n, k) { n.userData.vie -= k; if (n.userData.vie > 0) return; n.userData.vie = 0; const p = n.getWorldPosition(V()); feux.boum(p, 2.6); son.jouer('explosion', 1); secousse = Math.max(secousse, .6); n.visible = false; if (gr.g.userData.noyaux.every(m => m.userData.vie <= 0)) { gr.vie = false; gr.t = 0; ralentir(.35, 1.3); son.jouer('geant'); } }
function toucherLaser(l) {
  const D = l.p.clone().sub(l.o), L2 = D.lengthSq(), T = V(), pres = (c, r) => { const t = borne(T.copy(c).sub(l.o).dot(D) / L2, 0, 1); T.copy(l.o).addScaledVector(D, t); return T.distanceToSquared(c) < r * r; };
  if (l.ami && F) { for (const c of F.ch) if (c.vie > 0 && pres(c.p, c.r)) { c.vie -= l.degats; feux.impact(T, 0xffa060); touche = .12; son.jouer('touche', .7); if (c.vie <= 0) abattre(c); return true; }
    for (const c of F.gros) if (c.vie) for (const n of c.g.userData.noyaux) if (n.userData.vie > 0 && pres(n.getWorldPosition(V()), 13)) { frapperNoyau(c, n, l.degats); feux.impact(T, 0xff6040, 10, 1.4); touche = .12; son.jouer('touche', .7); return true; } }
  if (!l.ami && !J.mort && pres(J.p, 6)) { feux.impact(T, J.bouclier > 0 ? 0x60b0ff : 0xff8040, 10); blesser(l.degats); return true; }
  if (J.p.distanceToSquared(l.p) < 4e6) { for (const c of cailloux) if (pres(c.p, c.r * .9)) { feux.impact(T, 0xffb27a, 5); if (l.ami && c.s < 17 && (c.vie -= l.degats) <= 0) { feux.boum(c.p, c.s / 12); son.jouer('explosion', .35); c.mort = true; cailloux = cailloux.filter(x => !x.mort); } return true; }
    if (l.ami && F) for (const c of F.gros) if (c.vie && c.g.position.distanceTo(l.p) < c.g.userData.rayon) { const k = c.g.worldToLocal(l.p.clone()); for (const [x, y, z, a, h, b] of c.g.userData.boites) if (Math.abs(k.x - x) < a * .85 && Math.abs(k.y - y) < h && Math.abs(k.z - z) < b) { feux.impact(l.p, 0xffc080, 4); return true; } } } return false;
}
let fusees = []; const corpsFusee = new THREE.CylinderGeometry(.12, .3, 2.6, 6).rotateX(-Math.PI / 2);
function lancerFusee(c) { if (!c) { dire('Aucune cible.', 1.5); return; } if (J.missiles < 1) { dire('Plus de missiles.', 1.5); return; } J.missiles--; son.jouer('missile'); const m = new THREE.Mesh(corpsFusee, new THREE.MeshBasicMaterial({ color: 0xffffff })); m.position.copy(J.p).add(V(J.cote ? 2 : -2, -1.6, 0).applyQuaternion(J.g.quaternion)); scene.add(m); fusees.push({ m, v: J.avant.clone().multiplyScalar(160).add(V(0, -14, 0)), c, t: 0 }); }

// ---- cible
let cible = null;
const lieuDe = c => c.n ? c.n.getWorldPosition(V()) : c.c.p.clone(), enVie = c => c && (c.n ? c.n.userData.vie > 0 : c.c.vie > 0);
function viser() { if (!F || F.fait) { cible = null; return; } let m = null, best = 1e9; const juge = c => { const p = lieuDe(c), d = p.distanceTo(J.p); if (d > 2400) return; const a = p.sub(J.p).normalize().angleTo(J.avant); let s = a * 900 + d * .32; if (cible && (c.n ? c.n === cible.n : c.c === cible.c)) s -= 70; if (a < 1.1 && s < best) { best = s; m = c; } }; F.ch.forEach(c => c.vie > 0 && juge({ c })); F.gros.forEach(g => g.vie && g.g.userData.noyaux.forEach(n => n.userData.vie > 0 && juge({ n, gr: g }))); if (m && (!cible || (m.n || m.c) !== (cible.n || cible.c))) son.jouer('verrou', .35); cible = m; }

function proche() { let m = null, b = 1e9; const v = p => { const d = p.distanceTo(J.p); if (d < b) { b = d; m = p.clone(); } }; F.ch.forEach(c => c.vie > 0 && v(c.p)); F.gros.forEach(g => g.g.userData.noyaux.forEach(n => n.userData.vie > 0 && v(n.getWorldPosition(V())))); return m; }

// ---- vol
function voler(dt) {
  const D = J.d; let [x, y, tir, turbo] = lire(); if (J.mort) x = y = tir = turbo = 0; J.turbo += ((turbo ? 1 : 0) - J.turbo) * Math.min(1, dt * 3);
  const vire = D.vire * (1 - .35 * J.turbo), k = Math.min(1, dt * 6); let tx = -x * vire, ty = y * vire * .85;
  J.rCap += (tx - J.rCap) * k; J.rPente += (ty - J.rPente) * k; J.cap += J.rCap * dt; J.pente = borne(J.pente + J.rPente * dt, -1.35, 1.35); J.roule += (J.rCap * .62 / Math.max(.8, D.vire) * 1.15 - J.roule) * Math.min(1, dt * 4.5);
  J.avant.set(0, 0, -1).applyQuaternion(orient(J.cap, J.pente)); J.vit += (D.vitesse + (D.turbo - D.vitesse) * J.turbo - J.vit) * Math.min(1, dt * 2.2); J.v.lerp(J.avant.clone().multiplyScalar(J.mort ? 0 : J.vit), Math.min(1, dt * 4)); J.p.addScaledVector(J.v, dt);
  const v0 = J.v.length(), choc = J.mort ? 0 : bloquer(J.p, 6, J.v); if (choc > .02 && v0 > 20 && J.repos < 2.2) { blesser(borne(v0 / 1100, .05, .3)); feux.impact(J.p, 0xffc890, 14); }
  const ds = J.p.length(), rs = S.d.soleil.r * (S.trou && S.vie < .5 ? 1.6 : 1.25); if (ds < rs * 1.5) { if (Math.random() < dt * 5) blesser(.06); if (ds < rs) J.p.multiplyScalar(rs / ds); }
  if (ds > 32000) { J.p.multiplyScalar(32000 / ds); }
  J.g.position.copy(J.p); J.g.quaternion.copy(orient(J.cap, J.pente, J.roule)).multiply(new THREE.Quaternion().setFromEuler(new THREE.Euler(J.rPente * .12, J.rCap * .1, 0)));
  J.repos -= dt; if (J.repos <= 0) J.bouclier = Math.min(1, J.bouclier + dt * .3); J.tir -= dt;
  if (tir && J.tir <= 0) { J.tir = D.cadence; J.cote ^= 1; const c = J.g.userData.canons[J.cote], o = V(...c).applyQuaternion(J.g.quaternion).add(J.p); let but = J.p.clone().addScaledVector(J.avant, 800); if (enVie(cible)) { const p = lieuDe(cible), t = p.distanceTo(J.p) / 1500; if (cible.c) p.addScaledVector(cible.c.v, t); if (p.clone().sub(J.p).normalize().angleTo(J.avant) < (cmd.tactile ? .16 : .1)) but = p; } lasers.tirer(o, but.sub(o).normalize().multiplyScalar(1500), D.teinte, true, 11 * D.force, 1.4); son.jouer('laser', .75); }
  if (cmd.missile) { cmd.missile = false; if (!J.mort) lancerFusee(enVie(cible) ? cible : null); }
  if (J.mort) { J.mort -= dt; if (J.mort <= 0) { J.mort = 0; J.coque = J.bouclier = 1; J.missiles = Math.max(J.missiles, 4); J.g.visible = true; const A = F ? F.A : arrivee(S.planetes[0]); poser(A); lasers.vider(); fondu = 1; } }
}
function poser(A) { J.p.copy(A.pos); [J.cap, J.pente] = vers(A.av); J.rCap = J.rPente = J.roule = 0; J.avant.copy(A.av); J.v.copy(A.av).multiplyScalar(60); J.g.position.copy(J.p); J.g.quaternion.copy(orient(J.cap, J.pente)); poserCam(); }

function flotte(dt) {
  if (!F) return; const rang = F.rang; let att = 0;
  for (const c of F.ch) { if (c.vie <= 0) continue; const d = c.p.distanceTo(J.p); c.t -= dt; c.tir -= dt; const chasse = !J.mort && d < 1500 && etape === 'libre' && att < (rang > 4 ? 3 : 2);
    if (c.mode === 'fuite' && c.t <= 0) c.mode = 'rode'; if (c.mode !== 'fuite') { if (chasse) { att++; c.mode = 'chasse'; c.but.copy(J.p).addScaledVector(J.v, .4); if (d < 130) { c.mode = 'fuite'; c.t = 2 + Math.random() * 2; c.but.copy(c.p).addScaledVector(V(Math.random() - .5, Math.random() - .3, Math.random() - .5).normalize(), 700).addScaledVector(J.avant, 300); } } else { c.mode = 'rode'; const a = temps * .13 + c.a; c.but.copy(F.centre).add(V(Math.cos(a) * 420, Math.sin(a * 1.7) * 130 + 40, Math.sin(a) * 420)); } }
    const s = c.v.length() || 1, vd = 78 + rang * 4 + (c.mode === 'fuite' ? 50 : 0), dir = c.v.clone().divideScalar(s), w = c.but.clone().sub(c.p).normalize(), ang = dir.angleTo(w), tour = Math.min(ang, (.85 + rang * .06) * dt); if (ang > .001) { const ax = V().crossVectors(dir, w); if (ax.lengthSq() < 1e-8) ax.set(0, 1, 0); dir.applyAxisAngle(ax.normalize(), tour); }
    c.v.copy(dir).multiplyScalar(s + (vd - s) * Math.min(1, dt)); c.p.addScaledVector(c.v, dt); bloquer(c.p, 8, null); const [cp, pe] = vers(dir), cote = V(1, 0, 0).applyQuaternion(orient(cp, pe)).dot(w); c.roule = (c.roule || 0) + (-cote * 1.1 - (c.roule || 0)) * Math.min(1, dt * 3); c.g.quaternion.copy(orient(cp, pe, c.roule)); c.flammes.forEach(f => { f.material.uniforms.t.value = temps; f.material.uniforms.p.value = .8; });
    if (c.mode === 'chasse' && c.tir <= 0 && d < 950 && ang < .16) { c.salve = (c.salve || 0) + 1; c.tir = c.salve % 3 ? .16 : 1.7 - Math.min(.9, rang * .08); const b = J.p.clone().addScaledVector(J.v, d / 640 * .8).add(V(Math.random() - .5, Math.random() - .5, Math.random() - .5).multiplyScalar(26 - rang)); lasers.tirer(c.p.clone().addScaledVector(dir, 8), b.sub(c.p).normalize().multiplyScalar(640), 0xff2a14, false, .04 + rang * .0012, 2); son.jouer('laserEnnemi', borne(1 - d / 1000, 0, .8)); } }
  for (const c of F.gros) { const nx = c.g.userData.noyaux; if (c.vie) { nx.forEach((n, i) => { n.children[0].material.color.setRGB(1, .16, .07).multiplyScalar(2.6 + Math.sin(temps * 5 + i) * 1.2); n.rotation.y = temps; }); c.tir -= dt; if (c.tir <= 0 && etape === 'libre' && !J.mort && !F.fait) { const l = nx.filter(n => n.userData.vie > 0), p = l[Math.floor(Math.random() * l.length)].getWorldPosition(V()), d = p.distanceTo(J.p); c.tir = (2.6 - Math.min(.7, rang * .06)) * F.gros.filter(g => g.vie).length; if (d < 1500) { const b = J.p.clone().addScaledVector(J.v, d / 480 * .75).sub(p).normalize(); lasers.tirer(p.clone().addScaledVector(b, 18), b.multiplyScalar(480), 0xff3a18, false, .11 + rang * .002, 3.4, 2.6); son.jouer('laserEnnemi', borne(1.2 - d / 1500, .1, 1)); } } }
    else if (c.t < 14) { c.t += dt; const [a, b] = c.g.userData.moities; a.position.z -= dt * 7; a.rotation.x += dt * .028; a.rotation.z += dt * .035; b.position.z += dt * 5; b.rotation.x -= dt * .02; b.rotation.z -= dt * .026; if (c.t < 5 && Math.random() < dt * (petit ? 4 : 6)) { const p = c.g.localToWorld(V((Math.random() - .5) * 50, (Math.random() - .5) * 26, (Math.random() - .5) * 90 * (1 + c.t))); feux.boum(p, 2 + Math.random() * 3); secousse = Math.max(secousse, .35); } } }
  if (F.st) F.st.rotation.y += dt * .008;
  if (!F.fait && etape === 'libre' && !vivants()) { F.fait = true; const o = new THREE.Mesh(new THREE.OctahedronGeometry(3.4), new THREE.MeshBasicMaterial({ color: C(0xffc04a).multiplyScalar(5) })); o.position.copy(J.p).addScaledVector(J.avant, 330).add(V(0, 40, 0)); scene.add(o); F.etincelle = { o, t: 0 }; titrer('Flotte détruite', '', 2.6); }
  if (F.etincelle) { const e = F.etincelle; e.t += dt; e.o.rotation.y += dt * 3; if (e.t > 1.6) e.o.position.lerp(J.p, Math.min(1, dt * (e.t - 1.2) * 1.6)); if (Math.random() < dt * 40) feux.impact(e.o.position, 0xffc860, 1, .3);
    if (e.o.position.distanceTo(J.p) < 9 && !J.mort) { jeter(e.o); F.etincelle = null; partie.faits.push(F.i); garder(); son.jouer('etincelle'); J.coque = J.bouclier = 1; J.missiles = J.d.missiles; const r = reste().length; if (r) dire(r === 2 ? 'Une étincelle de soleil. Il en faut encore deux.' : 'Plus qu\'une étincelle.'); else W.eveil = temps + 2.6; } }
}
function matieresMobiles(dt) {
  const i = [0, 0, 0, 0], M = new THREE.Matrix4(), e = V(), r = new THREE.Quaternion(); for (const c of cailloux) { c.a += c.w * dt; r.setFromAxisAngle(c.axe, c.a); M.compose(c.p, r, e.setScalar(c.s)); const m = rochers[c.m]; if (i[c.m] < m.instanceMatrix.count) m.setMatrixAt(i[c.m]++, M); } rochers.forEach((m, k) => { m.count = i[k]; m.instanceMatrix.needsUpdate = true; });
  fusees = fusees.filter(f => { f.t += dt; if (enVie(f.c)) { const d = lieuDe(f.c).sub(f.m.position), l = d.length(); f.v.lerp(d.normalize().multiplyScalar(160 + Math.min(1, f.t) * 330), Math.min(1, dt * (1.5 + f.t * 3))); if (l < 16) { const p = f.m.position.clone(); feux.boum(p, 1.7); son.jouer('explosion', .8); if (f.c.n) frapperNoyau(f.c.gr, f.c.n, 75 * J.d.force ** .5); else { f.c.c.vie -= 75; if (f.c.c.vie <= 0) abattre(f.c.c); } touche = .2; f.t = 99; } } f.m.position.addScaledVector(f.v, dt); f.m.lookAt(f.m.position.clone().add(f.v)); feux.une(f.m.position, V(), C(0xffa050), 5, .5, 0); if (f.t > 7) { jeter2(f.m); return false; } return true; });
}
const jeter2 = m => { m.material.dispose(); m.removeFromParent(); };

// ---- caméra
function suivre(dt) { const o = orient(J.cap, J.pente, J.roule * .22), k = 1 - Math.exp(-dt * 7), rec = 23 + J.turbo * 5; camQ.slerp(o, k); camP.copy(J.p).add(V(0, 5.4, rec).applyQuaternion(camQ)); cam.position.copy(camP); cam.quaternion.copy(camQ); cam.rotateX(-.055); }
function trembler(dt) { secousse = Math.max(0, secousse - dt * 1.5); const s = secousse * secousse * 1.6; if (s > .0005) { cam.position.add(V((Math.random() - .5) * s, (Math.random() - .5) * s, 0).applyQuaternion(cam.quaternion)); cam.rotateZ((Math.random() - .5) * s * .03); } }
const champ = (v, dt) => { cam.fov += (v - cam.fov) * Math.min(1, dt * 3); cam.updateProjectionMatrix(); };

// ---- étapes
let suivant = null;
function commencer() { son.reveiller(); if (S) son.ambiance(S.d.accord); $('menu').hidden = true; J.coque = J.bouclier = 1; J.missiles = J.d.missiles; const i = reste()[0] ?? 0; lacherFlotte(); lancerFlotte(i); poser(F.A); J.p.addScaledVector(F.A.av, -260); poserCam(); aller('libre'); fondu = 1; montrer(true); titrer(S.d.nom, S.d.phrase); if (cmd.tactile) { const e = document.documentElement; try { const f = (e.requestFullscreen || e.webkitRequestFullscreen).call(e); if (f && f.then) f.then(() => screen.orientation.lock('landscape')).then(() => setTimeout(retailler, 200)).catch(() => setTimeout(retailler, 200)); } catch (x) { /* pas de plein écran ici */ } } }
function montrer(v) { $('tactile').hidden = !(v && cmd.tactile); $('bTir').hidden = $('bMissile').hidden = false; $('bPause').hidden = !v; if (!v) { $('bVoyage').hidden = true; bord.vider(); } }
function menu() { lacherFlotte(); fusees.forEach(f => jeter2(f.m)); fusees = []; lasers.vider(); if (S.portail) { jeter(S.portail); S.portail = null; } montrer(false); const A = arrivee(S.planetes[reste()[0] ?? 0]); poser(A); lancerFlotte(reste()[0] ?? 0); $('menu').hidden = false; $('pause').hidden = true; $('neuf').hidden = !(partie.sys || partie.faits.length); $('jouer').textContent = $('neuf').hidden ? 'Jouer' : 'Continuer'; $('mot').classList.remove('vif'); $('titre').classList.remove('vif'); aller('menu'); fondu = 1; }
function eveiller() { cible = null; lasers.vider(); aller('eveil'); montrer(false); son.jouer('soleil'); W.dir = J.p.clone().normalize(); W.dir.y = .16; W.dir.normalize(); if (F) { F.gros.forEach(c => c.g.visible = false); if (F.st) F.st.visible = false; } W.et = [0, 1, 2].map(i => { const o = new THREE.Mesh(new THREE.OctahedronGeometry(16), new THREE.MeshBasicMaterial({ color: C(0xffc04a).multiplyScalar(6) })); scene.add(o); return o; }); }
function finEveil() { W.et.forEach(jeter); allumer(1); if (F) { F.gros.forEach(c => c.g.visible = true); if (F.st) F.st.visible = true; } J.g.visible = true; if (S.n === SYSTEMES.length - 1) { partie.fini = true; garder(); titrer('Quatre soleils brillent', 'Tu les as tous rallumés.', 7); aller('libre'); montrer(true); poserCam(); fondu = 1; return; }
  let best = null, bs = -1; for (let i = 0; i < 24; i++) { const a = J.cap + i / 24 * 6.283, d = V(-Math.sin(a), .05, -Math.cos(a)), p = J.p.clone().addScaledVector(d, 1300); let s = 1e9; for (const m of S.planetes) for (const k of [.4, .7, 1]) s = Math.min(s, J.p.clone().addScaledVector(d, 1300 * k).distanceTo(m.position) - m.userData.r); s = Math.min(s, 900) - i % 12; if (s > bs) { bs = s; best = [d, p]; } }
  const n = SYSTEMES[S.n + 1]; S.portail = portail(n.ciel); S.portail.position.copy(best[1]); S.portail.lookAt(J.p); scene.add(S.portail); [J.cap, J.pente] = vers(best[0]); J.v.set(0, 0, 0); J.avant.copy(best[0]); poserCam(); aller('libre'); montrer(true); fondu = 1; dire('Un passage s\'est ouvert. Traverse-le.', 6); lacherFlotte(); }
function traverser() { const n = S.n + 1, a = S.d.ciel, b = SYSTEMES[n].ciel; son.jouer('saut'); jeter(S.portail); lacherFlotte(); lasers.vider(); fusees.forEach(f => jeter2(f.m)); fusees = []; montrer(false); $('tactile').hidden = !cmd.tactile; $('bTir').hidden = $('bMissile').hidden = true; const vieux = S; J.g.removeFromParent(); tunnel.partir(a, b, J.g); passe.scene = tunnel.scene; aller('tunnel'); fondu = 1; tunnel.scene.environment = scene.environment; demonter(vieux); tunnel.scene.environment = null; suivant = null; partie.sys = n; partie.faits = []; garder(); batir(n).then(s => { suivant = s; }); dire('Attrape les éclats. Évite les cubes.', 4); }
function sortir() { J.g.removeFromParent(); scene.add(J.g); passe.scene = scene; installer(suivant); suivant = null; J.missiles = Math.min(J.d.missiles + Math.floor(tunnel.pris / 5), J.d.missiles * 2); J.coque = J.bouclier = 1; lancerFlotte(reste()[0]); poser(F.A); J.p.addScaledVector(F.A.av, -420); J.vit = J.d.turbo; poserCam(); aller('libre'); montrer(true); fondu = 1.4; son.jouer('saut', .7); titrer(S.d.nom, S.d.phrase, 4.5); }

function etapes(dt) {
  phase += dt; const reacteur = v => J.g.userData.feux.forEach(f => { f.material.uniforms.t.value = temps; f.material.uniforms.p.value = v; });
  if (etape === 'menu') { const a = temps * .1 + 2.5; J.g.quaternion.copy(orient(J.cap, J.pente, Math.sin(temps * .5) * .05)); reacteur(.35); const c = J.p.clone().add(V(Math.sin(a) * 6, 5 + Math.sin(temps * .2) * 2, 27).applyQuaternion(orient(J.cap, 0))); cam.position.copy(c); const b = J.p.clone().add(V(-9, 1.5, 0).applyQuaternion(orient(J.cap, 0))); cam.lookAt(b); champ(52, 1); flotte(dt); poudre.v.value.set(0, 0, 0); return; }
  if (etape === 'libre') { voler(dt); viser(); flotte(dt); reacteur(.75 + J.turbo * 1.5); suivre(dt); champ(62 + J.turbo * 16, dt); poudre.v.value.copy(J.v).multiplyScalar(.012 + .03 * J.turbo); poudre.f.value = .4 + .8 * J.turbo;
    const D = enCombat() || J.mort ? null : destination(); W.dest = D; if (cmd.voyage) { cmd.voyage = false; if (D) voyager(D); }
    if (F && !F.vu && J.p.distanceTo(F.centre) < 2600) { F.vu = true; if (!F.fait && partie.sys + partie.faits.length === 0) W.mot = temps + 4.6; else if (!F.fait) dire(S.d.planetes[F.i].mot); } if (W.mot && temps > W.mot) { W.mot = 0; dire(S.d.planetes[F ? F.i : 0].mot); }
    S.planetes.forEach((p, i) => { if (!p.userData.p.lune && (!F || F.i !== i) && !partie.faits.includes(i) && J.p.distanceTo(arrivee(p).pos) < 2400) lancerFlotte(i); });
    if (W.eveil && temps > W.eveil) { W.eveil = 0; eveiller(); } else if (S.portail && J.p.distanceTo(S.portail.position) < 95) traverser(); return; }
  if (etape === 'voyage') { const t = borne(phase / W.duree, 0, 1), u = doux(t), p = W.f.getPoint(u), tg = W.f.getTangent(borne(u, .001, .999)), av = W.a.clone(); J.v.copy(p).sub(J.p).divideScalar(Math.max(dt, .001)); J.p.copy(p); const [c, pe] = vers(tg.lerp(W.A.av, doux(borne((t - .72) / .28, 0, 1))).normalize()); const e = Math.min(1, phase / 1.1); let dc = ((c - W.c0 + 9.42478) % 6.28319 + 6.28319) % 6.28319 - 3.14159; J.cap = W.c0 + dc * doux(e); J.pente = W.p0 + (pe - W.p0) * doux(e); J.roule *= 1 - dt * 2; J.avant.set(0, 0, -1).applyQuaternion(orient(J.cap, J.pente)); J.g.position.copy(J.p); J.g.quaternion.copy(orient(J.cap, J.pente, Math.sin(t * 3.14) * .25)); J.turbo = Math.sin(t * Math.PI); reacteur(.8 + J.turbo * 3); suivre(dt); champ(62 + J.turbo * 38, dt * 2); secousse = Math.max(secousse, J.turbo * .22); poudre.v.value.copy(J.avant).multiplyScalar(4 + J.turbo * 90); poudre.f.value = 1 + J.turbo * 2; flotte(dt);
    if (t >= 1) { poudre.f.value = 1; J.vit = 120; J.v.copy(J.avant).multiplyScalar(120); aller('libre'); cmd.voyage = false; if (!W.d.portail && S.d.planetes[W.d.i].lune) { J.coque = J.bouclier = 1; J.missiles = J.d.missiles; son.jouer('etincelle', .6); dire('Frérot, la petite lune, te répare.'); } else if (!W.d.portail && partie.faits.includes(W.d.i)) dire(S.d.planetes[W.d.i].nom + ' est libre.', 2.5); } return; }
  if (etape === 'eveil') { const t = phase, r = S.d.soleil.r, k = borne((t - 2.4) / 3.6, 0, 1); allumer(k); cam.position.copy(W.dir).multiplyScalar(r * (5.2 + t * .22)).applyAxisAngle(V(0, 1, 0), t * .04); cam.lookAt(0, 0, 0); champ(50, 1); W.et.forEach((o, i) => { const u = borne(t / 2.6, 0, 1), a = i * 2.094 + t * 1.6, d = r * 4 * (1 - u * u); o.position.copy(cam.position).multiplyScalar(.55 * (1 - u * u)).add(V(Math.cos(a) * d * .24, Math.sin(a) * d * .24, 0).applyQuaternion(cam.quaternion)); o.visible = u < 1; o.rotation.y = t * 4; }); if (t > 2.4 && t - dt <= 2.4) { fondu = .9; secousse = 1; } J.g.visible = false; if (t > 3.6 && t - dt <= 3.6) titrer(S.d.nom, 'Le soleil brille de nouveau.', 3.6); if (t > 8.6 || (t > 3 && cmd.passer)) { cmd.passer = false; finEveil(); } return; }
  if (etape === 'tunnel') { const [x, y, , turbo] = lire(); if (tunnel.fini && !suivant) tunnel.t = tunnel.duree - .8; const e = tunnel.avancer(dt, x, y, turbo, cam); champ(74 + (turbo ? 14 : 0), dt); reacteur(turbo ? 2.6 : 1.6); if (e === 'choc') { son.jouer('degat'); mal = .5; } if (e === 'eclat') son.jouer('eclat'); if (tunnel.fini && suivant) sortir(); }
}

// ---- tableau de bord
const T3 = V(), ecran = p => { T3.copy(p).project(cam); const d = p.clone().sub(cam.position).dot(V(0, 0, -1).applyQuaternion(cam.quaternion)) < 0; return { x: (T3.x + 1) / 2 * LX, y: (1 - T3.y) / 2 * LY, derriere: d }; }, km = d => d < 950 ? Math.round(d / 10) * 10 + ' m' : (d / 1000).toFixed(1).replace('.', ',') + ' km', capDe = p => { const d = p.clone().sub(J.p); return -Math.atan2(-d.x, -d.z) * 57.2958; };
const eBord = {};
function tableau(dt) {
  touche -= dt; mal = Math.max(0, mal - dt * 1.3); if (motFin && temps > motFin) { motFin = 0; $('mot').classList.remove('vif'); } if (titreFin && temps > titreFin) { titreFin = 0; $('titre').classList.remove('vif'); }
  if (etape !== 'libre' && etape !== 'voyage') { if (etape !== 'menu') bord.vider(); return; } const e = eBord, combat = enCombat(), b = but(); e.tactile = cmd.tactile; e.marge = cmd.tactile ? 22 : 26; e.forme = J.d.id; e.coque = J.coque; e.bouclier = J.bouclier; e.missiles = J.missiles; e.mal = mal; e.touche = touche; e.etincelles = partie.fini ? 3 : partie.faits.length; e.cap = -J.cap * 57.2958; e.objectif = combat ? `Détruire la flotte : ${vivants()}` : S.portail ? 'Traverser le passage' : b ? `Aller sur ${b.nom}` : partie.fini ? 'Voler où tu veux' : 'Rallumer le soleil';
  e.reperes = []; if (b && !combat) e.reperes.push({ cap: capDe(b.pos), c: '#ffc75a' }); if (enVie(cible)) e.reperes.push({ cap: capDe(lieuDe(cible)), c: '#ff3b30' });
  e.radar = []; const rot = orient(J.cap, 0).invert(), po = (p, c, s) => { const d = p.clone().sub(J.p).applyQuaternion(rot).divideScalar(1500); e.radar.push({ x: d.x, z: d.z, c, s }); }; if (F && !F.fait) { F.ch.forEach(c => c.vie > 0 && po(c.p, '#ff3b30')); F.gros.forEach(c => c.vie && po(c.g.position, '#ff7a5c', 6)); } if (b && !combat) po(b.pos, '#ffc75a', 4.5);
  e.lieux = []; if (!combat && etape === 'libre') { S.planetes.forEach((p, i) => { const d = J.p.distanceTo(p.position), v = b && b.i === i; if (d > p.userData.r * 3.2 || (v && J.p.distanceTo(F && F.i === i ? F.centre : p.position) > 3200)) e.lieux.push({ ...ecran(p.position), nom: S.d.planetes[i].nom, dist: km(d), but: v }); }); if (S.portail && J.p.distanceTo(S.portail.position) > 750) e.lieux.push({ ...ecran(S.portail.position), nom: 'Passage', dist: km(J.p.distanceTo(S.portail.position)), but: true }); }
  if (combat && etape === 'libre' && !enVie(cible)) { const p = proche(); if (p) { e.lieux.push({ ...ecran(p), nom: '', dist: km(p.distanceTo(J.p)), but: true, rouge: true }); e.reperes.push({ cap: capDe(p), c: '#ff3b30' }); } }
  e.cible = null; e.dessus = false; if (etape === 'libre' && enVie(cible)) { const p = lieuDe(cible), s = ecran(p), d = p.distanceTo(J.p); if (!s.derriere) { const u = cible.n ? cible.n.userData : cible.c; e.cible = { x: s.x, y: s.y, q: borne((cible.n ? 15 : 13) * LY / d / 1.2 * 1.05, 14, 90), vie: u.vie / u.max, dist: km(d) }; e.dessus = p.sub(J.p).normalize().angleTo(J.avant) < .1; } }
  e.viseur = etape === 'libre' && !J.mort ? ecran(J.p.clone().addScaledVector(J.avant, 700)) : null; const m = viseur(); e.souris = m && etape === 'libre' ? { x: LX / 2 + m.x * Math.min(LX, LY) * .42, y: LY / 2 - m.y * Math.min(LX, LY) * .42 } : null;
  const D = etape === 'libre' ? W.dest : null, bv = $('bVoyage'), txt = D ? (D.portail ? 'Vers le passage' : 'Voyager : ' + D.nom) + (cmd.tactile ? '' : '  [F]') : ''; if (bv.hidden !== !D) bv.hidden = !D; if (D && bv.firstChild.textContent !== txt) bv.firstChild.textContent = txt; e.bouton = !!D; if (cmd.tactile && $('nMissile').textContent !== '' + J.missiles) $('nMissile').textContent = J.missiles; bord.dessiner(e);
}

// ---- éclat du soleil dans l'objectif
let vueSoleil = 0; function reflets(dt) { const [a, b] = eblouir; if (!S || etape === 'tunnel') { a.visible = b.visible = false; return; } const d = cam.position.length(), dir = cam.position.clone().negate().normalize(), r = S.d.soleil.r; let v = S.trou && S.vie < .5 ? 0 : 1; for (const p of S.planetes) { const o = p.position.clone().sub(cam.position), t = o.dot(dir); if (t > 0 && t < d) { const m = Math.sqrt(Math.max(0, o.lengthSq() - t * t)); v *= borne((m - p.userData.r * .985) / (p.userData.r * .03), 0, 1); } } vueSoleil += (v - vueSoleil) * Math.min(1, dt * 9); a.visible = b.visible = vueSoleil > .01; const l = borne(d, 60, 900), k = l / d, col = jour.color, f = vueSoleil * (.55 + .5 * S.vie); a.position.copy(cam.position).addScaledVector(dir, l); b.position.copy(a.position); const s = Math.min(l * 1.5, r * k * 9 + l * .35); a.scale.set(s, s, 1); b.scale.set(l * 2.1, l * .012, 1); a.material.color.copy(col).multiplyScalar(f * (.8 - .42 * S.vie)); b.material.color.copy(col).multiplyScalar(f * .7); }

// ---- boucle
let avant = 0, moy = 16, pauseOn = false, compte = 0;
function image(t) { requestAnimationFrame(image); const brut = Math.min(.1, (t - avant) / 1000 || .016); avant = t; if (!S && etape !== 'tunnel') return; if (pauseOn || document.hidden) return; avancer(Math.min(.05, brut)); regler(brut * 1000); }
function avancer(dt0) {
  if (lentFin > 0) { lentFin -= dt0; if (lentFin <= 0) lent = 1; } const dt = dt0 * lent; temps += dt; etapes(dt); if (etape !== 'tunnel' && S) { feux.avancer(dt, LY * nettete * .85); lasers.avancer(dt, toucherLaser); matieresMobiles(dt); for (const p of S.planetes) { p.userData.com.temps.value = temps; } S.soleil.userData.un.temps.value = temps; if (S.trou) S.trou.userData.un.temps.value = temps; if (S.portail) { S.portail.userData.t.value = temps; S.portail.children.forEach(m => { if (m.userData.v) { m.rotation.x = Math.sin(temps * m.userData.v) * .5; m.rotation.y = Math.cos(temps * m.userData.v) * .5; } }); } const s = (etape === 'eveil' ? cam.position : J.p).clone().negate().normalize(); jour.target.position.copy(J.p); appoint.target.position.copy(J.p); appoint.position.copy(J.p).add(V(14, 26, 20).applyQuaternion(cam.quaternion)); jour.position.copy(J.p).addScaledVector(s, 80); poudre.o.value.copy(cam.position); }
  trembler(dt0); reflets(dt0); fondu = Math.max(0, fondu - dt0 * .9); $('voile').style.opacity = Math.min(1, fondu); tableau(dt0);
  const vol = etape === 'libre' || etape === 'voyage' || etape === 'tunnel'; son.moteurs(vol && !J.mort ? 1 : 0, etape === 'tunnel' ? .6 : J.turbo); son.tendre(etape === 'libre' && enCombat() ? 1 : 0); son.battre(); comp.render();
}
function regler(ms) { if (q.has('net')) return; moy += (ms - moy) * .05; if (++compte < 90) return; const v = moy > 27 ? nettete * .85 : moy < 17.6 && nettete < plafond ? nettete * 1.08 : nettete; const n = borne(v, .6, plafond); if (moy > 27) plafond = Math.max(.6, n * 1.05); if (Math.abs(n - nettete) > .02) { nettete = n; retailler(); } compte = 0; }

// ---- boutons
const pauser = v => { if (v && !['libre', 'voyage', 'tunnel'].includes(etape)) return; pauseOn = v; $('pause').hidden = !v; son.moteurs(0, 0); if (v) { $('oMusique').value = son.reglage.musique; $('oEffets').value = son.reglage.effets; $('oSens').value = options.sens; $('oInverse').checked = options.inverse; $('touches').hidden = cmd.tactile; $('quitter').hidden = etape === 'tunnel'; } else garder(); };
brancher(() => !pauseOn && etape !== 'menu' && etape !== 'charge');
$('jouer').onclick = () => { son.reveiller(); son.jouer('clic'); commencer(); };
$('neuf').onclick = async () => { son.reveiller(); partie.sys = 0; partie.faits = []; partie.fini = false; garder(); if (S.n) { $('menu').hidden = true; await charger(0); } else allumer(0); commencer(); };
$('avant').onclick = () => { son.reveiller(); choisir(partie.v - 1); son.jouer('clic'); poser(arrivee(S.planetes[reste()[0] ?? 0])); garder(); }; $('apres').onclick = () => { son.reveiller(); choisir(partie.v + 1); son.jouer('clic'); poser(arrivee(S.planetes[reste()[0] ?? 0])); garder(); };
$('bPause').onclick = () => pauser(true); $('reprendre').onclick = () => pauser(false); $('quitter').onclick = () => { pauser(false); menu(); };
$('oMusique').oninput = e => { son.reglage.musique = +e.target.value; son.volumes(); }; $('oEffets').oninput = e => { son.reglage.effets = +e.target.value; son.volumes(); son.jouer('clic'); }; $('oSens').oninput = e => { options.sens = +e.target.value; }; $('oInverse').onchange = e => { options.inverse = e.target.checked; };
addEventListener('keydown', e => { if (e.code === 'Escape') pauser(!pauseOn); if (etape === 'eveil') cmd.passer = true; }); $('toile').addEventListener('pointerdown', () => { if (etape === 'eveil') cmd.passer = true; });
for (const k of ['pointerup', 'touchend', 'keydown']) addEventListener(k, () => { if (son.etat()) son.reveiller(); }); document.addEventListener('visibilitychange', () => { if (document.hidden) pauser(true); else if (son.etat()) son.reveiller(); });
async function charger(n) { etape = 'charge'; $('charge').hidden = false; if (S) { lacherFlotte(); demonter(S); } const s = await batir(n, v => { $('barre').style.width = v * 100 + '%'; }); installer(s); $('charge').hidden = true; }
if (q.has('essai')) window.jeu = { proche, J, comp, partie, SYSTEMES, get S() { return S; }, get F() { return F; }, get etape() { return etape; }, get moy() { return moy; }, rendu, tunnel, cam, son, avancer, voyager, eveiller, commencer, vivants, poser, abattre, frapperNoyau, figer(v) { pauseOn = v; }, cmd, W, get cible() { return cible; } };
retailler(); choisir(partie.v || 0); requestAnimationFrame(image); charger(borne(partie.sys, 0, SYSTEMES.length - 1)).then(menu).catch(e => { console.error(e); $('accroche').textContent = 'Le jeu n\'a pas pu démarrer sur cet appareil.'; });
