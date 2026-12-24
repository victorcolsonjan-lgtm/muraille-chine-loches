// Le relief, relevé sur la carte peinte : côtes, fleuve gelé, montagnes, mines, Cicatrice, île de la Citadelle.
import { THREE, U, MONDE, X_, Z_, ECH, clamp, lerp, lisse, bruit, fbm, crete, alea, semer, image, matiere, TACTILE } from './base.js';
const P2 = L => L.map(([a, b, ...r]) => [X_(a), Z_(b), ...r]);
// ---- tracés, en pixels de la carte
const COTE = P2([[-900, -900], [560, -900], [575, 55], [552, 78], [545, 100], [572, 120], [608, 138], [648, 160], [700, 152], [768, 146], [812, 126], [842, 118], [848, 150], [842, 190], [838, 236], [862, 278], [892, 312], [925, 344], [975, 360], [1030, 366], [1085, 358], [1112, 330], [1150, 318], [1176, 348], [1205, 372], [1255, 384], [1330, 392], [2400, 420], [2400, 1700], [352, 1700], [350, 756], [345, 715], [322, 688], [300, 668], [262, 668], [236, 680], [196, 676], [166, 648], [154, 622], [166, 596], [194, 574], [198, 550], [178, 528], [146, 524], [118, 512], [106, 494], [126, 466], [140, 448], [118, 424], [84, 412], [40, 424], [-900, 430]]);
const FLEUVE = P2([[322, 262, 5], [296, 270, 12], [262, 284, 19], [236, 300, 10], [205, 318, 7], [180, 342, 6], [170, 364, 5], [160, 386, 5], [146, 412, 6], [134, 436, 9], [112, 462, 16]]);
const RUISSEAU = P2([[398, 588, 1.6], [388, 606, 1.8], [368, 618, 2.2], [350, 634, 2.6], [318, 656, 4], [296, 676, 6]]);
export const FAILLE = P2([[566, 96, 3], [582, 126, 5], [596, 156, 7], [612, 186, 9], [632, 218, 11], [650, 258, 15], [672, 300, 20], [702, 338, 25], [744, 372, 31], [792, 412, 37], [836, 452, 32], [868, 496, 24], [896, 546, 22], [930, 592, 21], [970, 640, 22], [1004, 690, 25], [1026, 740, 28], [1060, 860, 32]]);
const poly = P => (x, z) => { let d = 1e9, s = -1; for (let i = 0, j = P.length - 1; i < P.length; j = i++) { const [a, b] = P[i], [c, e] = P[j], ex = c - a, ez = e - b, wx = x - a, wz = z - b, t = clamp((wx * ex + wz * ez) / (ex * ex + ez * ez)), u = wx - ex * t, v = wz - ez * t; d = Math.min(d, u * u + v * v); if ((b > z) !== (e > z) && x < (c - a) * (z - b) / (e - b) + a) s = -s; } return s * Math.sqrt(d); };
// distance au bord d'un ruban dont la largeur varie ; rend aussi l'avancée le long
export const ruban = P => (x, z) => { let m = 1e9, T = 0; for (let i = 0; i < P.length - 1; i++) { const [a, b, r] = P[i], [c, e, q] = P[i + 1], dx = c - a, dz = e - b, t = clamp(((x - a) * dx + (z - b) * dz) / (dx * dx + dz * dz)), d = Math.hypot(x - a - dx * t, z - b - dz * t) - lerp(r, q, t); if (d < m) { m = d; T = i + t; } } return [m, T]; };
const dCote = poly(COTE), dFleuve = ruban(FLEUVE), dRu = ruban(RUISSEAU); export const dFaille = ruban(FAILLE);
const dNeige = poly(P2([[-900, -900], [575, -900], [556, 60], [545, 110], [520, 165], [474, 216], [428, 268], [372, 318], [300, 368], [222, 412], [160, 446], [120, 470], [-900, 480]])), dMine = poly(P2([[292, 430], [345, 372], [440, 345], [560, 356], [640, 425], [652, 540], [592, 640], [500, 650], [415, 612], [350, 572], [296, 510]])), dMorte = poly(P2([[655, 352], [712, 330], [830, 345], [900, 345], [1000, 340], [1120, 305], [1500, 300], [1500, 1100], [655, 1100], [640, 740], [612, 660], [650, 560], [656, 430]]));
// Lieux : centre et rayon, en mètres
const L_ = (px, py, r, h) => ({ x: X_(px), z: Z_(py), r, h });
export const CITADELLE = L_(1018, 215, 70, 28), PUITS = { ...L_(445, 472, 0, 16), a: 56, b: 43 }, PUITS2 = { ...L_(533, 582, 0, 16), a: 24, b: 19 }, LAGUNE = { ...L_(1207, 468, 0, 9), a: 33, b: 21 }, ANTRE = L_(775, 672, 17, 13), DONJON = L_(1197, 592, 21, 19), CERCLE = L_(182, 180, 24, 24), AUTEL = L_(1085, 540, 15, 15), GRAND_OS = L_(770, 555, 30, 12);
// Altitudes de base : [px, py, hauteur], fondues entre elles
const BASE = P2([[60, 100, 34], [182, 180, 24], [272, 235, 13], [365, 185, 25], [300, 330, 9], [130, 275, 24], [118, 335, 12], [70, 390, 8], [200, 380, 7], [440, 215, 15], [520, 180, 13], [500, 110, 13], [520, 265, 13], [610, 90, 4], [640, 180, 11], [190, 480, 9], [230, 600, 11], [345, 610, 9], [430, 690, 11], [330, 710, 4], [525, 690, 14], [440, 470, 16], [330, 520, 15], [560, 440, 17], [540, 580, 16], [720, 200, 12], [810, 165, 20], [770, 290, 13], [870, 330, 17], [700, 410, 13], [690, 520, 11], [775, 670, 13], [860, 660, 13], [700, 700, 13], [970, 390, 16], [1000, 480, 14], [1040, 440, 15], [1130, 340, 18], [1110, 470, 11], [1205, 465, 9], [1085, 540, 15], [1030, 600, 14], [1197, 592, 19], [1110, 660, 16], [1260, 690, 22], [930, 440, 14]]);
const base = (x, z) => { let s = 0, w = 0; for (const [a, b, h] of BASE) { const d = (x - a) ** 2 + (z - b) ** 2 + 120, k = 1 / (d * Math.sqrt(d)); s += h * k; w += k; } return s / w; };
// Montagnes : [px, py, hauteur, rayon]
const MONTS = P2([[60, 60, 95, 88], [150, 40, 80, 72], [215, 40, 105, 85], [300, 40, 120, 95], [365, 60, 88, 70], [425, 60, 84, 72], [478, 40, 52, 60], [235, 118, 34, 38], [40, 150, 62, 55], [62, 232, 56, 52], [30, 300, 38, 44], [318, 150, 30, 32], [130, 118, 34, 34],
  [440, 284, 92, 66], [388, 312, 48, 38], [350, 344, 44, 36], [498, 306, 58, 44], [545, 326, 44, 34], [584, 344, 60, 40], [622, 376, 50, 36], [318, 384, 42, 34], [282, 420, 42, 34], [262, 466, 34, 28], [270, 506, 28, 24], [636, 420, 44, 32], [648, 466, 44, 30], [640, 508, 36, 26], [612, 630, 40, 34], [585, 664, 34, 32], [628, 684, 34, 36], [560, 735, 26, 30], [648, 640, 26, 24], [645, 740, 34, 34],
  [1190, 404, 44, 34], [1236, 392, 66, 42], [1284, 404, 54, 40], [1318, 440, 60, 46], [1276, 446, 34, 24], [1326, 510, 56, 42], [1290, 560, 30, 26], [1330, 600, 60, 46], [1290, 660, 36, 32], [1330, 720, 60, 50], [1215, 726, 30, 34], [1150, 745, 24, 28], [1150, 398, 18, 20], [812, 152, 16, 26], [700, 756, 24, 32], [860, 752, 20, 28], [1108, 352, 12, 12]]);
