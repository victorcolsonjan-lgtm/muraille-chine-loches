// Banc d'essai du décor (non publié).
import { THREE, V3, U, attentes, lerp, lisse } from './base.js';
import * as T from './terrain.js';
import { batir, semerDecor, CHUTES, MOBILES } from './batir.js';
import { creerCiel, creerFumees, creerFlammes, creerPoussieres } from './air.js';
import { rendu, scene, cam, Q, taille, ombreDecor, dessiner, F } from './rendu.js';
(async () => { const t = [performance.now()], m = n => { t.push(performance.now()); console.info(n, Math.round(t.at(-1) - t.at(-2))); };
  T.preparer(); T.creerTerrain(scene); T.creerVoute(scene); m('terrain'); batir(scene); m('batir'); semerDecor(scene); m('decor'); T.creerLueurs(); m('lueurs'); T.creerHorizon(scene); T.creerEau(scene); T.creerLave(scene); T.creerChutes(scene, CHUTES); creerCiel(scene); creerFumees(scene); creerFlammes(scene); const p = creerPoussieres(scene); await Promise.all(attentes); p.uH.value = taille() * .94; m('images'); ombreDecor(); m('ombres');
  window.VUE = { voir(c, v, t = 5, fov = 56, e) { U.uT.value = t; MOBILES.forEach(q => q.f(t)); cam.fov = fov; cam.updateProjectionMatrix(); cam.position.set(...c); cam.lookAt(...v); cam.updateMatrixWorld(); U.uCam.value.copy(cam.position); const b = lisse(-40, 34, c[0]); F.uB.value = b; F.uExp.value = e ?? lerp(1.75, .95, b); dessiner(); return [rendu.info.render.triangles, rendu.info.render.calls]; }, T, Q, U, cam, scene, taille };
})().catch(e => { console.error(e.stack); window.VUE = null; window.RATE = 1; });
