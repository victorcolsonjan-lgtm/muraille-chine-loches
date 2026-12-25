// Doigts, clavier, souris. Chaque doigt garde son rôle ; l'écran reste toujours en paysage.
// petit coup dans la main quand le téléphone sait vibrer
export const vibrer = n => { if (cmd.tactile && navigator.vibrate) try { navigator.vibrate(n); } catch (e) { /* pas de vibreur */ } };
export const cmd = { frein: false, bas: false, ax: 0, ay: 0, x: 0, y: 0, tir: false, turbo: false, missile: false, voyage: false, esquive: false, passer: false, gaz: .5, rx: 0, ry: 0, tactile: matchMedia('(pointer:coarse)').matches };
export const options = { sens: 1, avion: false, miroir: false, aide: true, sensChoisi: false };
let frontal = false; export const aFront = v => { frontal = v; }; // avion : manche vers le haut = le nez descend ; sensChoisi : le joueur a répondu à la question
const $ = i => document.getElementById(i), touches = {}, doigts = new Map(), souris = { x: 0, y: 0, actif: false, tir: false, droit: false };
export const debout = () => cmd.tactile && innerHeight > innerWidth;
export const taille = () => cmd.tactile ? [Math.max(innerWidth, innerHeight), Math.min(innerWidth, innerHeight)] : [innerWidth, innerHeight];
export function placer() { const [w, h] = taille(), s = $('scene').style; s.width = w + 'px'; s.height = h + 'px'; s.transform = debout() ? `translateX(${innerWidth}px) rotate(90deg)` : 'none'; }
const point = e => debout() ? [e.clientY, innerWidth - e.clientX] : [e.clientX, e.clientY];
let enJeu = () => false;
// ---- les doigts. Un doigt = un rôle, du toucher au lever. Tout est suivi depuis la fenêtre : si un bouton disparaît ou si le téléphone coupe un geste, rien ne reste enfoncé
const BASE = 64, TENUS = { tir: 1, turbo: 1, frein: 1 }; let baton = null;
function manier(d, x, y) {
  let dx = x - d.ox, dy = y - d.oy; const l = Math.hypot(dx, dy) || 1, S = $('socle'); if (l > BASE) { const k = 1 - BASE / l; d.ox += dx * k; d.oy += dy * k; dx *= BASE / l; dy *= BASE / l; }
  const m = Math.min(l, BASE), k = Math.max(0, Math.min(1, (m / BASE - .1) / .75)), c = k * (.55 + .45 * k); cmd.x = dx / m * c || 0; cmd.y = -dy / m * c || 0; S.style.left = d.ox + 'px'; S.style.top = d.oy + 'px'; $('pouce').style.transform = `translate(${dx}px,${dy}px)`; S.style.setProperty('--a', Math.atan2(dy, dx) + 'rad'); const f = c > .98; if (f !== d.fond) { d.fond = f; S.classList.toggle('fond', f); if (f) vibrer(6); } }
function poserBaton(id, d, x, y) { baton = id; d.ox = x; d.oy = y; $('socle').classList.add('vif'); manier(d, x, y); }
function lacherBaton() { baton = null; cmd.x = cmd.y = 0; const S = $('socle'); $('pouce').style.transform = ''; S.style.left = S.style.top = ''; S.classList.remove('vif', 'fond'); }
function lever(id) {
  const d = doigts.get(id); if (!d) return; doigts.delete(id); if (id === baton) { lacherBaton(); for (const [i, o] of doigts) if (o.role === 'manche') { poserBaton(i, o, o.x, o.y); break; } }
  if (d.b && ![...doigts.values()].some(o => o.b === d.b)) { d.b.classList.remove('vif'); if (TENUS[d.role]) cmd[d.role] = false; if (d.role === 'esquive') cmd.bas = false; if (d.role === 'tir') { cmd.ax = cmd.ay = 0; d.b.style.setProperty('--dx', '0px'); d.b.style.setProperty('--dy', '0px'); } } }
