// La balade : chargement, commandes, déplacement, caméra, passage d'un monde à l'autre.
import { THREE, V3, U, $, MONDE, clamp, lerp, lisse, amorti, ecart, tourner, bruit, avance, attentes, lire, TACTILE } from './base.js';
import { creerTerrain, creerLueurs, creerHorizon, creerFluide, creerChutes, solTerrain, surChemin, faille, riviere } from './terrain.js';
import { batir, semerDecor, MARCHES, OBST } from './batir.js';
import { creerCiel, creerFumees, creerFlammes, creerPoussieres } from './air.js';
import { Heros } from './heros.js';
import { rendu, scene, cam, Q, taille, ombreDecor, ombreHeros, dessiner, F } from './rendu.js';
import { Son } from './son.js';

const test = new URLSearchParams(location.search); let heros, pous, mode = 'charge', horloge = 0;
const total = 1.9e6 + 23 * 150000; avance.suivi = () => { $('barreF').style.transform = `scaleX(${Math.min(1, avance.lus / total) * .8})`; };
const etape = (t, x) => { $('etatC').textContent = t; $('barreF').style.transform = `scaleX(${x})`; return new Promise(r => setTimeout(r, 20)); };

// ---- où peut-on poser le pied
function sol(x, z, y = 1e9) { let h = solTerrain(x, z); for (const m of MARCHES) if (x > m.x0 && x < m.x1 && z > m.z0 && z < m.z1) { const k = m.y(x); if (k < y + .9 && (k > h || m.pont)) h = Math.max(h, k); } return h; }
const surPont = (x, z) => MARCHES.some(m => x > m.x0 && x < m.x1 && z > m.z0 + .28 && z < m.z1 - .28);
function libre(x, z, y, x0, z0) {
  const g = x0 !== undefined; // déjà coincé : on ne garde que ce qui l'en sort
  const h = sol(x, z, y); if (h < y - 1.1 || h > y + (g ? 1.2 : .75) || h < MONDE.LAVE + 1.2 && h < y) return false; if (x < -172 || x > 181.5) return false;
  if (!g && !surPont(x, z)) { const e = .55; for (const [a, b] of [[e, 0], [-e, 0], [0, e], [0, -e]]) { const k = sol(x + a, z + b, y); if (k < h - 1.15) return false; } }
  for (const o of OBST) { if (y > o.y1 - .2 || y + 1.8 < o.y0) continue; if (o.r !== undefined ? (x - o.x) ** 2 + (z - o.z) ** 2 < (g ? Math.min((o.r + .32) ** 2, (x0 - o.x) ** 2 + (z0 - o.z) ** 2) : (o.r + .32) ** 2) : x > o.x0 - .3 && x < o.x1 + .3 && z > o.z0 - .3 && z < o.z1 + .3 && !(g && x0 > o.x0 - .3 && x0 < o.x1 + .3 && z0 > o.z0 - .3 && z0 < o.z1 + .3)) return false; } return true;
}

