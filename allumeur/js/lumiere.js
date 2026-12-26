// Vrais ciels photographiés et vrai hangar : ils éclairent la scène et se reflètent dans le métal. Préparés par outils/ciels.py.
import * as THREE from '../lib/three.module.min.js';
let pmrem = null, hangar = null; const ou = n => new URL('../image/ciels/' + n + '.webp', import.meta.url).href, C = {};
export const brancherLumiere = p => { pmrem = p; charger('hangar').then(i => { // neutre à moitié : chaque vaisseau garde sa couleur
  const c = document.createElement('canvas'); c.width = 512; c.height = 256; const g = c.getContext('2d', { willReadFrequently: true }); g.drawImage(i, 0, 0, 512, 256); const d = g.getImageData(0, 0, 512, 256).data, f = new Float32Array(512 * 256 * 4);
  for (let y = 0; y < 256; y++) for (let x = 0; x < 512; x++) { const a = (y * 512 + x) * 4, b = ((255 - y) * 512 + x) * 4, v = [0, 1, 2].map(k => (d[a + k] / 255) ** 2 * 6), l = v[0] * .3 + v[1] * .59 + v[2] * .11; for (let k = 0; k < 3; k++) f[b + k] = l + (v[k] - l) * .35; f[b + 3] = 1; }
  const t = new THREE.DataTexture(f, 512, 256, THREE.RGBAFormat, THREE.FloatType); t.mapping = THREE.EquirectangularReflectionMapping; t.magFilter = t.minFilter = THREE.LinearFilter; t.needsUpdate = true; hangar = pmrem.fromEquirectangular(t).texture; t.dispose(); }).catch(() => {}); };
export const reflets = () => hangar;
export function charger(n) { return C[n] ??= new Promise((ok, non) => { const i = new Image(); i.onload = () => ok(i); i.onerror = () => { delete C[n]; non(new Error(n)); }; i.src = ou(n); }); }
// hauteur du soleil sur chaque photo
export const HAUT = { cumulus: 43, braise: 9, soir: 17, voile: 38, orage: 12, crepuscule: 10 };
export async function texture(n) { const i = await charger(n), t = new THREE.Texture(i); t.wrapS = THREE.RepeatWrapping; t.generateMipmaps = false; t.minFilter = THREE.LinearFilter; t.needsUpdate = true; return t; }
export function eclairer(maille) { const s = new THREE.Scene(); s.add(maille); const r = pmrem.fromScene(s, .008, 1, 4000); return r; }
