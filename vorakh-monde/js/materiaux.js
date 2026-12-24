// Matières : un seul endroit pour charger les images, régler chaque matière et mesurer ce qu'elles coûtent.
// Le jeu éclaire avec ses propres shaders : les réglages ci-dessous y sont écrits en dur au montage, les uniformes DEBUG restent vivants.
import * as THREE from '../lib/three.module.min.js';
const TACT = matchMedia('(pointer:coarse)').matches;

// ---- cache d'images avec comptage : la dernière matière qui rend son image la libère de la carte graphique
const CACHE = new Map(), LINEAIRE = /_n$|fissures|carte/; export const attentes = []; let suivi = () => { }, aniso = TACT ? 4 : 8;
export const quandLu = f => { suivi = f; };
export function texture(n, bord) {
  let q = CACHE.get(n); if (q) { q.n++; return q.t; } const t = new THREE.Texture(); t.name = n; t.wrapS = t.wrapT = bord ? THREE.ClampToEdgeWrapping : THREE.RepeatWrapping; t.anisotropy = aniso; t.generateMipmaps = true; t.minFilter = THREE.LinearMipmapLinearFilter;
  t.colorSpace = THREE.NoColorSpace; // relief, hauteur et masques sont lus tels quels ; l'albédo est linéarisé dans le shader (c*c), son alpha porte la hauteur
  q = { t, n: 1, lineaire: LINEAIRE.test(n) }; CACHE.set(n, q); attentes.push(new Promise((ok, non) => { const i = new Image(); i.onload = () => { t.image = i; t.needsUpdate = true; suivi(); ok(); }; i.onerror = () => non(new Error('image ' + n)); i.src = 'img/' + n + '.webp'; })); return t;
}
export function rendreTexture(t) { const q = CACHE.get(t?.name); if (q && --q.n <= 0) { t.dispose(); CACHE.delete(t.name); } }
// carte graphique intégrée ou mobile : filtrage 8 au plus ; carte dédiée : 16
export function calibrer(r) { const g = r.getContext(), x = g.getExtension('WEBGL_debug_renderer_info'), nom = x ? String(g.getParameter(x.UNMASKED_RENDERER_WEBGL)) : '', dediee = /GeForce|RTX|GTX|Quadro|Radeon (RX|Pro)|Arc\b|Apple M/i.test(nom); aniso = Math.min(TACT ? 4 : dediee ? 16 : 8, r.capabilities.getMaxAnisotropy()); for (const { t } of CACHE.values()) { t.anisotropy = aniso; if (t.image) t.needsUpdate = true; } DEBUG_MATS.carte = nom || 'inconnue'; DEBUG_MATS.rendu = r; }

// ---- réglages : rugosité [sec bas, sec haut], métal, relief ; m = mouillé
export const PBR = {
  roche: { r: [.85, .96], me: 0, n: 1.25 }, gres: { r: [.85, .95], me: 0, n: 1.2 }, dalles: { r: [.72, .88], me: .02, n: 1.2, m: [.25, .45] }, moellon: { r: [.74, .90], me: .02, n: 1.25, m: [.25, .45] },
  bois: { r: [.75, .92], me: 0, n: .95 }, metal: { r: [.35, .65], me: .85, n: 1.0 }, rouille: { r: [.80, .95], me: .2, n: 1.15 }, os: { r: [.62, .80], me: 0, n: .95 }, cape: { r: [.82, .95], me: 0, n: .8 },
  fissures: { r: [.60, .85], n: 1.5, repos: .4, vif: 2.8 }, eau: { r: [.08, .22], n: .7 },
};
export const gl = v => { const s = String(+v.toFixed(4)); return s.includes('.') ? s : s + '.'; };
export const rug = (k, h) => `mix(${gl(PBR[k].r[1])},${gl(PBR[k].r[0])},clamp(${h},0.,1.))`, rel = k => gl(PBR[k].n);

// ---- réglages vivants, depuis la console : DEBUG_MATS.normalScale = 2
export const uMat = { uRug: { value: 1 }, uRel: { value: 1 }, uEmi: { value: 1 } }; const MATS = new Set(); let fil = false;
export const suivre = m => { MATS.add(m); m.wireframe = fil; m.addEventListener('dispose', () => MATS.delete(m)); return m; };
export const DEBUG_MATS = {
  carte: '', rendu: null, images: 0, ms: 0,
  get roughnessScale() { return uMat.uRug.value; }, set roughnessScale(v) { uMat.uRug.value = +v; }, get normalScale() { return uMat.uRel.value; }, set normalScale(v) { uMat.uRel.value = +v; }, get emissiveBoost() { return uMat.uEmi.value; }, set emissiveBoost(v) { uMat.uEmi.value = +v; },
  get wireframe() { return fil; }, set wireframe(v) { fil = !!v; for (const m of MATS) m.wireframe = fil; },
  stats() { const i = this.rendu?.info, T = [...CACHE.values()].map(q => ({ image: q.t.name, usages: q.n, Mo: q.t.image ? +(q.t.image.width * q.t.image.height * 4 * 1.333 / 1048576).toFixed(1) : 0 })); return { carte: this.carte, filtrage: aniso, 'images par seconde': this.ms ? Math.round(1000 / this.ms) : 0, triangles: i?.render.triangles, appels: i?.render.calls, matieres: MATS.size, geometries: i?.memory.geometries, textures: i?.memory.textures, 'Mo de textures': +T.reduce((a, b) => a + b.Mo, 0).toFixed(1), detail: T }; },
};
window.DEBUG_MATS = DEBUG_MATS;