// ---- commandes : positions des touches (ZQSD comme WASD), souris, doigts, manette
const T = {}, E = { x: 0, y: 0, lx: 0, ly: 0, court: false, saut: false }; let lacet = Math.PI / 2 + .25, tangage = .10, recul = 4.6, reculV = 4.6, dernierGeste = 0;
const tourne = (dx, dy, k) => { lacet -= dx * k; tangage = clamp(tangage + dy * k, -.62, 1.25); dernierGeste = horloge; };
addEventListener('keydown', e => { if (e.target.matches?.('input,select')) return; T[e.code] = 1; if (e.code === 'Space') { if (mode === 'titre') entrer(); else E.saut = true; e.preventDefault(); } if (/^Arrow/.test(e.code)) e.preventDefault(); if (mode !== 'jeu') return; if (e.code === 'KeyM') couper(); if (e.code === 'KeyH') { document.body.classList.toggle('photo'); } if (/^Digit[1-3]$/.test(e.code)) aller(+e.code.slice(5) - 1); });
addEventListener('keyup', e => { T[e.code] = 0; }); addEventListener('blur', () => { for (const k in T) T[k] = 0; });
const toile = $('jeu'), doigts = new Map(); let stick = null;
toile.addEventListener('contextmenu', e => e.preventDefault());
toile.addEventListener('pointerdown', e => {
  if (mode !== 'jeu') return; toile.setPointerCapture?.(e.pointerId); if (e.pointerType === 'touch') document.body.classList.add('tactile');
  if (e.pointerType === 'mouse') { doigts.set(e.pointerId, { x: e.clientX, y: e.clientY, r: 'cam' }); toile.requestPointerLock?.()?.catch?.(() => { }); return; }
  if (!stick && e.clientX < innerWidth * .45) { stick = { id: e.pointerId, x: e.clientX, y: e.clientY }; const s = $('stick'); s.style.left = e.clientX + 'px'; s.style.top = e.clientY + 'px'; s.classList.add('oui'); } else doigts.set(e.pointerId, { x: e.clientX, y: e.clientY, r: 'cam' });
  const c = [...doigts.values()]; if (c.length === 2) ecartDoigts = Math.hypot(c[0].x - c[1].x, c[0].y - c[1].y);
}); let ecartDoigts = 0;
toile.addEventListener('pointermove', e => {
  if (mode !== 'jeu') return; if (document.pointerLockElement === toile) { tourne(e.movementX, e.movementY, .0023); return; }
  if (stick?.id === e.pointerId) { let dx = (e.clientX - stick.x) / 52, dy = (e.clientY - stick.y) / 52; const l = Math.hypot(dx, dy); if (l > 1) { dx /= l; dy /= l; } E.x = dx; E.y = -dy; E.court = l > 1.12; $('stick').classList.toggle('court', E.court); $('stick').firstElementChild.style.transform = `translate(${dx * 30}px,${dy * 30}px)`; return; }
  const d = doigts.get(e.pointerId); if (!d) return; const dx = e.clientX - d.x, dy = e.clientY - d.y; d.x = e.clientX; d.y = e.clientY; const c = [...doigts.values()]; if (c.length === 2) { const n = Math.hypot(c[0].x - c[1].x, c[0].y - c[1].y); reculV = clamp(reculV * ecartDoigts / Math.max(20, n), 2.2, 16); ecartDoigts = n; } else tourne(dx, dy, e.pointerType === 'mouse' ? .004 : .0062);
});
const lever = e => { if (stick?.id === e.pointerId) { stick = null; E.x = E.y = 0; E.court = false; $('stick').classList.remove('oui', 'court'); $('stick').firstElementChild.style.transform = ''; } doigts.delete(e.pointerId); }; toile.addEventListener('pointerup', lever); toile.addEventListener('pointercancel', lever);
toile.addEventListener('wheel', e => { reculV = clamp(reculV * Math.exp(e.deltaY * .0011), 2.2, 16); e.preventDefault(); }, { passive: false });
$('bSaut').addEventListener('pointerdown', e => { e.preventDefault(); E.saut = true; });
let verrouCourse = false; $('bCourse').addEventListener('click', () => { verrouCourse = !verrouCourse; $('bCourse').setAttribute('aria-pressed', verrouCourse); });
const couper = () => { Son.coupe = !Son.coupe; $('bSon').textContent = Son.coupe ? 'Son coupé' : 'Son'; $('bSon').setAttribute('aria-pressed', !Son.coupe); };
$('bSon').addEventListener('click', couper); $('bPhoto').addEventListener('click', () => { document.body.classList.add('photo'); }); $('retourP').addEventListener('click', () => document.body.classList.remove('photo'));
$('bPlein').addEventListener('click', () => { document.fullscreenElement ? document.exitFullscreen() : document.documentElement.requestFullscreen?.().catch(() => { }); });
const LIEUX = [[-150, 7, .62], [-19, 0, .05], [110, -7.4, .1]]; document.querySelectorAll('[data-lieu]').forEach(b => b.addEventListener('click', () => aller(+b.dataset.lieu)));
let voile = 1, voileV = 0, vers = null; function aller(i) { if (vers === null) { vers = i; voileV = 1; } }
function poser(x, z, c) { heros.pos.set(x, 0, z); heros.sol = sol(x, z, 60); heros.haut = 0; vY = 0; heros.cap = Math.PI / 2; heros.v = 0; lacet = Math.PI / 2 + c; tangage = .10; heros.maj(.016); heros.cape.poser(true); cible.copy(heros.pos); cible.y += 1.55; }