// Pics de mer
const PICS = P2([[1240, 238, 40, 17], [1228, 258, 22, 11], [1255, 262, 18, 9], [1240, 306, 38, 17], [1262, 318, 26, 11], [1222, 326, 16, 9], [1182, 352, 24, 11], [1204, 364, 12, 7], [1200, 258, 10, 6], [860, 158, 14, 8], [876, 150, 10, 6], [112, 634, 18, 11], [1290, 200, 14, 8], [960, 78, 16, 9], [90, 560, 8, 6]]);
const elli = (P, x, z) => Math.hypot((x - P.x) / P.a, (z - P.z) / P.b);
export const enIle = (x, z) => Math.hypot(x - CITADELLE.x, z - CITADELLE.z);
const strates = (h, f, k) => { const u = h / f, i = Math.floor(u), r = u - i; return lerp(h, (i + lisse(.25, .95, r)) * f, k); };
export function climats(x, z) { const n = fbm(x * .012, z * .012, 3) * 22, N = lisse(-14, 14, dNeige(x, z) + n), M = (1 - N) * lisse(-12, 12, dMine(x, z) + n * .7), v = Math.max(lisse(1.25, .8, Math.hypot((x - X_(1190)) / 84, (z - Z_(452)) / 44) + n * .008), .65 * lisse(1.3, .7, Math.hypot((x - X_(1100)) / 36, (z - Z_(415)) / 22))), D = (1 - N - M) * Math.max(lisse(-16, 16, dMorte(x, z) + n) * (1 - v), lisse(100, 92, enIle(x, z))); return [N, Math.max(0, 1 - N - M - D), M, D]; }
export const glace = (x, z) => { const [d, t] = dFleuve(x, z); return d < 3 && t < 6.6 ? 1 : 0; };

export function relief(x, z, nu) {
  const n1 = fbm(x * .016, z * .016, 4), n2 = fbm(x * .055 + 9, z * .055, 3), r = crete(x * .017 + 3, z * .017, 5), r2 = crete(x * .05, z * .05 + 7, 3); let h = base(x, z) + n1 * 5 + n2 * 1.3;
  // montagnes : cônes froissés par des arêtes
  let m = 0, q = 0; for (const [a, b, H, R] of MONTS) { const dx = x - a, dz = z - b; if (Math.abs(dx) > R * 1.3 || Math.abs(dz) > R * 1.3) continue; const an = Math.atan2(dz, dx), d_ = Math.hypot(dx, dz) / R, t = d_ * (1 + .30 * bruit(Math.cos(an) * 1.9 + a, Math.sin(an) * 1.9 + b) + .16 * bruit(Math.cos(an) * 5 + a, Math.sin(an) * 5 + d_ * 1.5)) + n1 * .14 + n2 * .05; if (t < 1) { const k = 1 - t, v = H * (.42 * k * k * (3 - 2 * k) + .58 * k ** 1.7); q += v * v; m = Math.max(m, v); } } m = Math.sqrt(q) * .55 + m * .45; h += m * (.40 + .72 * r + .26 * r2) + lisse(4, 26, m) * (r2 - .5) * 9;
  // bord du monde
  const bo = Math.min(x - MONDE.x0, MONDE.x1 - x, z - MONDE.z0, MONDE.z1 - z); h += lisse(30, 6, bo + n1 * 8) * (16 + r * 26);
  // la Cicatrice est taillée en gradins sur ses lèvres
  const [f, ft] = dFaille(x, z), fe = f + n1 * 7 + n2 * 5; h = strates(h, 2.4, .55 * lisse(46, 10, f));
  // cotes : falaises au sud et à l'est, grèves au nord et au sud-ouest
  let dc = dCote(x, z) + n1 * 9 + n2 * 4; const pl = Math.max(lisse(60, 20, Math.hypot(x - X_(590), z - Z_(95)) - 30), lisse(40, 12, Math.hypot(x - X_(330), z - Z_(705)))), la = lerp(5, 34, pl), fond = -13 + n2 * 2;
  h = dc > la ? h : lerp(fond, h, pl > .02 ? lisse(-10 * pl - 3, la, dc) : lisse(-3, la, dc)); if (dc > 0 && dc < 26 && pl < .1) h = strates(h, 3.1, .6);
  for (const [a, b, H, R] of PICS) { const t = Math.hypot(x - a, z - b) / R + n2 * .3; if (t < 1.4) h = Math.max(h, -13 + (H + 13) * Math.max(0, 1 - t / 1.4) ** .62 * (.72 + .4 * r2)); }
  // l'île de la Citadelle : un socle plat, des parois en orgues
  const di = enIle(x, z), an = Math.atan2(z - CITADELLE.z, x - CITADELLE.x), bi = 84 + 5 * bruit(an * 2.5, 3) + 3 * bruit(an * 9, 8) + n2 * 4; if (di < 130) { const s = lisse(bi + 15, bi, di), v = lerp(-13, CITADELLE.h, s ** .55) + (di > 78 ? r2 * 4 * (1 - s) * s * 4 : 0); if (di < bi + 15) h = di < 78 ? CITADELLE.h : Math.max(h > 0 && dc > 3 ? h : -13, v); }
  // fleuve, lac gelé, ruisseau
  const [rf] = dFleuve(x, z); if (rf < 26 && dc > -4) { const w = rf + n2 * 2.4; h = lerp(Math.min(h, -1.6), lerp(Math.min(h, 2.2), h, lisse(4, 26, w)), lisse(-1.5, 3.2, w)); }
  const [ru] = dRu(x, z); if (ru < 16) { const w = ru + n2 * 1.2; h = lerp(Math.min(h, -.9), lerp(Math.min(h, 1.3), h, lisse(1.5, 16, w)), lisse(-.8, 1.8, w)); }
  // les deux puits de mine, en banquettes
  let e = elli(PUITS, x, z) + n2 * .05 + n1 * .04; if (e < 1.25) { h = lerp(PUITS.h + n2 * .5, h, lisse(1.0, 1.25, e)); if (e < 1) { h = lerp(h, 7, lisse(.96, .90, e)); h = lerp(h, -4, lisse(.71, .65, e)); h = lerp(h, -14 + n2, lisse(.45, .39, e)); } }
  e = elli(PUITS2, x, z) + n2 * .07; if (e < 1.35) { h = lerp(PUITS2.h + n2 * .4, h, lisse(1.0, 1.35, e)); h = lerp(h, 3 + n2 * .5, lisse(.98, .82, e)); }
  // la lagune de Nymeria
  e = elli(LAGUNE, x, z) + n2 * .08 + n1 * .06; if (e < 1.5) { h = lerp(LAGUNE.h - 6.4, h, lisse(1.0, 1.34, e)); h = lerp(h, -9, lisse(1.04, .82, e)); }
  // aires aplanies
  for (const A of [ANTRE, DONJON, CERCLE, AUTEL]) { const d = Math.hypot(x - A.x, z - A.z); if (d < A.r + 12) h = lerp(A.h + n2 * .15, h, lisse(A.r, A.r + 12, d + n2 * 3)); }
  h = lerp(Math.min(h, -44), h, lisse(-4.5, 1.6, fe)); if (fe > 0 && fe < 9) h -= (1 - fe / 9) * 1.1 * (r2 > .5 ? 1 : 0);
  if (nu) return h; const [d, y] = surChemin(x, z); if (d < 6) h = lerp(h, y, lisse(4.2, 0, d + n2 * .8)); return h;
}

