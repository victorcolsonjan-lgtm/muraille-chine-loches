// Tableau de bord dessiné : objectif, boussole, radar, coque, armes, cible.
const cv = document.getElementById('hud'), g = cv.getContext('2d'); let W = 1, H = 1, K = 1;
const GL = '#a9d8ff', RO = '#ff3b30', F = (t, p = 400) => { g.font = `${p} ${t * K}px Saira,system-ui,sans-serif`; };
export function tailler(w, h, r) { W = w; H = h; K = Math.max(.82, Math.min(1.2, h / 620)); cv.width = w * r; cv.height = h * r; g.setTransform(r, 0, 0, r, 0, 0); }
export const vider = () => g.clearRect(0, 0, W, H);
const ligne = (...p) => { g.beginPath(); g.moveTo(p[0], p[1]); for (let i = 2; i < p.length; i += 2) g.lineTo(p[i], p[i + 1]); g.stroke(); };
const FORMES = { corbeau: [[0, -1, .1, -.3, .3, -.05, 1, .5, .45, .42, .3, .62, .1, .56, 0, .62]], faucon: [[0, -1, .08, -.2, .3, .1, .85, -.4, .7, .25, .3, .5, .12, .6, 0, .55]], titan: [[0, -.8, .2, -.75, .3, -.2, .55, 0, .68, -.5, .8, -.4, .8, .6, .5, .5, .2, .62, 0, .6]] };
export function dessiner(e) { // e : état rassemblé par jeu.js
  vider(); g.lineWidth = 1.2 * K; g.textBaseline = 'alphabetic'; g.shadowColor = 'rgba(0,0,0,.8)'; g.shadowBlur = 4; const m = Math.max(18, e.marge);
  // objectif
  g.textAlign = 'left'; g.fillStyle = GL; F(12.5, 600); g.fillText('OBJECTIF', m, 28 * K); g.strokeStyle = 'rgba(169,216,255,.4)'; ligne(m, 34 * K, m + 170 * K, 34 * K); g.fillStyle = '#fff'; F(15); g.strokeStyle = GL; g.beginPath(); g.arc(m + 6 * K, 48 * K, 5 * K, 0, 7); g.stroke(); g.fillText(e.objectif, m + 20 * K, 53 * K);
  for (let i = 0; i < 3; i++) { g.save(); g.translate(m + (8 + i * 20) * K, 73 * K); g.rotate(Math.PI / 4); g.fillStyle = '#ffc75a'; g.strokeStyle = 'rgba(255,199,90,.7)'; const s = 9 * K; i < e.etincelles ? g.fillRect(-s / 2, -s / 2, s, s) : g.strokeRect(-s / 2, -s / 2, s, s); g.restore(); }
  // boussole
  const L = Math.min(W * .32, 380), cx = W / 2, y = 34 * K; g.strokeStyle = 'rgba(220,238,255,.75)'; ligne(cx - L / 2, y, cx + L / 2, y); g.textAlign = 'center'; const px = L / 120;
  for (let d = Math.ceil((e.cap - 60) / 3) * 3; d <= e.cap + 60; d += 3) { const x = cx + (d - e.cap) * px, q = ((d % 360) + 360) % 360, gr = q % 15 === 0; ligne(x, y, x, y - (gr ? 9 : 4) * K); if (q % 90 === 0) { g.fillStyle = '#fff'; F(13, 600); g.fillText('NESO'[q / 90], x, y - 13 * K); } }
  for (const b of e.reperes) { const d = ((b.cap - e.cap + 540) % 360) - 180; if (Math.abs(d) < 60) { const x = cx + d * px; g.fillStyle = b.c; g.beginPath(); g.moveTo(x, y + 3 * K); g.lineTo(x - 5 * K, y + 11 * K); g.lineTo(x + 5 * K, y + 11 * K); g.fill(); } }
  // radar
  const R = 58 * K, rx = W - m - R, ry = R + 14; g.fillStyle = 'rgba(8,18,32,.45)'; g.strokeStyle = 'rgba(169,216,255,.75)'; g.beginPath(); g.arc(rx, ry, R, 0, 7); g.fill(); g.stroke(); g.strokeStyle = 'rgba(169,216,255,.22)'; for (const k of [.33, .66]) { g.beginPath(); g.arc(rx, ry, R * k, 0, 7); g.stroke(); } ligne(rx - R, ry, rx + R, ry); ligne(rx, ry - R, rx, ry + R);
  for (const p of e.radar) { let x = p.x, z = p.z; const l = Math.hypot(x, z); if (l > .95) { x *= .95 / l; z *= .95 / l; } g.fillStyle = p.c; const s = (p.s || 3.5) * K; g.beginPath(); g.moveTo(rx + x * R, ry + z * R - s); g.lineTo(rx + x * R - s, ry + z * R + s * .8); g.lineTo(rx + x * R + s, ry + z * R + s * .8); g.fill(); }
  g.fillStyle = '#fff'; g.beginPath(); g.moveTo(rx, ry - 7 * K); g.lineTo(rx - 5 * K, ry + 6 * K); g.lineTo(rx, ry + 3 * K); g.lineTo(rx + 5 * K, ry + 6 * K); g.fill();
  // coque et bouclier
  const T = e.tactile, sx = T ? W * .5 - (e.bouton ? 0 : 0) : m + 62 * K, sy = T ? H - 46 * K : H - 92 * K, s = (T ? 27 : 52) * K, vx = T && e.bouton ? -1e4 : sx;
  g.save(); g.translate(vx, sy); const bl = e.coque < .3; g.strokeStyle = bl ? RO : GL; g.fillStyle = bl ? 'rgba(255,59,48,.25)' : 'rgba(110,180,240,.22)'; const f = FORMES[e.forme][0]; g.beginPath(); for (let i = 0; i < f.length; i += 2) g.lineTo(f[i] * s, f[i + 1] * s); for (let i = f.length - 2; i >= 0; i -= 2) g.lineTo(-f[i] * s, f[i + 1] * s); g.closePath(); g.fill(); g.stroke();
  const barre = (x, v, c) => { const n = 12, h = s * 1.7; for (let i = 0; i < n; i++) { g.fillStyle = i / n < v ? c : 'rgba(169,216,255,.14)'; g.fillRect(x, s * .8 - (i + 1) * h / n, 6 * K, h / n - 2); } }; barre(-s * 1.25 - 8 * K, e.coque, bl ? RO : '#4be08a'); barre(s * 1.25 + 2 * K, e.bouclier, '#4aa8ff'); g.restore();
  if (!T) { // armes
    const w = 214 * K, h = 96 * K, x = W - m - w, y0 = H - 18 - h; g.fillStyle = 'rgba(8,16,28,.5)'; g.strokeStyle = 'rgba(169,216,255,.45)'; g.fillRect(x, y0, w, h); g.strokeRect(x, y0, w, h); [['Missiles', e.missiles], ['Canon laser', '∞'], ['Bouclier', Math.round(e.bouclier * 100) + '%']].forEach(([a, b], i) => { const y1 = y0 + (22 + i * 31) * K; g.fillStyle = '#fff'; F(14.5); g.textAlign = 'left'; g.fillText(a, x + 14 * K, y1); g.textAlign = 'right'; F(15, 600); g.fillText(b, x + w - 14 * K, y1); if (i) { g.strokeStyle = 'rgba(169,216,255,.2)'; ligne(x + 10 * K, y1 - 19 * K, x + w - 10 * K, y1 - 19 * K); } });
  }
  // repères dans l'espace
  g.textAlign = 'center';
  for (const p of e.lieux) { const c = p.rouge ? RO : p.but ? '#ffc75a' : 'rgba(200,225,255,.8)'; let { x, y } = p; const bx = 46 * K, by = 96 * K; if (p.derriere || x < bx || x > W - bx || y < by || y > H - by) { if (!p.but) continue; let dx = x - W / 2, dy = y - H / 2; if (p.derriere) { dx = -dx; dy = -dy; if (Math.abs(dx) + Math.abs(dy) < 1) dx = 1; } const k = Math.min((W / 2 - bx) / Math.abs(dx || .01), (H / 2 - by) / Math.abs(dy || .01)); x = W / 2 + dx * k; y = H / 2 + dy * k; g.save(); g.translate(x, y); g.rotate(Math.atan2(dy, dx)); g.fillStyle = c; g.beginPath(); g.moveTo(12 * K, 0); g.lineTo(-7 * K, -8 * K); g.lineTo(-3 * K, 0); g.lineTo(-7 * K, 8 * K); g.fill(); g.restore(); continue; }
    g.strokeStyle = g.fillStyle = c; const q = (p.but ? 8 : 5) * K; ligne(x, y - q, x + q, y, x, y + q, x - q, y, x, y - q); F(13, p.but ? 600 : 400); g.fillText(p.nom, x, y - q - 7 * K); F(12); g.fillText(p.dist, x, y + q + 14 * K); }
  if (e.cible) { const { x, y, q, vie, dist } = e.cible, b = q * .32; g.strokeStyle = RO; g.lineWidth = 2.2 * K; for (const [a, c] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) ligne(x + a * q, y + c * (q - b), x + a * q, y + c * q, x + a * (q - b), y + c * q); g.fillStyle = 'rgba(0,0,0,.5)'; g.fillRect(x - q, y - q - 9 * K, 2 * q, 3.5 * K); g.fillStyle = RO; g.fillRect(x - q, y - q - 9 * K, 2 * q * vie, 3.5 * K); g.fillStyle = '#ffd9d5'; F(12.5); g.fillText(dist, x, y + q + 15 * K); g.lineWidth = 1.2 * K; }
  if (e.viseur) { const { x, y } = e.viseur, c = e.touche > 0 ? '#fff' : e.dessus ? RO : 'rgba(220,240,255,.9)'; g.strokeStyle = c; const r = 11 * K; g.beginPath(); g.arc(x, y, r, 0, 7); g.stroke(); g.fillStyle = c; g.fillRect(x - 1, y - 1, 2, 2); if (e.touche > 0) for (const [a, b] of [[-1, -1], [1, 1], [-1, 1], [1, -1]]) ligne(x + a * 6 * K, y + b * 6 * K, x + a * 15 * K, y + b * 15 * K); }
  if (e.souris) { g.strokeStyle = 'rgba(220,240,255,.45)'; g.beginPath(); g.arc(e.souris.x, e.souris.y, 4, 0, 7); g.stroke(); }
  if (e.mal > 0) { const d = g.createRadialGradient(W / 2, H / 2, H * .42, W / 2, H / 2, W * .62); d.addColorStop(0, 'rgba(255,20,10,0)'); d.addColorStop(1, `rgba(255,20,10,${.55 * e.mal})`); g.fillStyle = d; g.fillRect(0, 0, W, H); }
  g.shadowBlur = 0;
}