// ---- déplacement
let vY = 0, enAir = false, dernierMonde = -1; const vit = { x: 0, z: 0 };
function bouger(dt) {
  let x = (T.KeyD || T.ArrowRight ? 1 : 0) - (T.KeyA || T.ArrowLeft ? 1 : 0) + E.x, y = (T.KeyW || T.ArrowUp ? 1 : 0) - (T.KeyS || T.ArrowDown ? 1 : 0) + E.y, court = T.ShiftLeft || T.ShiftRight || E.court || verrouCourse;
  const g = navigator.getGamepads?.()[0]; if (g) { const z = v => Math.abs(v) < .16 ? 0 : v; x += z(g.axes[0]); y -= z(g.axes[1]); tourne(z(g.axes[2] || 0) * 900 * dt, z(g.axes[3] || 0) * 600 * dt, .003); if (g.buttons[0]?.pressed) E.saut = true; if (g.buttons[7]?.pressed || g.buttons[1]?.pressed) court = true; }
  const l = Math.min(1, Math.hypot(x, y)), p = heros.pos; let but = 0, cap = heros.cap; if (l > .08) { cap = lacet + Math.atan2(-x, y); but = l * (court ? 6.4 : 2.6); }
  const dc = ecart(heros.cap, cap); heros.pen = amorti(heros.pen, clamp(-dc * .12 * heros.v / 5, -.13, .13), 6, dt); if (!enAir) { heros.cap = tourner(heros.cap, cap, lerp(9, 6, heros.v / 6.4) * dt); heros.v = amorti(heros.v, but * lerp(1, .35, clamp(Math.abs(dc) / 2.6)), but > heros.v ? 4.5 : 7, dt); } if (heros.v < .02) heros.v = 0;
  if (E.saut && !enAir) { vY = 5.1; enAir = true; heros.saut = 0; } E.saut = false;
  if (heros.v > 0) { const d = heros.v * dt, a = Math.sin(heros.cap) * d, b = Math.cos(heros.cap) * d, y0 = heros.sol, pris = !libre(p.x, p.z, y0), va = (x, z) => pris ? libre(x, z, y0, p.x, p.z) : libre(x, z, y0); if (va(p.x + a, p.z + b)) { p.x += a; p.z += b; } else { let ok = 0; for (const s of [.5, -.5, 1.0, -1.0, 1.35, -1.35]) { const u = Math.sin(heros.cap + s) * d * Math.cos(s), w = Math.cos(heros.cap + s) * d * Math.cos(s); if (va(p.x + u, p.z + w)) { p.x += u; p.z += w; ok = 1; break; } } if (!ok) heros.v = amorti(heros.v, 0, 14, dt); } }
  const h = sol(p.x, p.z, heros.sol); heros.sol = amorti(heros.sol, h, 14, dt);
  if (enAir) { vY -= 13.5 * dt; heros.haut += vY * dt; heros.saut = clamp((5.1 - vY) / 10.2); if (heros.haut <= 0) { heros.haut = 0; enAir = false; heros.saut = -1; Son.pas(mondeDe(p.x, p.z) > .5 && !surPont(p.x, p.z), 1.6); } }
  heros.regV = l > .1 ? clamp(ecart(heros.cap, cap), -.9, .9) : clamp(ecart(heros.cap, lacet), -1, 1) * (Math.abs(ecart(heros.cap, lacet)) < 1.9 ? .8 : 0); heros.maj(dt); if (heros.pas && !enAir) Son.pas(mondeDe(p.x, p.z) > .5 && !surPont(p.x, p.z), lerp(.35, 1, heros.v / 6));
}
const mondeDe = (x, z) => lisse(-9, 9, x - faille(z));

