// L'alarme d'un vaisseau qui va sauter : trente secondes, une sirène, une voix qui annonce, puis chaque seconde à la fin.
import * as son from './son.js';
export const ANNONCES = { y30: 'Alerte. Explosion dans trente secondes.', y20: 'Vingt secondes.', y10: 'Plus que dix secondes.', y5: 'Cinq.', y4: 'Quatre.', y3: 'Trois.', y2: 'Deux.', y1: 'Un.' };
export const DELAI = 30; let av = 0, t = 0, pret = false;
// r : secondes restantes ; v : volume (loin d'elle, on l'entend à peine) ; dire : la voix annonce aussi les trente secondes
export function sonner(r, dt, v = 1, dire = true) {
  if (!pret) { pret = true; Object.keys(ANNONCES).forEach(son.preparer); } if (!av || r > av + 1) { t = 0; av = r + .01; if (r > 28 && dire && v > .5) son.annoncer('y30'); }
  t -= dt; if (t <= 0) { t += r > 10 ? 1.7 : r > 4 ? 1 : .5; if (t < 0) t = .1; if (r > 10 || r > 4 && Math.ceil(r) % 2) son.jouer('sirene', v); if (r <= 10) son.jouer('bip', v); }
  if (v > .5) for (const s of [30, 20, 10, 5, 4, 3, 2, 1]) if (av > s && r <= s) son.annoncer('y' + s); av = r;
}
export const taire = () => { av = 0; };
