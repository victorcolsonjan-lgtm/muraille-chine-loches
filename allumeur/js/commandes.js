// Doigts, clavier, souris. Chaque doigt garde son rôle ; l'écran reste toujours en paysage.
export const cmd = { x: 0, y: 0, tir: false, turbo: false, missile: false, voyage: false, esquive: false, passer: false, rx: 0, ry: 0, tactile: matchMedia('(pointer:coarse)').matches };
export const options = { sens: 1, avion: false, miroir: false, sensChoisi: false };
let frontal = false; export const aFront = v => { frontal = v; }; // avion : manche vers le haut = le nez descend ; sensChoisi : le joueur a répondu à la question
const $ = i => document.getElementById(i), touches = {}, doigts = new Map(), souris = { x: 0, y: 0, actif: false, tir: false, droit: false };
export const debout = () => cmd.tactile && innerHeight > innerWidth;
export const taille = () => cmd.tactile ? [Math.max(innerWidth, innerHeight), Math.min(innerWidth, innerHeight)] : [innerWidth, innerHeight];
export function placer() { const [w, h] = taille(), s = $('scene').style; s.width = w + 'px'; s.height = h + 'px'; s.transform = debout() ? `translateX(${innerWidth}px) rotate(90deg)` : 'none'; }
const point = e => debout() ? [e.clientY, innerWidth - e.clientX] : [e.clientX, e.clientY];
let manche = null, enJeu = () => false;
export function brancher(actif) {
  enJeu = actif;
  const zone = $('manche'), bouton = $('pouce');
  zone.addEventListener('pointerdown', e => { if (manche !== null) return; manche = e.pointerId; zone.setPointerCapture(e.pointerId); const [x, y] = point(e); zone.o = [x, y]; const b = zone.getBoundingClientRect(); const [w, h] = taille(); $('socle').style.left = x + 'px'; $('socle').style.top = y + 'px'; $('socle').classList.add('vif'); });
  zone.addEventListener('pointermove', e => { if (e.pointerId !== manche) return; const [x, y] = point(e); let dx = x - zone.o[0], dy = y - zone.o[1]; const l = Math.hypot(dx, dy), m = 52; if (l > m) { const k = 1 - m / l; zone.o[0] += dx * k; zone.o[1] += dy * k; dx *= m / l; dy *= m / l; $('socle').style.left = zone.o[0] + 'px'; $('socle').style.top = zone.o[1] + 'px'; } bouton.style.transform = `translate(${dx}px,${dy}px)`; const k = Math.max(0, Math.min(1, (Math.min(l, m) / m - .06) / .94)), c = Math.pow(k, 1.25); cmd.x = l ? dx / Math.min(l, m) * c : 0; cmd.y = l ? -dy / Math.min(l, m) * c : 0; });
  const lache = e => { if (e.pointerId !== manche) return; manche = null; cmd.x = cmd.y = 0; bouton.style.transform = ''; $('socle').style.left = $('socle').style.top = ''; $('socle').classList.remove('vif'); };
  zone.addEventListener('pointerup', lache); zone.addEventListener('pointercancel', lache);
  // regard : glisser à droite de l'écran, ou depuis le bouton de tir
  const vues = new Map(), tourner = (el, f = 1) => { el.addEventListener('pointerdown', e => { vues.set(e.pointerId, point(e)); try { el.setPointerCapture(e.pointerId); } catch (x) { /* doigt déjà levé */ } }); el.addEventListener('pointermove', e => { const a = vues.get(e.pointerId); if (!a) return; const b = point(e); vues.set(e.pointerId, b); cmd.rx += (b[0] - a[0]) * .0062 * f; cmd.ry -= (b[1] - a[1]) * .0046 * f; }); const fin = e => vues.delete(e.pointerId); el.addEventListener('pointerup', fin); el.addEventListener('pointercancel', fin); };
  tourner($('regard')); tourner($('bTir'), .8);
  for (const [id, k, tenu] of [['bTir', 'tir', 1], ['bTurbo', 'turbo', 1], ['bMissile', 'missile', 0], ['bVoyage', 'voyage', 0], ['bEsquive', 'esquive', 0]]) { const b = $(id); b.addEventListener('pointerdown', e => { e.preventDefault(); e.stopPropagation(); try { b.setPointerCapture(e.pointerId); } catch (x) { /* doigt déjà levé */ } doigts.set(e.pointerId, k); b.classList.add('vif'); cmd[k] = true; }); const f = () => { b.classList.remove('vif'); if (tenu) cmd[k] = false; }; b.addEventListener('pointerup', f); b.addEventListener('pointercancel', f); }
  addEventListener('keydown', e => { if (!enJeu()) return; if (['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'Space'].includes(e.code)) e.preventDefault(); if (e.repeat) return; touches[e.code] = true; if (e.code === 'KeyE') cmd.missile = true; if (e.code === 'KeyG') cmd.cap2 = true; if (e.code === 'KeyV') cmd.epaule = true; if (e.code === 'KeyC') cmd.purge = true; if (e.code === 'KeyR') cmd.esquive = true; if (e.code === 'KeyF' || e.code === 'Enter') cmd.voyage = true; });
  addEventListener('keyup', e => { touches[e.code] = false; }); addEventListener('blur', () => { for (const k in touches) touches[k] = false; souris.tir = souris.droit = false; });
  const v = $('toile'); v.addEventListener('pointermove', e => { if (e.pointerType !== 'mouse') return; const [w, h] = taille(), m = Math.min(w, h) * .42; cmd.rx += (e.movementX || 0) * .003; cmd.ry -= (e.movementY || 0) * .0024; souris.bord = (e.clientX / w - .5) * 2; souris.x = Math.max(-1, Math.min(1, (e.clientX - w / 2) / m)); souris.y = Math.max(-1, Math.min(1, -(e.clientY - h / 2) / m)); souris.actif = true; });
  v.addEventListener('pointerdown', e => { if (e.pointerType !== 'mouse') return; if (e.button === 2) { souris.droit = true; if (!frontal) cmd.missile = true; } else souris.tir = true; }); v.addEventListener('mousedown', e => { if (e.button === 2) souris.droit = true; else if (e.button === 0 && !cmd.tactile) souris.tir = true; }); addEventListener('mouseup', e => { if (e.button === 2) souris.droit = false; else if (e.button === 0) souris.tir = false; }); addEventListener('pointerup', e => { if (e.pointerType === 'mouse') { souris.tir = false; souris.droit = false; } }); v.addEventListener('contextmenu', e => e.preventDefault());
  document.addEventListener('contextmenu', e => { if (cmd.tactile) e.preventDefault(); });
}
export function lire() { // -> [x, y, tir, turbo]
  const T = touches, kx = (T.ArrowRight || T.KeyD ? 1 : 0) - (T.ArrowLeft || T.KeyA || T.KeyQ ? 1 : 0), ky = (T.ArrowUp || T.KeyW || T.KeyZ ? 1 : 0) - (T.ArrowDown || T.KeyS ? 1 : 0); let x = cmd.x, y = cmd.y;
  if (!cmd.tactile) { if (kx || ky) { x = kx; y = ky; souris.actif = false; } else if (souris.actif) { const c = q => { const a = Math.max(0, Math.abs(q) - .08) / .92; return Math.sign(q) * a * a; }; x = c(souris.x); y = c(souris.y); } }
  return [x * options.sens * (options.miroir ? -1 : 1), y * options.sens * (options.avion ? -1 : 1), cmd.tir || souris.tir || !!T.Space, cmd.turbo || !!T.ShiftLeft || !!T.ShiftRight];
}
export function pied(dt) { // à pied : [x, y, tir, esquive, action, regard]
  const T = touches; let x = (T.ArrowRight || T.KeyD ? 1 : 0) - (T.ArrowLeft || T.KeyA || T.KeyQ ? 1 : 0) || cmd.x, y = (T.ArrowUp || T.KeyW || T.KeyZ ? 1 : 0) - (T.ArrowDown || T.KeyS ? 1 : 0) || cmd.y; if (!cmd.tactile && !document.pointerLockElement && Math.abs(souris.bord || 0) > .72) cmd.rx += Math.sign(souris.bord) * (Math.abs(souris.bord) - .72) * 9 * dt;
  const r = { x, y, tir: cmd.tir || souris.tir || !!T.Space, esquive: cmd.esquive, action: cmd.voyage || !frontal && cmd.missile, vise: frontal && (souris.droit || cmd.tactile && cmd.tir), cap1: frontal && cmd.missile, cap2: frontal && (cmd.cap2 || cmd.tactile && cmd.turbo && !cmd.t0), epaule: cmd.epaule, purge: cmd.purge, passer: cmd.passer, rx: cmd.rx * options.sens, ry: cmd.ry * options.sens }; cmd.t0 = cmd.turbo; cmd.cap2 = cmd.epaule = cmd.purge = false; cmd.esquive = cmd.voyage = cmd.missile = cmd.passer = false; cmd.rx = cmd.ry = 0; return r;
}
export const viseur = () => souris.actif && !cmd.tactile ? souris : null;