// ---- caméra
const cible = new V3(), dirC = new V3(), but = new V3(), bouche = (x, y, z) => { if (solTerrain(x, z) > y - .35) return true; for (const m of MARCHES) if (x > m.x0 && x < m.x1 && z > m.z0 && z < m.z1) { const k = m.y(x); if (y < k + .25 && y > k - 1.2) return true; } for (const o of OBST) if (y > o.y0 && y < o.y1 + .2 && (o.r !== undefined ? o.r > 1 && (x - o.x) ** 2 + (z - o.z) ** 2 < (o.r * .9 + .25) ** 2 : x > o.x0 - .25 && x < o.x1 + .25 && z > o.z0 - .25 && z < o.z1 + .25)) return true; return false; };
function filmer(dt) {
  but.copy(heros.pos); but.y += lerp(1.62, 1.9, clamp((reculV - 4) / 8)); cible.x = amorti(cible.x, but.x, 14, dt); cible.y = amorti(cible.y, but.y, 9, dt); cible.z = amorti(cible.z, but.z, 14, dt);
  if (heros.v > 1 && horloge - dernierGeste > 1.6 && !document.pointerLockElement) lacet += clamp(ecart(lacet, heros.cap), -1, 1) * dt * .55 * (Math.abs(ecart(lacet, heros.cap)) < 2.2 ? 1 : 0);
  dirC.set(-Math.sin(lacet) * Math.cos(tangage), Math.sin(tangage), -Math.cos(lacet) * Math.cos(tangage)); let d = reculV; const ep = .42; for (let i = 1; i <= 22; i++) { const t = reculV * i / 22; if (t > .5 && bouche(cible.x + dirC.x * t, cible.y + dirC.y * t, cible.z + dirC.z * t)) { d = Math.max(.7, t - reculV / 22 - .12); break; } }
  recul = d < recul ? amorti(recul, d, 22, dt) : amorti(recul, d, 3.2, dt); const cx = Math.cos(lacet) * -ep, cz = -Math.sin(lacet) * -ep, k = clamp(recul / 3); cam.position.set(cible.x + dirC.x * recul + cx * k, cible.y + dirC.y * recul, cible.z + dirC.z * recul + cz * k); const m = solTerrain(cam.position.x, cam.position.z) + .3; if (cam.position.y < m && surPont(cam.position.x, cam.position.z) === false) cam.position.y = m; dirC.set(cible.x + cx * k, cible.y + .12, cible.z + cz * k); cam.lookAt(dirC);
  heros.g.visible = heros.cape.me.visible = recul > .95;
}
// Écran titre : la caméra glisse au-dessus de la faille, un monde de chaque côté.
function filmTitre(t) { const a = Math.sin(t * .045) * .5; cam.position.set(2 + Math.sin(t * .05) * 5, 17 + Math.sin(t * .07) * 1.5, 35 + Math.cos(t * .05) * 3); cam.lookAt(2 + a * 9, 6, -12); }

function entrer() { if (mode !== 'titre') return; Son.lancer(); voileV = 1; mode = 'ouvre'; $('titre').classList.remove('oui'); $('titre').inert = true; }
$('entrer').addEventListener('click', entrer);
let finTitre = 0; function annoncer(i) { if (i === dernierMonde) return; dernierMonde = i; const e = $('lieu'); e.classList.remove('oui'); const N = [['Obsidian Caldera', 'La Caldeira de braise'], ['La Fracture', 'Là où la lave rencontre la glace'], ['Frostbite Abyss', 'L’Abîme gelé']][i]; setTimeout(() => { e.firstElementChild.textContent = N[0]; e.lastElementChild.textContent = N[1]; e.classList.add('oui'); finTitre = horloge + 4.5; }, 350); }