// ---- Chemins beiges de la carte : largeur, points [px, py, hauteur imposée ?]. Le reste prend la pente du sol, adoucie.
const spirale = (P, a0, a1, y0, y1, k0, k1, n) => Array.from({ length: n + 1 }, (_, i) => { const t = i / n, a = lerp(a0, a1, t) * Math.PI / 180, k = lerp(k0, k1, t); return [672 + (P.x + Math.cos(a) * P.a * k) / ECH, 378 + (P.z + Math.sin(a) * P.b * k) / ECH, lerp(y0, y1, t)]; });
const TRACES = {
  nivharden: [2.6, [[205, 196], [240, 216], [272, 246], [306, 254], [326, 266], [336, 276], [362, 270], [402, 260], [440, 256], [476, 260], [520, 268], [556, 256], [584, 240], [606, 226], [612, 222, 11]]],
  tour1: [1.9, [[326, 266], [342, 238], [352, 214], [360, 200]]], fleuve: [2.3, [[336, 276], [318, 300], [270, 326], [228, 344], [206, 364], [188, 380], [181, 384, 5.2]]], ouest: [2.2, [[137, 386, 5.2], [120, 372], [112, 350], [124, 330], [140, 312], [132, 294]]], cercle2: [1.7, [[124, 330], [96, 290], [104, 240], [140, 206], [166, 192]]],
  cotier: [2.6, [[188, 380], [190, 420], [180, 460], [180, 496], [202, 526], [214, 560], [236, 590], [276, 598], [312, 588], [340, 578], [352, 592, 5.2]]], mines: [2.6, [[340, 578], [344, 556], [336, 534]]], sud: [2.6, [[376, 624, 5.2], [402, 636], [428, 652], [448, 684], [452, 722]]],
  carreau: [3.6, [[336, 534], [352, 552], [396, 562], [440, 560], [480, 566], [500, 548], [524, 526], [558, 490], [566, 452], [540, 418], [500, 400], [440, 392], [386, 402], [348, 428], [330, 470], [330, 510], [336, 534]]],
  rampe: [2.3, spirale(PUITS, 128, 350, 16, 7, .99, .82, 16)], rampe2: [2.3, spirale(PUITS, 350, 600, 7, -4, .82, .56, 18)], rampe3: [2.2, spirale(PUITS, 600, 790, -4, -14, .56, .28, 14)], rampe4: [1.8, spirale(PUITS2, 200, 420, 16, 3, 1.02, .42, 14)],
  passe: [2.4, [[558, 490], [594, 520], [628, 548], [660, 560], [690, 572]]], passe2: [2.2, [[452, 684], [500, 700], [548, 700], [590, 706], [640, 706], [690, 692], [740, 680]]],
  plaine: [2.6, [[652, 209, 11], [676, 208], [704, 212], [736, 222], [762, 240], [774, 264], [770, 290], [784, 312], [818, 324], [870, 332]]], cap: [2.0, [[736, 222], [758, 200], [760, 178], [790, 168]]], aqueduc: [2.4, [[736, 222], [780, 216], [820, 208], [846, 208, 20]]],
  montee: [3.0, [[870, 332], [888, 324], [904, 316, 18]]], corde1: [2.0, [[870, 332], [842, 340], [816, 350, 14.4]]], ouest1: [2.0, [[700, 396, 13.4], [690, 420], [694, 470], [700, 510], [712, 540], [706, 580], [718, 620], [744, 650], [775, 668]]],
  est: [2.6, [[870, 332], [900, 352], [936, 364], [960, 380], [972, 400], [970, 424], [990, 444], [1030, 458], [1070, 462], [1106, 474], [1126, 500], [1134, 524], [1128, 552], [1108, 578], [1080, 586], [1048, 584], [1030, 588, 14]]], corde2: [2.0, [[990, 444], [966, 458], [946, 468, 14]]], corde2b: [2.0, [[840, 516, 12.4], [826, 536], [838, 572], [830, 606], [806, 636], [775, 668]]],
  autel: [2.0, [[1134, 524], [1112, 534], [1096, 540]]], nymeria: [2.4, [[1134, 524], [1152, 518], [1154, 494], [1158, 470], [1162, 468, 9]]], nymeriaE: [2.4, [[1252, 468, 9], [1262, 480], [1256, 520], [1236, 556], [1214, 574]]], donjon: [2.4, [[1108, 578], [1126, 600], [1156, 614], [1180, 610], [1197, 600]]],
  corde3: [2.0, [[920, 636, 13.4], [894, 646], [866, 656], [830, 664], [775, 668]]], sudest: [2.4, [[1132, 324, 18], [1140, 348], [1112, 384], [1060, 396], [1010, 400], [972, 400]]], foret: [1.6, [[476, 260], [498, 240], [500, 216], [486, 190], [500, 150], [520, 120], [552, 104]]], sudmort: [2.0, [[1080, 586], [1086, 630], [1110, 660], [1160, 680], [1190, 650], [1197, 610]]],
};
let SEG = []; export const CHEMINS = [];
export function surChemin(x, z) { let m = 1e9, y = 0, wi = 1; for (const [w, a, b, cx, cz, R] of SEG) { if (Math.abs(x - cx) > R || Math.abs(z - cz) > R) continue; const dx = b[0] - a[0], dz = b[2] - a[2], t = clamp(((x - a[0]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz)), e = Math.hypot(x - a[0] - dx * t, z - a[2] - dz * t) - w; if (e < m) { m = e; y = lerp(a[1], b[1], t); wi = w; } } return [m, y, wi]; }
function tracer() {
  for (const n in TRACES) { const [w, L] = TRACES[n], P = [], sp = /rampe/.test(n); for (let i = 0; i < L.length - 1; i++) { const g = k => L[clamp(k, 0, L.length - 1)], [a, b, c, d] = [g(i - 1), g(i), g(i + 1), g(i + 2)], m = sp ? 1 : Math.max(1, Math.round(Math.hypot(c[0] - b[0], c[1] - b[1]) * ECH / 6)); for (let k = 0; k < m; k++) { const t = k / m, f = j => .5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t * t * t); P.push([X_(f(0)), k ? null : b[2] ?? null, Z_(f(1))]); } } const z = L.at(-1); P.push([X_(z[0]), z[2] ?? null, Z_(z[1])]);
    const fixe = P.map(p => p[1] !== null); for (const p of P) p[1] ??= Math.max(1.2, relief(p[0], p[2], 1)); for (let k = 0; k < 14; k++) for (let i = 0; i < P.length; i++) if (!fixe[i]) P[i][1] = (P[Math.max(0, i - 1)][1] + P[i][1] * 2 + P[Math.min(P.length - 1, i + 1)][1]) / 4; CHEMINS.push([w, P, n]); }
  // carrefours : les départs se posent à la hauteur du chemin qu'ils rejoignent
  for (const [, P, n] of CHEMINS) for (const [i, s] of [[0, 1], [P.length - 1, -1]]) { let b = 1e9, y = 0; for (const [, Q, m] of CHEMINS) if (m !== n) for (const q of Q) { const d = Math.hypot(q[0] - P[i][0], q[2] - P[i][2]); if (d < b) { b = d; y = q[1]; } } if (b < 5) { const k = y - P[i][1]; for (let j = 0; j < 7; j++) { const p = P[i + s * j]; if (p && !/rampe/.test(n)) p[1] += k * (1 - j / 7) * .999; } } }
  SEG = []; for (const [w, P] of CHEMINS) for (let i = 0; i < P.length - 1; i++) { const a = P[i], b = P[i + 1]; SEG.push([w, a, b, (a[0] + b[0]) / 2, (a[2] + b[2]) / 2, Math.hypot(a[0] - b[0], a[2] - b[2]) / 2 + w + 12]); }
}
// ---- Ponts : segment, demi-largeur, hauteur le long du tablier.
const T_ = (a, b, c, d, l, y, o) => { const ax = X_(a), az = Z_(b), bx = X_(c), bz = Z_(d), dx = bx - ax, dz = bz - az, L = Math.hypot(dx, dz); return { ax, az, bx, bz, l, ux: dx / L, uz: dz / L, L, y: typeof y === 'function' ? y : () => y, ...o }; }, corde = (a, b, f) => t => lerp(a, b, t) - f * 4 * t * (1 - t);
export const PONTS = {
  nord: T_(608, 224, 656, 207, 2.7, t => 11.05 + 1.5 * Math.sin(t * Math.PI)), corde1: T_(698, 394, 818, 349, 1.5, corde(13.4, 14.4, 4.2), { corde: 1 }), corde2: T_(838, 518, 948, 467, 1.5, corde(12.4, 14, 3.6), { corde: 1 }), corde3: T_(918, 637, 1033, 587, 1.5, corde(13.4, 14, 3.6), { corde: 1 }),
  fleuve: T_(183, 383, 135, 387, 1.9, t => 5.2 + .7 * Math.sin(t * Math.PI), { bois: 1 }), gue: T_(350, 590, 378, 626, 1.7, t => 5.2 + .3 * Math.sin(t * Math.PI), { bois: 1 }), aqueduc: T_(843, 208, 932, 211, 2.6, t => lerp(20, 28.05, lisse(0, 1, t))), porteSO: T_(900, 318, 956, 277, 3.2, t => lerp(18, 28.05, t)), porteSE: T_(1136, 326, 1080, 277, 3.2, t => lerp(18, 28.05, t)),
  digue: T_(1158, 468, 1256, 468, 4.2, 9.03), echafaud: T_(343, 424, 402, 452, 2.0, 16.05, { bois: 1 }),
};
export const surPont = (P, x, z, m = 0) => { const a = x - P.ax, b = z - P.az, s = a * P.ux + b * P.uz; return s > -m && s < P.L + m && Math.abs(-a * P.uz + b * P.ux) < P.l - m ? clamp(s / P.L) : -1; };
export const T = {}; // grille des hauteurs
export function solTerrain(x, z) { const u = clamp((x - MONDE.x0) / T.p, 0, T.nx - 1.001), v = clamp((z - MONDE.z0) / T.p, 0, T.nz - 1.001), i = u | 0, j = v | 0, f = u - i, g = v - j, h = T.h, k = j * T.nx + i; return lerp(lerp(h[k], h[k + 1], f), lerp(h[k + T.nx], h[k + T.nx + 1], f), g); }
function flou(src, nx, nz, r) { // flou en deux passes, deux fois, pour une cloche douce
  let a = src.slice(), b = new Float32Array(a.length);
  for (let q = 0; q < 2; q++) {
    for (let j = 0; j < nz; j++) { let s = 0; for (let i = -r; i <= r; i++) s += a[j * nx + clamp(i, 0, nx - 1)]; for (let i = 0; i < nx; i++) { b[j * nx + i] = s / (2 * r + 1); s += a[j * nx + Math.min(nx - 1, i + r + 1)] - a[j * nx + Math.max(0, i - r)]; } }
    for (let i = 0; i < nx; i++) { let s = 0; for (let j = -r; j <= r; j++) s += b[clamp(j, 0, nz - 1) * nx + i]; for (let j = 0; j < nz; j++) { a[j * nx + i] = s / (2 * r + 1); s += b[Math.min(nz - 1, j + r + 1) * nx + i] - b[Math.max(0, j - r) * nx + i]; } }
  }
  return a;
}

