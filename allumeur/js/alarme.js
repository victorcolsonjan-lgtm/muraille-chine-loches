// L'alarme d'un vaisseau qui va sauter : une sirène qui s'emballe. Plus de compte à rebours, tout saute presque aussitôt.
import * as son from './son.js';
let av = 0, t = 0;
// r : secondes restantes ; v : volume
export function sonner(r, dt, v = 1) { if (!av || r > av + 1) t = 0; av = r; t -= dt; if (t <= 0) { t = r > 2 ? .85 : .4; son.jouer('sirene', v); son.jouer('bip', v); } }
export const taire = () => { av = 0; };