export function toutLacher() { for (const id of [...doigts.keys()]) lever(id); lacherBaton(); cmd.tir = cmd.turbo = cmd.frein = cmd.bas = false; cmd.ax = cmd.ay = 0; for (const k in touches) touches[k] = false; souris.tir = souris.droit = false; }
export function brancher(actif) {
  enJeu = actif; const ROLES = [['bTir', 'tir'], ['bTurbo', 'turbo'], ['bFrein', 'frein'], ['bMissile', 'missile'], ['bVoyage', 'voyage'], ['bEsquive', 'esquive'], ['bArme', 'arme'], ['manche', 'manche'], ['regard', 'regard']];
  for (const [i, role] of ROLES) { const b = $(i); b.addEventListener('pointerdown', e => {
    e.preventDefault(); e.stopPropagation(); if (doigts.has(e.pointerId)) lever(e.pointerId); const [x, y] = point(e), d = { role, x, y, ox: x, oy: y, fond: false, b: role === 'manche' || role === 'regard' ? null : b }; doigts.set(e.pointerId, d);
    if (role === 'manche') { if (baton !== null) lacherBaton(); poserBaton(e.pointerId, d, x, y); vibrer(8); return; } if (role === 'regard') return;
    b.classList.add('vif'); vibrer(role === 'tir' ? 10 : 14); if (role === 'arme') cmd.arme = 1; else cmd[role] = true; if (role === 'esquive') cmd.bas = true; }); }
  addEventListener('pointermove', e => { let d = doigts.get(e.pointerId); if (!d) { // un doigt déjà posé à gauche reprend la main tout seul (retour d'un autre écran)
      if (e.pointerType !== 'touch' || baton !== null || $('tactile').hidden) return; const [x, y] = point(e), [w, h] = taille(); if (x > w * .46 || y < h * .3) return; d = { role: 'manche', x, y, b: null, fond: false }; doigts.set(e.pointerId, d); poserBaton(e.pointerId, d, x, y); return; } if (e.pointerType === 'mouse' && !e.buttons) { lever(e.pointerId); return; } const [x, y] = point(e), mx = x - d.x, my = y - d.y; d.x = x; d.y = y;
    if (e.pointerId === baton) manier(d, x, y); else if (d.role === 'regard') { cmd.rx += mx * .0062; cmd.ry -= my * .0046; }
    else if (d.role === 'tir') { cmd.rx += mx * .005; cmd.ry -= my * .0037; let dx = x - d.ox, dy = y - d.oy; const l = Math.hypot(dx, dy), m = 54; if (l > m) { dx *= m / l; dy *= m / l; } d.b.style.setProperty('--dx', dx * .5 + 'px'); d.b.style.setProperty('--dy', dy * .5 + 'px'); const k = l < 9 ? 0 : (Math.min(l, m) - 9) / (m - 9), c = k * (.35 + .65 * k); cmd.ax = l ? dx / Math.min(l, m) * c * .6 : 0; cmd.ay = l ? -dy / Math.min(l, m) * c * .6 : 0; } }, true);
  for (const n of ['pointerup', 'pointercancel']) addEventListener(n, e => lever(e.pointerId), true);
  // plus aucun doigt sur l'écran : tout est relâché, quoi qu'il arrive
  for (const n of ['touchend', 'touchcancel']) addEventListener(n, e => { if (!e.touches.length) for (const id of [...doigts.keys()]) lever(id); }, { capture: true, passive: true });
  // le téléphone ne doit ni défiler, ni zoomer, ni ouvrir la loupe pendant qu'on joue
  for (const n of ['touchstart', 'touchmove']) $('tactile').addEventListener(n, e => { if (e.cancelable) e.preventDefault(); }, { passive: false });
  document.addEventListener('visibilitychange', () => { if (document.hidden) toutLacher(); }); addEventListener('pagehide', toutLacher); addEventListener('orientationchange', toutLacher);
  $('toile').addEventListener('wheel', e => { e.preventDefault(); if (cmd.apied) { cmd.arme = Math.sign(e.deltaY); return; } cmd.gaz = Math.max(0, Math.min(1, Math.round((cmd.gaz - Math.sign(e.deltaY) * .1) * 10) / 10)); }, { passive: false });
  addEventListener('keydown', e => { if (!enJeu()) return; if (e.code === 'KeyX') cmd.gaz = cmd.gaz > .05 ? 0 : .5; if (e.code === 'Tab') { e.preventDefault(); cmd.arme = 1; } if (['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'Space'].includes(e.code)) e.preventDefault(); if (e.repeat) return; touches[e.code] = true; if (e.code === 'KeyE') cmd.missile = true; if (e.code === 'KeyG') cmd.cap2 = true; if (e.code === 'Digit1') cmd.arme = 'a'; if (e.code === 'Digit2') cmd.arme = 'b'; if (e.code === 'KeyV') cmd.epaule = true; if (e.code === 'KeyC') cmd.purge = true; if (e.code === 'KeyR') cmd.esquive = true; if (e.code === 'KeyF' || e.code === 'Enter') cmd.voyage = true; });
  addEventListener('keyup', e => { touches[e.code] = false; }); addEventListener('blur', toutLacher);
  const v = $('toile'); v.addEventListener('pointermove', e => { if (e.pointerType !== 'mouse') return; const [w, h] = taille(), m = Math.min(w, h) * .42; cmd.rx += (e.movementX || 0) * .003; cmd.ry -= (e.movementY || 0) * .0024; souris.bord = (e.clientX / w - .5) * 2; souris.x = Math.max(-1, Math.min(1, (e.clientX - w / 2) / m)); souris.y = Math.max(-1, Math.min(1, -(e.clientY - h / 2) / m)); souris.actif = true; });
  v.addEventListener('pointerdown', e => { if (e.pointerType !== 'mouse') return; if (e.button === 2) { souris.droit = true; if (!cmd.apied) cmd.missile = true; } else souris.tir = true; }); v.addEventListener('mousedown', e => { if (e.button === 2) souris.droit = true; else if (e.button === 0 && !cmd.tactile) souris.tir = true; }); addEventListener('mouseup', e => { if (e.button === 2) souris.droit = false; else if (e.button === 0) souris.tir = false; }); addEventListener('pointerup', e => { if (e.pointerType === 'mouse') { souris.tir = false; souris.droit = false; } }); v.addEventListener('contextmenu', e => e.preventDefault());
  document.addEventListener('contextmenu', e => { if (cmd.tactile) e.preventDefault(); });
}
export function lire() { // -> [x, y, tir, turbo]
  const T = touches, kx = (T.ArrowRight || T.KeyD ? 1 : 0) - (T.ArrowLeft || T.KeyA || T.KeyQ ? 1 : 0), ky = (T.ArrowUp || T.KeyW || T.KeyZ ? 1 : 0) - (T.ArrowDown || T.KeyS ? 1 : 0), b1 = v => Math.max(-1, Math.min(1, v)); let x = b1(cmd.x + cmd.ax), y = b1(cmd.y + cmd.ay);
  if (!cmd.tactile) { if (kx || ky) { x = kx; y = ky; souris.actif = false; } else if (souris.actif) { const c = q => { const a = Math.max(0, Math.abs(q) - .08) / .92; return Math.sign(q) * a * a; }; x = c(souris.x); y = c(souris.y); } }
  return [x * options.sens * (options.miroir ? -1 : 1), y * options.sens * (options.avion ? -1 : 1), cmd.tir || souris.tir || !!T.Space, cmd.turbo || !!T.ShiftLeft || !!T.ShiftRight];
}
export function pied(dt) { // à pied : [x, y, tir, esquive, action, regard]
  const T = touches; let x = (T.ArrowRight || T.KeyD ? 1 : 0) - (T.ArrowLeft || T.KeyA || T.KeyQ ? 1 : 0) || cmd.x, y = (T.ArrowUp || T.KeyW || T.KeyZ ? 1 : 0) - (T.ArrowDown || T.KeyS ? 1 : 0) || cmd.y; if (!cmd.tactile && !document.pointerLockElement && Math.abs(souris.bord || 0) > .72) cmd.rx += Math.sign(souris.bord) * (Math.abs(souris.bord) - .72) * 9 * dt;
  const r = { x, y, tir: cmd.tir || souris.tir || !!T.Space, esquive: cmd.esquive, bas: cmd.bas || !!T.KeyR || !!T.ControlLeft, action: cmd.voyage || !frontal && cmd.missile, vise: souris.droit, arme: cmd.arme || 0, cap1: frontal && cmd.missile, cap2: frontal && (cmd.cap2 || cmd.tactile && cmd.turbo && !cmd.t0), epaule: cmd.epaule, purge: cmd.purge, passer: cmd.passer, rx: cmd.rx * options.sens, ry: cmd.ry * options.sens }; cmd.t0 = cmd.turbo; cmd.cap2 = cmd.epaule = cmd.purge = false; cmd.arme = 0; cmd.esquive = cmd.voyage = cmd.missile = cmd.passer = false; cmd.rx = cmd.ry = 0; return r;
}
export const viseur = () => souris.actif && !cmd.tactile ? souris : null;
