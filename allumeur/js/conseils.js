// Un conseil par geste, au bon moment, une seule fois dans la vie du joueur
let vus = []; try { vus = JSON.parse(localStorage.getItem('soleil-nuit-conseils') || '[]'); } catch (e) { vus = []; }
export function conseil(cle, montrer) { if (vus.includes(cle)) return false; vus.push(cle); try { localStorage.setItem('soleil-nuit-conseils', JSON.stringify(vus)); } catch (e) { /* stockage fermé */ } montrer(); return true; }
export const vu = cle => vus.includes(cle);
