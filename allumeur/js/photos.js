// Vraies textures photo (Poly Haven, CC0), préparées par outils/textures.py : _c couleur neutre, _n relief, _r rugosité.
import * as THREE from '../lib/three.module.min.js';
const ou = f => new URL('../image/matieres/' + f + '.webp', import.meta.url).href;
// celles qui servent à peindre les tôles sont prêtes avant le reste ; si l'une manque, la peinture d'origine suffit
const images = {};
await Promise.all(['tole', 'usee', 'mur', 'damier'].flatMap(n => ['c', 'n', 'r'].map(async s => { const i = new Image(); i.src = ou(n + '_' + s); try { await Promise.race([i.decode(), new Promise((_, r) => setTimeout(r, 12000))]); images[n + '_' + s] = i; } catch (e) { /* on s'en passe */ } })));
export const image = n => images[n];
// les autres arrivent quand on en a besoin ; en attendant, un gris moyen et un relief plat
const T = {}, gris = document.createElement('canvas'), plat = document.createElement('canvas'), vide = document.createElement('canvas'); for (const [c, k] of [[gris, '#808080'], [plat, '#8080ff'], [vide]]) { c.width = c.height = 4; const g = c.getContext('2d'); if (k) { g.fillStyle = k; g.fillRect(0, 0, 4, 4); } }
export function photo(n) {
  if (T[n]) return T[n]; const relief = n.endsWith('_n'), t = T[n] = new THREE.Texture(relief ? plat : n.startsWith('flore') ? vide : gris); if (!n.startsWith('flore')) t.wrapS = t.wrapT = THREE.RepeatWrapping; else t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4; t.needsUpdate = true; t.userData.garde = true;
  const i = new Image(); i.onload = () => { t.dispose(); t.image = i; t.needsUpdate = true; }; i.src = ou(n); return t;
}