// ---- boucle
let avant = 0, lent = 0, images = 0, pasFait = 0; function image_(ms) {
  requestAnimationFrame(image_); const brut = (ms - avant) / 1000; avant = ms; if (mode === 'charge' || test.has('fige')) return; pasDe(clamp(brut, .001, .2));
  // si la machine peine, on réduit la finesse plutôt que la fluidité
  if (document.hidden || brut > 4) { images = lent = 0; return; } images++; lent += brut; if (images >= 70 || lent > 2.4 && images > 2) { const m = lent / images; if (m > 1 / 36 && Q.echelle > .55 && horloge > .4) { Q.echelle = Math.max(.55, Q.echelle * clamp(Math.sqrt(1 / 45 / m), .6, .9)); if (Q.echelle < .82) Q.detail = false; pous.uH.value = taille() * .94; } images = lent = 0; }
}
function pasDe(dt) {
  horloge += dt; U.uT.value = horloge; if (mode === 'jeu') { const n = Math.ceil(dt / .04); for (let i = 0; i < n; i++) { bouger(dt / n); filmer(dt / n); } } else { filmTitre(horloge); heros.maj(Math.min(dt, .05)); }
  if (voile !== voileV) { voile = voile < voileV ? Math.min(voileV, voile + dt * 2.6) : Math.max(voileV, voile - dt * .9); if (voile === 1) { if (mode === 'ouvre') { mode = 'jeu'; document.body.classList.add('enJeu'); poser(...LIEUX[0]); dernierMonde = -1; } else if (vers !== null) { poser(...LIEUX[vers]); vers = null; } filmer(1); voileV = 0; } }
  const b = lisse(-26, 26, cam.position.x), p = heros.pos; F.uB.value = b; F.uVoile.value = voile; F.uExp.value = amorti(F.uExp.value, lerp(1.42, .70, b), 2.2, dt); Heros.neige.value = amorti(Heros.neige.value, p.x > 30 ? 1 : 0, p.x > 30 ? .06 : .3, dt);
  if (mode === 'jeu') { const x = p.x - faille(p.z); annoncer(x < -23 ? 0 : x > 21 ? 2 : 1); if (finTitre && horloge > finTitre) { $('lieu').classList.remove('oui'); finTitre = 0; } $('curseur').style.left = clamp((p.x + 170) / 350) * 100 + '%'; if (horloge > 1 && (heros.v > 2 || Math.hypot(p.x + 150, p.z - 7) > 6)) $('aide').classList.add('non'); Son.maj(mondeDe(p.x, p.z), clamp(1 - Math.min(Math.abs(p.x - riviere(p.z)), Math.abs(x)) / 40), horloge); }
  cam.updateMatrixWorld(); U.uCam.value.copy(cam.position); if (mode === 'jeu') ombreHeros(p); dessiner();
}

(async () => {
  try {
    const B = Promise.all(['mod/vorakh_m.bin', 'mod/epee_royale.bin', 'mod/gestes.bin'].map(lire)); pous = { uH: { value: 900 } };
    await etape('La vallée se soulève…', .1); creerTerrain(scene); await etape('On dresse les forteresses…', .3); batir(scene); await etape('Le givre et le basalte prennent…', .45); semerDecor(scene); creerLueurs(); creerFluide(scene); creerChutes(scene); await etape('Les montagnes se lèvent…', .6); creerHorizon(scene); creerCiel(scene); creerFumees(scene); creerFlammes(scene); pous = creerPoussieres(scene);
    const [c, e, g] = await B; heros = new Heros(scene, c, e, g); heros.solY = (x, z) => sol(x, z, heros.sol); await etape('Vorakh s’éveille…', .85); await Promise.all(attentes); poser(...LIEUX[0]); pous.uH.value = taille() * .94; ombreDecor(); addEventListener('resize', () => { pous.uH.value = taille() * .94; });
    if (rendu.extensions.has('KHR_parallel_shader_compile')) await rendu.compileAsync(scene, cam).catch(() => { }); 
    mode = 'titre'; filmTitre(0); if (!test.has('fige')) pasDe(.016); $('charge').classList.add('non'); $('titre').classList.add('oui'); voile = 1; voileV = 0; avant = performance.now(); requestAnimationFrame(image_);
    if (test.has('fige')) window.VUE = { pasDe, poser, heros, cam, scene, rendu, sol, libre, T, E, U, F, Q, dessiner, surChemin, taille, set mode(m) { mode = m; if (m === 'jeu') document.body.classList.add('enJeu'); $('titre').classList.toggle('oui', m === 'titre'); voile = voileV = 0; }, set lacet(v) { lacet = v; }, set tangage(v) { tangage = v; }, set recul(v) { reculV = recul = v; } };
  } catch (x) { console.error(x); $('etatC').textContent = 'Le monde n’a pas pu s’ouvrir : ' + (x.message || x) + '. Recharge la page.'; }
})();
toile.addEventListener('webglcontextlost', e => { e.preventDefault(); mode = 'charge'; $('charge').classList.remove('non'); $('etatC').textContent = 'L’affichage 3D s’est arrêté. Recharge la page.'; });