export const FS_ROCHE = `
varying vec3 vP,vN;varying vec4 vD;uniform sampler2D tR,tRn,tGr,tGn,tDa,tDn,tHe,tHn;uniform float uLoin;
vec3 t3(sampler2D t,vec3 p,vec3 w){return texture2D(t,p.zy).rgb*w.x+texture2D(t,p.xz).rgb*w.y+texture2D(t,p.xy).rgb*w.z;}
vec3 n3(sampler2D t,vec3 p,vec3 w,vec2 m){return pente(nrm(texture2D(t,p.zy),m),nrm(texture2D(t,p.xz),m),nrm(texture2D(t,p.xy),m),w);}
void main(){coupe(vP);vec3 N=normalize(vN),V=normalize(uCam-vP);float di=length(uCam-vP);vec3 B=uLoin>.5?bio(vP):bioN(vP);float mo=morte(B),b=monde(vP);
float q=texture2D(tF,vP.xz*.021+vP.y*.007).b,q2=texture2D(tF,vP.xz*.11+vP.y*.05).b,q3=texture2D(tF,vec2(vP.x+vP.z,vP.y)*.034).b;
vec3 w=pow(abs(N),vec3(5.));w/=w.x+w.y+w.z;float da=vD.y*(1.-uLoin),pv=vD.z*(1.-uLoin),plat=smoothstep(.70,.86,N.y);
float chem=smoothstep(.34,.60,da+(q2-.5)*.7+(q-.5)*.3)*smoothstep(.45,.7,N.y),pav=smoothstep(.35,.6,pv+(q2-.5)*.5)*smoothstep(.6,.85,N.y);
vec3 pX=vP;if(uLoin<.5){if(pav>.5)pX=creuser(tDa,vP,N,V,.21,.085,di,1.);else if(B.y*plat<.5&&B.x*plat<.5)pX=creuser(tR,vP,N,V,.13,.18,di,1.);}
// roche mère : deux échelles d'une pierre photographiée
float e=mix(.13,.02,uLoin);vec2 m=vec2(.51,.498),h=vec2(.5);vec3 r1=t3(tR,pX*e,w),r2=t3(tR,vP*e*.19+.37,w);float lr=dot(r1,vec3(.34));vec3 g=n3(tRn,pX*e,w,m)+n3(tRn,vP*e*.19+.37,w,m)*1.3;
vec3 al=mix(vec3(dot(r1*r1,vec3(.34))),r1*r1,.35)*(.45+1.5*r2.r);vec3 te=vec3(.70,.78,.84)*B.x+vec3(.74,.72,.62)*B.y+vec3(.76,.70,.62)*B.z+vec3(.60,.555,.55)*mo;al*=te*1.12;
// bancs et coulures sur les parois
{float mu=1.-w.y,va=textureLod(tF,vec2((vP.x+vP.z)*.0075,vP.y*.0026),2.5).b*.6+textureLod(tF,vec2((vP.x-vP.z)*.021,vP.y*.005+.2),2.5).b*.4;al*=mix(1.,mix(1.14,.56,smoothstep(.46,.60,va)),mu);vec3 gs=vec3(pX.x,pX.y+sin(vP.x*.05+vP.z*.037)*1.6,pX.z)*mix(.05,.012,uLoin);vec3 gr=texture2D(tGr,gs.zy).rgb*w.x+texture2D(tGr,gs.xy).rgb*w.z;float k=mu*(B.z*.75+mo*.50);gr=mix(vec3(dot(gr,vec3(.34))),gr,.20+.16*B.z);al=mix(al,gr*gr*mix(vec3(.60,.585,.60),vec3(.80,.74,.66),B.z)*(.35+1.3*r2.r),k);g=mix(g,g*.5+pente(nrm(texture2D(tGn,gs.zy),h),vec3(0.),nrm(texture2D(tGn,gs.xy),h),w)*1.1,k);}
float ro=.80-.2*lr,ao=vD.x;
// terre battue des mines, poussière sombre de la Cicatrice
{vec3 so=texture2D(tR,pX.xz*.17+.2).rgb;float t=plat*(B.z*.9+mo*.5)*smoothstep(.35,.62,q*.6+q2*.4+.05);al=mix(al,mix(vec3(.13,.115,.11),vec3(.245,.175,.115),B.z/(B.z+mo+.001))*(.72+.95*so.r),t);}
// herbe : touffes photographiées à deux échelles, terre à nu par plaques
float he=B.y*smoothstep(.60,.80,N.y+(lr-.3)*.4+(q2-.5)*.25)*smoothstep(.33,.45,q*.5+q2*.3+.12);if(he>.01){vec3 a=texture2D(tHe,vP.xz*.36).rgb,c=texture2D(tHe,vP.zx*.083+.3).rgb;vec3 v=a*a*(.35+1.5*c.g);v*=mix(vec3(.92,.86,.70),vec3(.66,.76,.60),smoothstep(.35,.65,q));vec3 nn=nrm(texture2D(tHn,vP.xz*.36),h);al=mix(al,v*1.5,he);g=mix(g,vec3(nn.x,0.,-nn.y)*.9,he);ro=mix(ro,.88,he);}
// chemin beige, tassé, bordé de cailloux
if(chem>.01){vec3 c=texture2D(tR,pX.xz*.23).rgb,d=texture2D(tR,vP.zx*.61+.4).rgb;vec3 v=mix(vec3(.31,.25,.175),vec3(.40,.345,.265),q2)*(.40+1.1*c.r+.6*d.g);v=mix(v,vec3(.50,.49,.47)*(.5+c.r),B.x*.75);v=mix(v,vec3(.20,.175,.16)*(.5+1.5*c.r),mo*.55);vec3 nn=nrm(texture2D(tRn,pX.xz*.23),m);al=mix(al,v,chem*.94);g=mix(g,vec3(nn.x,0.,-nn.y)*.8,chem);ro=mix(ro,.9,chem);}
// dallages
if(pav>.01){vec2 u=pX.xz*.21;vec4 dc=texture2D(tDa,u);vec3 dn=nrm(texture2D(tDn,u),h);float jo=smoothstep(.30,.55,dc.a);al=mix(al,dc.rgb*dc.rgb*vec3(.62,.61,.62)*(.35+.65*jo),pav);g=mix(g,vec3(dn.x,0.,-dn.y)*.9,pav);ro=mix(ro,.55+.3*q2,pav);}
// neige : elle tient sur ce qui est plat, coule dans les couloirs, laisse percer la pierre
float alt=smoothstep(34.,54.,vP.y+(q-.5)*24.)*smoothstep(150.,60.,vP.z)*smoothstep(330.,250.,vP.x),sn=max(B.x,alt*.95),nt=smoothstep(.60,.80,N.y+(q3-.5)*.42*(1.-w.y*w.y)+(q-.5)*.18+(lr-.3)*-.45+(q2-.5)*.18+sn*.05)*smoothstep(.35,.65,sn+(q2-.5)*.4);nt*=1.-chem*.72;nt*=1.-pav*smoothstep(.44,.56,q2)*.8;
if(nt>.01){float gr=texture2D(tF,vP.xz*.55).b,du=texture2D(tF,vP.xz*vec2(.05,.13)).b;al=mix(al,vec3(.50,.56,.635)*(.84+.16*gr)*(.84+.22*du),nt);g=mix(g,vec3(texture2D(tF,vP.xz*.31+.1).b-.5,0.,gr-.5)*.32,nt);ro=mix(ro,.62,nt);ao=mix(ao,1.,nt*.4);}
vec3 n=normalize(N+g*mix(1.,.6,uLoin));float s=smoothstep(2.6,.1,vP.y+(q2-.5)*2.)*step(-16.,vP.y)*(1.-B.x);al*=1.-.5*s;ro=mix(ro,.3,s);
vec3 c=eclairer(vP,n,V,al,clamp(ro,.05,.95),0.,ao,b,0.);
if(nt>.3&&di<30.){vec3 k=floor(vP*38.);float z=fract(sin(dot(k,vec3(12.98,78.23,37.71)))*43758.5);c+=vec3(1.1,1.3,1.6)*step(.9965,z)*smoothstep(30.,4.,di)*nt*pow(max(0.,dot(reflect(-V,normalize(n+(fract(z*vec3(71.,113.,191.))-.5)*.7)),uSB)),6.)*2.5;}
// braise dans les fentes, au bord du gouffre et sur les parois profondes
if(uLoin<.5){float vi=violet(vP.z),pr=mo*smoothstep(4.,-26.,vP.y)*(1.-w.y),v=vD.w*mo*(1.-chem*.6);vec3 f=t3(tF,vP*vec3(.030,.017,.030),w);float l=smoothstep(.52,.93,f.g)*(pr*1.1+v*smoothstep(.47,.60,q)*1.0);l*=.75+.25*sin(uT*1.1+q2*18.);c+=mix(chaud(clamp(l,0.,1.1)),vec3(1.5,.35,3.2)*l,vi)*.95;}
gl_FragColor=vec4(brume(c,vP,mix(1.,.80,uLoin)),1.);}`;
export const VS_SOL = `attribute vec4 aD;varying vec3 vP,vN;varying vec4 vD;void main(){vP=position;vN=normal;vD=aD;gl_Position=projectionMatrix*viewMatrix*vec4(position,1.);}`;
export const texRoche = () => ({ tR: { value: image('roche') }, tRn: { value: image('roche_n') }, tGr: { value: image('gres') }, tGn: { value: image('gres_n') }, tDa: { value: image('dalles') }, tDn: { value: image('dalles_n') }, tHe: { value: image('herbe') }, tHn: { value: image('herbe_n') } });

export function preparer() {
  tracer(); const p = T.p = TACTILE ? 2 : 1.25, nx = T.nx = Math.round(MONDE.L / p) + 1, nz = T.nz = Math.round(MONDE.H / p) + 1, h = T.h = new Float32Array(nx * nz); for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) h[j * nx + i] = relief(MONDE.x0 + i * p, MONDE.z0 + j * p);
}
const pave = (x, z) => Math.max(lisse(76, 70, enIle(x, z)), lisse(DONJON.r - 2, DONJON.r - 8, Math.hypot(x - DONJON.x, z - DONJON.z)), .62 * lisse(26, 14, Math.hypot(x - CERCLE.x, z - CERCLE.z)), .55 * lisse(13, 6, Math.hypot(x - AUTEL.x, z - AUTEL.z)));
const braise = (x, z) => Math.max(lisse(34, 4, dFaille(x, z)[0]), .9 * lisse(40, 18, Math.hypot(x - ANTRE.x, z - ANTRE.z)), .8 * lisse(44, 20, Math.hypot(x - DONJON.x, z - DONJON.z)));
const LOTS = []; export function majTerrain(p) { for (const q of LOTS) { const d = Math.max(0, Math.hypot(p.x - q.X, p.z - q.Z) - q.r); let k = 0; q.L.forEach(([, D], i) => { if (d >= D) k = i; }); q.L.forEach(([m], i) => { m.visible = i === k; }); } }
export function presEau(x, z) { for (let r = 0; r < 60; r += 18) for (let i = 0; i < 8; i++) { const a = i * .785, X = x + Math.cos(a) * r, Z = z + Math.sin(a) * r, h = solTerrain(X, Z); if (h < -.3 && dFaille(X, Z)[0] > 4 && h > -16) return true; } return false; }
export function creerTerrain(scene) {
  const { p, nx, nz, h } = T, f1 = flou(h, nx, nz, Math.max(1, Math.round(2.4 / p))), f2 = flou(h, nx, nz, Math.round(9 / p)), P = new Float32Array(nx * nz * 3), N = new Float32Array(nx * nz * 3), D = new Uint8Array(nx * nz * 4);
  for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) { const k = j * nx + i, x = MONDE.x0 + i * p, z = MONDE.z0 + j * p, y = h[k], dx = (h[j * nx + Math.min(nx - 1, i + 1)] - h[j * nx + Math.max(0, i - 1)]) / (2 * p), dz = (h[Math.min(nz - 1, j + 1) * nx + i] - h[Math.max(0, j - 1) * nx + i]) / (2 * p), pe = lisse(.9, 2.2, Math.hypot(dx, dz)), [d] = surChemin(x, z);
    const am = lisse(1.2, 2.8, Math.hypot(dx, dz)) * 1.5 * lisse(-1, 3, d), o = am * bruit(y * .42 + x * .03, (x + z) * .06 + 3), q = am * bruit(y * .42 + 40, (x - z) * .06); P[k * 3] = x + o; P[k * 3 + 1] = y; P[k * 3 + 2] = z + q;
    D[k * 4] = 255 * clamp(1 - (f1[k] - y) * .13 - (f2[k] - y) * .024, .16, 1); D[k * 4 + 1] = 255 * lisse(1.0, -1.7, d); D[k * 4 + 2] = 255 * pave(x, z); D[k * 4 + 3] = 255 * braise(x, z); }
  for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) { const k = j * nx + i, a = (j * nx + Math.max(0, i - 1)) * 3, b = (j * nx + Math.min(nx - 1, i + 1)) * 3, c = (Math.max(0, j - 1) * nx + i) * 3, d = (Math.min(nz - 1, j + 1) * nx + i) * 3; const ux = P[b] - P[a], uy = P[b + 1] - P[a + 1], uz = P[b + 2] - P[a + 2], vx = P[d] - P[c], vy = P[d + 1] - P[c + 1], vz = P[d + 2] - P[c + 2]; let x = vy * uz - vz * uy, y = vz * ux - vx * uz, z = vx * uy - vy * ux; if (y < .02) y = .02; const l = Math.hypot(x, y, z) || 1; N[k * 3] = x / l; N[k * 3 + 1] = y / l; N[k * 3 + 2] = z / l; }
  const aP = new THREE.BufferAttribute(P, 3), aN = new THREE.BufferAttribute(N, 3), aD = new THREE.BufferAttribute(D, 4, true), M = matiere(VS_SOL, FS_ROCHE, { ...texRoche(), uLoin: { value: 0 } }), CX = Math.floor((nx - 1) / 40), CZ = Math.floor((nz - 1) / 40), G = new THREE.Group();
  // Morceaux de 40 cases, en trois finesses ; les bords restent fins pour que rien ne se fende.
  const maille = (i0, j0, i1, j1, s) => { const I = []; const v = (i, j) => j * nx + i; for (let j = j0; j < j1; j += s) for (let i = i0; i < i1; i += s) { const e = Math.min(i + s, i1), f = Math.min(j + s, j1); if (s > 1 && (i === i0 || j === j0 || e === i1 || f === j1)) { const B = []; for (let k = i; k < e; k += j === j0 ? 1 : s) B.push(v(k, j)); for (let k = j; k < f; k += e === i1 ? 1 : s) B.push(v(e, k)); for (let k = e; k > i; k -= f === j1 ? 1 : s) B.push(v(k, f)); for (let k = f; k > j; k -= i === i0 ? 1 : s) B.push(v(i, k)); const c = v((i + e) >> 1, (j + f) >> 1); for (let k = 0; k < B.length; k++) I.push(c, B[(k + 1) % B.length], B[k]); } else { const a = v(i, j), b = v(e, j), d = v(i, f), g = v(e, f); if (Math.abs(h[a] - h[g]) < Math.abs(h[b] - h[d])) I.push(a, d, g, a, g, b); else I.push(a, d, b, b, d, g); } } return I; };
  for (let c = 0; c < CX; c++) for (let l = 0; l < CZ; l++) { const i0 = c * 40, j0 = l * 40, i1 = c === CX - 1 ? nx - 1 : i0 + 40, j1 = l === CZ - 1 ? nz - 1 : j0 + 40; let mi = 1e9, ma = -1e9; for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) { const y = h[j * nx + i]; mi = Math.min(mi, y); ma = Math.max(ma, y); } if (ma < -6) continue; const w = (i1 - i0) * p, z = (j1 - j0) * p, X = MONDE.x0 + i0 * p + w / 2, Z = MONDE.z0 + j0 * p + z / 2, s = new THREE.Sphere(new THREE.Vector3(X, (mi + ma) / 2, Z), Math.hypot(w / 2, (ma - mi) / 2, z / 2) + 2), L = [];
    for (const [st, di] of [[1, 0], [2, 95], [4, 230]]) { const g = new THREE.BufferGeometry(); g.setAttribute('position', aP); g.setAttribute('normal', aN); g.setAttribute('aD', aD); g.setIndex(maille(i0, j0, i1, j1, st)); g.boundingSphere = s; const m = new THREE.Mesh(g, M); m.visible = false; G.add(m); L.push([m, di]); } LOTS.push({ X, Z, r: Math.hypot(w, z) / 2, L }); }
  scene.add(G); return G;
}
// ---- lueurs et climats : deux petites images. [x, y, z, force]
export const FEUX = [], CYANS = [], VIOLETS = [], ROUGES = FEUX;
export function creerLueurs() {
  const E = 2, nx = MONDE.L / E, nz = MONDE.H / E, N = nx * nz, F = () => new Float32Array(N), la = F(), cy = F(), vi = F(), fe = F(), hy = F(), po = F(), C = [F(), F(), F()]; for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) { const x = MONDE.x0 + (i + .5) * E, z = MONDE.z0 + (j + .5) * E, k = j * nx + i; if (solTerrain(x, z) < MONDE.LAVE) la[k] = 1; const c = climats(x, z); for (let q = 0; q < 3; q++) C[q][k] = c[q]; }
  const mettre = (L, A, ray) => { for (const [x, y, z, f = 1] of L) for (let j = -ray; j <= ray; j++) for (let i = -ray; i <= ray; i++) { const u = Math.round((x - MONDE.x0) / E - .5) + i, v = Math.round((z - MONDE.z0) / E - .5) + j; if (u < 0 || v < 0 || u >= nx || v >= nz) continue; const d2 = ((MONDE.x0 + (u + .5) * E - x) ** 2 + (MONDE.z0 + (v + .5) * E - z) ** 2), R = ray * E, q = f * Math.max(0, 1 - d2 / (R * R)) ** 2 / (1 + d2 * .07), k = v * nx + u; A[k] += q; hy[k] += y * q; po[k] += q; } };
  mettre(FEUX, fe, 7); mettre(CYANS, cy, 7); mettre(VIOLETS, vi, 8); const l1 = flou(la, nx, nz, 2), l2 = flou(la, nx, nz, 6), H = THREE.DataUtils.toHalfFloat, A = new Uint16Array(N * 4), B = A.slice(), m = v => H(Math.min(v, 2.2));
  for (let k = 0; k < N; k++) { A[k * 4] = H(l1[k] * .6 + l2[k] * .8); A[k * 4 + 1] = m(cy[k]); A[k * 4 + 2] = m(vi[k]); A[k * 4 + 3] = H(C[0][k]); B[k * 4] = m(fe[k]); B[k * 4 + 1] = H(C[2][k]); B[k * 4 + 2] = H(po[k] > 0 ? hy[k] / po[k] / 64 : 0); B[k * 4 + 3] = H(C[1][k]); }
  for (const [n, D] of [['tG1', A], ['tG2', B]]) { const t = new THREE.DataTexture(D, nx, nz, THREE.RGBAFormat, THREE.HalfFloatType); t.minFilter = t.magFilter = THREE.LinearFilter; t.needsUpdate = true; U[n].value = t; }
}
// ---- horizon : chaînes enneigées au nord-ouest, monts noirs au sud et à l'est, pleine mer ailleurs
export function creerHorizon(scene) {
  const na = TACTILE ? 260 : 420, nr = TACTILE ? 30 : 46, P = [], D = [], I = [], W = MONDE.L / 2 - 1.5, HH = MONDE.H / 2 - 1.5;
  for (let j = 0; j <= nr; j++) for (let i = 0; i <= na; i++) { const a = i / na * Math.PI * 2, t = j / nr, c = Math.cos(a), s = Math.sin(a), k = 1 / Math.max(Math.abs(c) / W, Math.abs(s) / HH), r = 1 + t * t * 2.6 + t * .25, x = c * k * r, z = s * k * r, d = dCote(x, z) + fbm(x * .01, z * .01, 3) * 40; const q = crete(x * .0065 + 2, z * .0065, 5), n = fbm(x * .02, z * .02, 4); let h = 22 + n * 14 + lisse(0, .30, t) * (q * 170 - 30) * lisse(1.1, .55, t); h = lerp(-16, h, lisse(-20, 30, d)); if (j < 1) h = Math.min(solTerrain(clamp(x, -W, W), clamp(z, -HH, HH)), h) - 3; P.push(x, h, z); D.push(1, 0, 0, 0); }
  for (let j = 0; j < nr; j++) for (let i = 0; i < na; i++) { const a = j * (na + 1) + i, d = a + na + 1; if (Math.max(P[a * 3 + 1], P[a * 3 + 4], P[d * 3 + 1], P[d * 3 + 4]) < -6) continue; I.push(a, d, a + 1, a + 1, d, d + 1); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('aD', new THREE.Float32BufferAttribute(D, 4)); g.setIndex(I); g.computeVertexNormals(); if (g.attributes.normal.getY(na * 8 + 40) < 0) { g.setIndex(I.map((_, i) => I[i % 3 === 1 ? i + 1 : i % 3 === 2 ? i - 1 : i])); g.computeVertexNormals(); } const m = new THREE.Mesh(g, matiere(VS_SOL, FS_ROCHE, { ...texRoche(), uLoin: { value: 1 } }, { side: THREE.DoubleSide })); m.frustumCulled = false; m.userData.sansOmbre = 1; scene.add(m);
}
// ---- l'eau : mer grise, fleuve pris par la glace
export const uEau = { tRe: { value: null }, uRe: { value: 0 }, uTaille: { value: new THREE.Vector2(1, 1) } };
export function creerEau(scene) {
  const X = [], Z = [], P = [], D = [], I = [], W = 500, HH = 280, s = TACTILE ? 5 : 4; for (let x = -1900; x < -W; x += 70) X.push(x); for (let x = -W; x <= W; x += s) X.push(x); for (let x = W + 70; x < 1900; x += 70) X.push(x); for (let z = -1700; z < -HH; z += 70) Z.push(z); for (let z = -HH; z <= HH; z += s) Z.push(z); for (let z = HH + 70; z < 1500; z += 70) Z.push(z); const nx = X.length, dans = (x, z) => Math.abs(x) <= W && Math.abs(z) <= HH;
  for (const z of Z) for (const x of X) { P.push(x, 0, z); const q = elli(PUITS, x, z) < 1.3 || elli(PUITS2, x, z) < 1.4 ? 9 : dans(x, z) ? solTerrain(x, z) : dCote(x, z) > 0 ? 6 : -30; let mi = q; if (dans(x, z)) for (const [a, b] of [[4, 0], [-4, 0], [0, 4], [0, -4]]) mi = Math.max(mi, solTerrain(x + a, z + b)); const d = dCote(x, z), [fl, ft] = dFleuve(x, z); D.push(-q, lisse(-8, -70, d) * .8, lisse(-1.5, 1, mi) * (d < 2 ? 1 : .25), fl < 8 ? lisse(7.4, 5.8, ft) : 0); }
  for (let j = 0; j < Z.length - 1; j++) for (let i = 0; i < nx - 1; i++) { const a = j * nx + i, d = a + nx, x = X[i], z = Z[j]; if (Math.max(D[a * 4], D[(a + 1) * 4], D[d * 4], D[(d + 1) * 4]) < -.4 || dans(x, z) && dFaille(x, z)[0] < 7 && z > Z_(140)) continue; I.push(a, d, a + 1, a + 1, d, d + 1); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(P.map((_, i) => i % 3 === 1 ? 1 : 0), 3)); g.setAttribute('aD', new THREE.Float32BufferAttribute(D, 4)); g.setIndex(I);
  const m = new THREE.Mesh(g, matiere(`attribute vec4 aD;varying vec3 vP;varying vec4 vD;varying float vH;uniform float uT;void main(){vec3 p=position;float a=aD.y,t=uT;float h=sin(p.x*.055+p.z*.10+t*.9)*.9+sin(p.x*-.09+p.z*.16+t*1.25)*.55+sin(p.x*.21+p.z*.13+t*1.8)*.22;h=h*a*1.35;p.y+=h+sin(p.x*.5+t)*.02;vH=h;vP=p;vD=aD;gl_Position=projectionMatrix*viewMatrix*vec4(p,1.);}`, `
varying vec3 vP;varying vec4 vD;varying float vH;uniform sampler2D tE,tRe;uniform float uRe;uniform vec2 uTaille;
void main(){vec3 V=uCam-vP;float di=length(V);V/=di;float co=vD.w;vec2 cr=vec2(0.);co=0.;vec2 a=texture2D(tE,vP.xz*.055+vec2(uT*.011,uT*.007)-cr*.055).xy-.5,b=texture2D(tE,vP.xz*.021-vec2(uT*.005,-uT*.006)-cr*.021).xy-.5,e=texture2D(tE,vP.xz*.19+vec2(-uT*.02,uT*.017)-cr*.19).xy-.5;
vec2 q=(a*.7+b*.9+e*.45)*mix(.55,1.6,max(vD.y,co));vec3 n=normalize(vec3(q.x*.42,1.,-q.y*.42));float nv=max(.02,dot(n,V)),fr=.03+.97*pow(1.-nv,5.);float jo=jour(vP);
vec3 R=reflect(-V,n);R.y=abs(R.y)+.02;vec3 re=cielBas(normalize(R),cote(R))*mix(.18,1.,max(jo,smoothstep(150.,300.,di)));
if(uRe>.5){vec2 s=gl_FragCoord.xy/uTaille;s.x+=0.;vec4 k=texture2D(tRe,vec2(s.x,1.-s.y)*vec2(1.,-1.)+vec2(0.,1.)+q*vec2(.055,.075)*smoothstep(0.,14.,di));re=mix(re,k.rgb,smoothstep(1.4,.3,abs(vH)));}
float pr=max(0.,vD.x);vec3 fond=mix(vec3(.030,.085,.085),vec3(.0045,.017,.022),1.-exp(-pr*.42));vec3 li=lueurs(vec3(vP.x,.6,vP.z),vec3(0.,1.,0.));vec3 c=fond*(.35+jo*1.6)+li*vec3(.045,.085,.085)*1.3;c=mix(c,re,fr*.96+.03);
// éclats de l'orage et des lumières
vec3 H=normalize(uSA+V);c+=vec3(1.1,1.6,1.9)*pow(max(0.,dot(n,H)),260.)*2.2*jo;
// écume : sur les rochers, sur les crêtes, dans le canal
float m1=texture2D(tF,vP.xz*.11+q*.5-cr*.11).b,m2=texture2D(tF,vP.xz*.31-q*.6-cr*.3).b;float ec=vD.z*smoothstep(.34,.62,m1*.6+m2*.4+.12*sin(uT*1.1+vP.x*.2+vP.z*.27))*(.35+.9*vD.y+co)+smoothstep(.9,2.3,vH)*smoothstep(.38,.6,m1)*.9+co*smoothstep(.5,.68,m2)*.7+vD.y*smoothstep(.60,.74,m1)*.35;
c=mix(c,vec3(.52,.68,.74)*(.25+jo*.95)+li*.2,clamp(ec,0.,.92));if(vD.w>.01){vec4 f1=texture2D(tF,vP.xz*.017),f2=texture2D(tF,vP.xz*.09+.3);float g=smoothstep(.40,.50,vD.w+(f1.b-.5)*1.1+(f2.b-.5)*.12);if(g>0.){vec3 m=normalize(vec3((f2.b-.5)*.06,1.,(f1.b-.5)*.06));float fi=smoothstep(.62,.95,f1.g)+smoothstep(.72,.97,texture2D(tF,vP.xz*.05).g)*.7,ng=smoothstep(.52,.66,f1.b*.75+f2.b*.25)*.9;
vec3 a=mix(vec3(.030,.095,.135),vec3(.10,.21,.27),smoothstep(.3,.7,f2.b*.6+f1.b*.4));a=mix(a,vec3(.42,.54,.60),clamp(fi*.55,0.,1.));a=mix(a,vec3(.50,.56,.63),ng);vec3 gl=eclairer(vP,m,V,a,mix(.14,.75,ng),0.,1.,0.,0.);c=mix(c*.8,gl,g);c+=vec3(.5,.6,.65)*smoothstep(.10,.0,abs(g-.5))*.10;}}gl_FragColor=vec4(brume(c,vP,.8),1.);}`, { tE: { value: image('eau_n') }, ...uEau })); m.frustumCulled = false; m.userData.sansOmbre = 1; m.userData.eau = 1; scene.add(m); return m;
}
// ---- la lave au fond de la Cicatrice
export function creerLave(scene) {
  const p = 2.5, P = [], D = [], I = [], x0 = X_(560), x1 = X_(1075), z0 = Z_(90), z1 = 290, nx = (x1 - x0) / p + 1 | 0, nz = (z1 - z0) / p + 1 | 0; for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) { const x = x0 + i * p, z = z0 + j * p; P.push(x, MONDE.LAVE, z); D.push(clamp((MONDE.LAVE - solTerrain(x, z)) / 7, -1, 1), 0, 0, 0); }
  for (let j = 0; j < nz - 1; j++) for (let i = 0; i < nx - 1; i++) { const a = j * nx + i, d = a + nx; if (Math.max(D[a * 4], D[(a + 1) * 4], D[d * 4], D[(d + 1) * 4]) < 0) continue; I.push(a, d, a + 1, a + 1, d, d + 1); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(P.map((_, i) => i % 3 === 1 ? 1 : 0), 3)); g.setAttribute('aD', new THREE.Float32BufferAttribute(D, 4)); g.setIndex(I);
  const m = new THREE.Mesh(g, matiere(VS_SOL, `varying vec3 vP,vN;varying vec4 vD;uniform sampler2D tR;
vec3 couche(vec2 u,float t){vec2 v=vec2(-.030,.010);float a=fract(t*.045),c=fract(t*.045+.5);vec2 w=(texture2D(tF,u*.35).bb-.5)*vec2(.10,.13);vec3 A=texture2D(tF,u+w-v*a*7.7).rgb,B=texture2D(tF,u+w+.37-v*c*7.7).rgb;return mix(A,B,abs(a*2.-1.));}
void main(){vec3 V=normalize(uCam-vP);float di=length(uCam-vP);vec3 f=couche(vP.xz*.032,uT),h=couche(vP.xz*.105+.2,uT*1.3);float g=texture2D(tF,vP.xz*.0055+uT*.0006).b;
float bord=smoothstep(.55,.02,vD.x),ch=smoothstep(.20,.70,f.g)*.85+smoothstep(.28,.9,h.g)*.42*smoothstep(400.,40.,di)+smoothstep(.46,.70,g)*.60+bord*.45+vD.y*.30*smoothstep(.3,.7,f.b);
vec3 r=texture2D(tR,vP.xz*.09).rgb;vec3 n=normalize(vec3(h.b-.5,3.,h.r-.3));
vec3 cr=eclairer(vP,n,V,r*r*vec3(.50,.42,.40),.55,0.,1.,1.,0.);vec3 cd=chaud(clamp(ch,0.,1.25));cd=mix(cd,vec3(cd.r*.42+cd.b*.2,cd.g*.28,cd.r*.95),violet(vP.z));vec3 la=mix(cr,vec3(0.),smoothstep(.1,.5,ch)*.8)+cd*(.92+.08*sin(uT*.8+g*20.));gl_FragColor=vec4(brume(la,vP,.5),1.);}`, { tR: { value: image('roche') } })); m.userData.sansOmbre = 1; scene.add(m);
}
// ---- chutes : métal en fusion et eau. o : direction, largeur, hauteurs, portée
export function creerChutes(scene, L) {
  const ruban = (cx, cz, dx, dz, larg, y0, y1, portee, bec = 5) => { const n = 26, m = 8, P = [], D = [], I = [], H = y0 - y1; for (let j = 0; j <= n; j++) for (let i = 0; i <= m; i++) { const t = j / n, u = i / m - .5, s = t < .18 ? (t / .18 - 1) * bec : portee * Math.sqrt((t - .18) / .82), y = t < .18 ? .35 * (1 - t / .18) : -H * ((t - .18) / .82), l = larg * (1 + .22 * t) * u, cr = (1 - 4 * u * u) * larg * .10; P.push(cx + dx * (s + cr) - dz * l, y0 + y, cz + dz * (s + cr) + dx * l); D.push(i / m, t * (H + bec) / larg, t, 1 - Math.abs(u) * 2); }
    for (let j = 0; j < n; j++) for (let i = 0; i < m; i++) { const a = j * (m + 1) + i, d = a + m + 1; I.push(a, d, a + 1, a + 1, d, d + 1); } const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('aD', new THREE.Float32BufferAttribute(D, 4)); g.setIndex(I); g.computeVertexNormals(); return g; };
  const F0 = `varying vec3 vP,vN;varying vec4 vD;void main(){coupe(vP);vec2 u=vec2(vD.x*.55,vD.y*.16);`, ML = matiere(VS_SOL, F0 + `float v=uT*.16;float a=texture2D(tF,u*vec2(1.,.6)-vec2(0.,v)).b,b=texture2D(tF,u*vec2(2.3,.8)-vec2(.3,v*1.6)).b,f=texture2D(tF,u*vec2(.8,.35)-vec2(.1,v*.7)).g;
float bo=smoothstep(0.,.35,vD.w+(a-.5)*.6);if(bo<.12)discard;float h=a*.55+b*.55+f*.35;h=mix(.35,h*1.05,bo);vec3 c=chaud(clamp(h+.16,0.,1.3))+vec3(.5,.06,.0);c*=mix(1.,.6,smoothstep(.62,.40,h));gl_FragColor=vec4(brume(c,vP,.6),1.);}`, {}, { side: THREE.DoubleSide });
  const ME = matiere(VS_SOL, F0 + `float v=uT*.42;float a=texture2D(tF,u*vec2(2.2,.30)-vec2(0.,v*.30)).b,b=texture2D(tF,u*vec2(5.,.55)-vec2(.3,v*.52)).b;float bo=smoothstep(0.,.5,vD.w+(a-.5)*.7);float h=a*.55+b*.55;float al=bo*smoothstep(.30,.62,h+.12)*smoothstep(0.,.06,vD.z+.02);if(al<.01)discard;
float jo=jour(vP);vec3 c=mix(vec3(.10,.20,.23),vec3(.62,.80,.86),smoothstep(.42,.72,h))*(.22+jo*.95)+lueurs(vP,vec3(0.,1.,0.))*.35;gl_FragColor=vec4(brume(c,vP,.8),al*.88);}`, {}, { side: THREE.DoubleSide, transparent: true, depthWrite: false });
  for (const [t, ...a] of L) { const m = new THREE.Mesh(ruban(...a), t ? ME : ML); m.frustumCulled = false; m.userData.sansOmbre = 1; if (t) m.renderOrder = 8; scene.add(m); }
}
