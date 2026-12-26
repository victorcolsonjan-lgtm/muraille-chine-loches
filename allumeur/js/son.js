// Tout le son est fabriqué ici : réacteurs, lasers, explosions, sauts ; la musique et les voix sont des fichiers.
let A = null, sortie, musique, effets, bruitBuf, moteur, salle, muet = null;
export const reglage = { musique: .8, effets: .9, voix: 1 };
export function reveiller() {
  if (!A) {
    try { if (navigator.audioSession) navigator.audioSession.type = 'playback'; } catch (e) { /* ancien téléphone */ }
    const S = window.AudioContext || window.webkitAudioContext; if (!S) return; A = new S({ latencyHint: 'interactive' });
    sortie = A.createDynamicsCompressor(); sortie.threshold.value = -14; sortie.ratio.value = 5; const g = A.createGain(); g.gain.value = 1.5; sortie.connect(g).connect(A.destination);
    musique = A.createGain(); effets = A.createGain(); musique.connect(sortie); effets.connect(sortie); volumes();
    bruitBuf = A.createBuffer(1, A.sampleRate * 2, A.sampleRate); const d = bruitBuf.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
    salle = A.createConvolver(); const r = A.createBuffer(2, A.sampleRate * (matchMedia('(pointer:coarse)').matches ? 1.6 : 3.2), A.sampleRate); for (let c = 0; c < 2; c++) { const q = r.getChannelData(c); for (let i = 0; i < q.length; i++) q[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / q.length, 2.6); } salle.buffer = r; const sg = A.createGain(); sg.gain.value = .5; salle.connect(sg).connect(sortie);
    const o = A.createOscillator(), o2 = A.createOscillator(), n = A.createBufferSource(), f = A.createBiquadFilter(), fn = A.createBiquadFilter(), gm = A.createGain(), gn = A.createGain(); o.type = 'sawtooth'; o2.type = 'square'; o.frequency.value = 46; o2.frequency.value = 23.4; n.buffer = bruitBuf; n.loop = true; f.type = 'lowpass'; f.frequency.value = 160; fn.type = 'bandpass'; fn.frequency.value = 420; fn.Q.value = .6; gm.gain.value = 0; gn.gain.value = 0;
    o.connect(f); o2.connect(f); f.connect(gm).connect(effets); n.connect(fn).connect(gn).connect(effets); o.start(); o2.start(); n.start(); moteur = { o, o2, f, fn, gm, gn };
    if (!navigator.audioSession && matchMedia('(pointer:coarse)').matches) { // anciens iPhone en mode silencieux
      const N = 4000, b = new DataView(new ArrayBuffer(44 + N)), t = (q, x) => [...x].forEach((c, i) => b.setUint8(q + i, c.charCodeAt(0))); t(0, 'RIFF'); b.setUint32(4, 36 + N, true); t(8, 'WAVEfmt '); b.setUint32(16, 16, true); b.setUint16(20, 1, true); b.setUint16(22, 1, true); b.setUint32(24, 8000, true); b.setUint32(28, 8000, true); b.setUint16(32, 1, true); b.setUint16(34, 8, true); t(36, 'data'); b.setUint32(40, N, true); for (let i = 0; i < N; i++) b.setUint8(44 + i, 128);
      muet = new Audio(URL.createObjectURL(new Blob([b.buffer], { type: 'audio/wav' }))); muet.loop = true; }
  }
  if (A.state !== 'running') A.resume().catch(() => {}); lancerMusique(); if (muet && muet.paused) muet.play().catch(() => {});
}
export function volumes() { if (A) { musique.gain.setTargetAtTime(reglage.musique * .55, A.currentTime, .1); effets.gain.setTargetAtTime(reglage.effets, A.currentTime, .05); } }
export const etat = () => A && A.state;
export function moteurs(v, turbo) { if (!A) return; const t = A.currentTime; moteur.o.frequency.setTargetAtTime(38 + v * 34 + turbo * 26, t, .15); moteur.o2.frequency.setTargetAtTime(19.3 + v * 17 + turbo * 13, t, .15); moteur.f.frequency.setTargetAtTime(110 + v * 240 + turbo * 700, t, .15); moteur.gm.gain.setTargetAtTime(v ? .10 + v * .05 + turbo * .07 : 0, t, .2); moteur.gn.gain.setTargetAtTime(v ? .02 + turbo * .16 : 0, t, .2); moteur.fn.frequency.setTargetAtTime(300 + turbo * 900, t, .3); }
const env = (g, t, a, v, d) => { g.gain.setValueAtTime(.0001, t); g.gain.exponentialRampToValueAtTime(v, t + a); g.gain.exponentialRampToValueAtTime(.0001, t + a + d); };
function ton(type, f0, f1, d, v, { a = .004, echo = 0, q = 0, retard = 0 } = {}) { const t = A.currentTime + retard, o = A.createOscillator(), g = A.createGain(); o.type = type; o.frequency.setValueAtTime(f0, t); o.frequency.exponentialRampToValueAtTime(f1, t + a + d); env(g, t, a, v, d); let s = o; if (q) { const f = A.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = q; s = o.connect(f); } s.connect(g); g.connect(effets); if (echo) { const e = A.createGain(); e.gain.value = echo; g.connect(e).connect(salle); } o.start(t); o.stop(t + a + d + .05); }
function souffle(f0, f1, d, v, { a = .004, type = 'lowpass', Q = .7, echo = 0, retard = 0 } = {}) { const t = A.currentTime + retard, n = A.createBufferSource(), f = A.createBiquadFilter(), g = A.createGain(); n.buffer = bruitBuf; n.loop = true; f.type = type; f.Q.value = Q; f.frequency.setValueAtTime(f0, t); f.frequency.exponentialRampToValueAtTime(f1, t + a + d); env(g, t, a, v, d); n.connect(f).connect(g).connect(effets); if (echo) { const e = A.createGain(); e.gain.value = echo; g.connect(e).connect(salle); } n.start(t, Math.random()); n.stop(t + a + d + .05); }
const declic = (v, r = 0) => { souffle(3800, 2200, .018, .3 * v, { retard: r, type: 'bandpass', Q: 3 }); ton('square', 1700, 900, .014, .07 * v, { retard: r }); };
function zip(f0, f1, d, v, fm = 130) { const t = A.currentTime, o = A.createOscillator(), m = A.createOscillator(), p = A.createGain(), g = A.createGain(), e = A.createGain(), k = .94 + Math.random() * .12; o.type = 'sawtooth'; o.frequency.setValueAtTime(f0 * k, t); o.frequency.exponentialRampToValueAtTime(f1 * k, t + d); m.frequency.setValueAtTime(fm * 1.7, t); m.frequency.exponentialRampToValueAtTime(fm * .5, t + d); p.gain.setValueAtTime(f0 * .42, t); p.gain.exponentialRampToValueAtTime(12, t + d); m.connect(p).connect(o.frequency); env(g, t, .002, .2 * v, d); const l = A.createBiquadFilter(); l.type = 'lowpass'; l.frequency.setValueAtTime(7000, t); l.frequency.exponentialRampToValueAtTime(900, t + d); o.connect(l).connect(g).connect(effets); e.gain.value = .32; g.connect(e).connect(salle); o.start(t); m.start(t); o.stop(t + d + .05); m.stop(t + d + .05); souffle(6500, 900, .04, .18 * v); ton('sine', 150, 42, .1, .34 * v); declic(v * .45, .012); }
const S = {
  laser: v => { ton('sawtooth', 1500, 190, .13, .16 * v, { q: 3600, echo: .15 }); ton('square', 760, 90, .09, .08 * v, { q: 2400 }); souffle(5200, 700, .06, .10 * v); },
  // blasters : zip modulé, déclic de métal, coup grave, éclats, et l'écho du couloir
  blaster: v => zip(2300, 210, .17, v), lourd: v => { zip(1500, 95, .3, v * 1.15, 90); ton('sine', 120, 32, .28, .6 * v, { echo: .3 }); }, leger: v => zip(2700, 420, .08, v * .62, 260),
  pompe: v => { zip(1100, 70, .22, v, 60); souffle(4200, 120, .35, .7 * v, { echo: .7 }); ton('sine', 140, 30, .3, .75 * v, { echo: .3 }); for (const r of [.3, .42]) declic(v * .8, r); },
  aiguille: v => { ton('sine', 5200, 260, .32, .2 * v, { echo: .9 }); zip(3800, 120, .3, v, 700); ton('sine', 95, 28, .35, .6 * v, { echo: .4 }); }, bolide: v => { ton('sawtooth', 90, 520, .22, .22 * v, { q: 1300, echo: .5 }); ton('sine', 210, 48, .4, .5 * v, { echo: .4 }); souffle(900, 200, .3, .3 * v, { echo: .4 }); },
  arc: v => { for (let i = 0; i < 6; i++) souffle(5200 + Math.random() * 3000, 1800, .03, .4 * v, { retard: i * .028, type: 'bandpass', echo: .5 }); ton('square', 118, 92, .2, .16 * v, { q: 2400, echo: .4 }); }, disque: v => { ton('triangle', 900, 1750, .16, .22 * v, { echo: .7 }); zip(1900, 640, .12, v * .5, 40); }, rayon: v => { ton('sawtooth', 196 + Math.random() * 6, 190, .09, .1 * v, { q: 1900, echo: .2 }); ton('sine', 784, 776, .09, .06 * v); },
  tinte: v => { ton('sine', 2600 + Math.random() * 900, 1900, .22, .16 * v, { echo: .8 }); }, crosse: v => { ton('sine', 170, 46, .16, .9 * v); souffle(2400, 200, .1, .6 * v, { echo: .3 }); declic(v); }, arme: v => { declic(v); declic(v * .8, .11); souffle(1200, 2600, .1, .12 * v, { type: 'bandpass' }); }, ecu: v => { ton('sine', 640, 300, .2, .22 * v, { echo: .5 }); },
  coffre: v => { declic(v); souffle(300, 3000, .5, .3 * v, { a: .1, type: 'bandpass', echo: .5 }); [392, 523, 659, 784, 1046].forEach((f, i) => ton('triangle', f, f, 1.1, .16 * v, { retard: .25 + i * .08, echo: 1, a: .01 })); },
  laserEnnemi: v => { zip(1250, 130, .2, v * .8, 55); },
  ancien: v => { ton('sawtooth', 700, 120, .2, .13 * v, { q: 1800, echo: .3 }); souffle(1800, 300, .1, .08 * v); },
  roche: v => { ton('sine', 95, 26, .55, .95 * v, { a: .003, echo: .3 }); souffle(1500, 90, .5, .7 * v, { echo: .35 }); for (let i = 0; i < 6; i++) souffle(2600 + Math.random() * 2200, 700, .05, .22 * v, { retard: .04 + Math.random() * .4, type: 'bandpass' }); },
  alerte: v => { ton('square', 620, 640, .09, .16 * v, { q: 2400 }); setTimeout(() => ton('square', 930, 960, .16, .2 * v, { q: 2800, echo: .25 }), 95); },
  cran: v => { ton('sine', 420 + 500 * v, 460 + 560 * v, .08, .16 * v); },
  lance: v => { ton('sawtooth', 2600, 90, .34, .24 * v, { q: 4200, echo: .4 }); ton('sine', 180, 34, .4, .5 * v); souffle(7000, 400, .18, .3 * v, { echo: .3 }); },
  nova: v => { ton('sawtooth', 320, 40, .8, .34 * v, { q: 1500, echo: .6 }); ton('sine', 120, 24, .9, .8 * v); ton('square', 1900, 140, .4, .12 * v, { q: 3000, echo: .5 }); souffle(5200, 90, .8, .5 * v, { echo: .6 }); },
  missile: v => { souffle(300, 3400, .9, .4 * v, { a: .08, type: 'bandpass', echo: .3 }); ton('sawtooth', 90, 260, .7, .16 * v, { q: 700 }); },
  touche: v => { souffle(3600, 500, .09, .26 * v); ton('triangle', 520, 130, .09, .18 * v); },
  explosion: v => { souffle(2600, 60, 1.3, .8 * v, { echo: .6 }); ton('sine', 130, 28, .9, .8 * v, { a: .006 }); souffle(6500, 900, .16, .35 * v); },
  explose: v => { souffle(5200, 50, 1.9, .95 * v, { echo: .7 }); ton('sine', 105, 20, 1.5, 1.05 * v, { a: .004 }); souffle(8000, 1200, .12, .5 * v); souffle(1600, 60, 1.2, .5 * v, { retard: .14, echo: .5 }); for (let i = 0; i < 5; i++) souffle(3000, 600, .07, .16 * v, { retard: .3 + Math.random() * .8, type: 'bandpass', echo: .4 }); },
  colosse: v => { souffle(9000, 30, 5, 1.1 * v, { echo: 1 }); ton('sine', 70, 14, 5, 1.2 * v, { echo: .6 }); ton('sawtooth', 160, 20, 1.6, .4 * v, { q: 600, echo: .6 }); for (let i = 0; i < 9; i++) souffle(2200, 45, 1.4, .5 * v, { retard: .2 + i * .24, echo: .8 }); },
  geant: v => { for (let i = 0; i < 7; i++) souffle(1800, 45, 1.6, .6 * v, { retard: i * .33, echo: .8 }); ton('sine', 84, 18, 4, 1.0 * v, { echo: .5 }); },
  degat: v => { ton('square', 180, 60, .22, .3 * v, { q: 900 }); souffle(1500, 200, .25, .4 * v); },
  verrou: v => { ton('sine', 1180, 1180, .05, .12 * v); ton('sine', 1560, 1560, .07, .12 * v, { retard: .08 }); },
  alarme: v => { ton('square', 440, 430, .16, .1 * v, { q: 1400 }); ton('square', 350, 345, .16, .1 * v, { q: 1400, retard: .2 }); },
  sirene: v => { ton('sawtooth', 390, 800, 1.05, .17 * v, { q: 1900, a: .04, echo: .5 }); ton('square', 196, 400, 1.05, .08 * v, { q: 900, a: .04, echo: .4 }); },
  bip: v => { ton('square', 1040, 1040, .13, .15 * v, { q: 3200, echo: .3 }); },
  porte: v => { souffle(500, 2600, .45, .3 * v, { a: .05, type: 'bandpass', echo: .5 }); ton('sawtooth', 70, 46, .4, .2 * v, { q: 500, echo: .3 }); ton('sine', 90, 50, .16, .5 * v, { retard: .36 }); },
  pas: v => { souffle(900 + Math.random() * 500, 160, .06, .2 * v, { echo: .25 }); ton('sine', 110, 60, .06, .22 * v); },
  clic: v => ton('triangle', 620, 420, .05, .2 * v),
  etincelle: v => [523, 659, 784, 1046, 1318].forEach((f, i) => ton('sine', f, f, 1.5, .18 * v, { retard: i * .09, echo: 1, a: .01 })),
  eclat: v => ton('sine', 1046 * (1 + Math.floor(Math.random() * 3) * .25), 1046, .35, .16 * v, { echo: .7 }),
  charge: v => { souffle(120, 5200, 1.5, .5 * v, { a: 1.2, type: 'bandpass', echo: .4 }); ton('sawtooth', 50, 900, 1.6, .2 * v, { a: 1.3, q: 2200 }); },
  surchauffe: v => { souffle(3200, 500, .9, .3 * v, { a: .02, type: 'bandpass' }); ton('square', 620, 200, .3, .12 * v, { q: 1500 }); },
  purge: v => { souffle(700, 6500, .28, .3 * v, { a: .02, type: 'bandpass', echo: .2 }); ton('sine', 520, 1400, .16, .2 * v, { echo: .4 }); },
  foudre: v => { souffle(9000, 200, .5, .9 * v, { echo: .8 }); souffle(400, 40, 2.6, .8 * v, { a: .05, echo: 1 }); },
  passage: v => { souffle(500, 1500, .35, .35 * v, { a: .3, type: 'bandpass', Q: 1.6 }); souffle(1400, 240, .9, .3 * v, { a: .02, type: 'bandpass', Q: 1.6, retard: .33 }); },
  saut: v => { souffle(7000, 90, 2.4, .8 * v, { echo: .9 }); ton('sine', 160, 24, 2.2, .9 * v, { echo: .5 }); },
  soleil: v => { ton('sine', 40, 84, 5, .8 * v, { a: 2, echo: .8 }); souffle(200, 6000, 4, .5 * v, { a: 2.5, echo: 1 }); [261.6, 329.6, 392, 523.2, 659.2, 784].forEach((f, i) => ton('triangle', f, f, 5, .13 * v, { retard: 2.2 + i * .16, echo: 1, a: .3 })); },
};
export const jouer = (n, v = 1) => { if (A && A.state === 'running' && v > .02) S[n](Math.min(1.2, v)); };
// voix : chargées à la demande, gardées en mémoire
const paroles = {}; let enCours = null;
export const preparer = k => paroles[k] ??= fetch(`voix/${k}.mp3`).then(r => r.ok ? r.arrayBuffer() : Promise.reject(r.status)).then(b => A.decodeAudioData(b)).catch(() => { delete paroles[k]; return null; });
export function taire() { if (enCours) { try { enCours.stop(); } catch (e) { /* déjà finie */ } enCours = null; if (A) musique.gain.setTargetAtTime(reglage.musique * .55, A.currentTime, .3); } }
// les annonces de bord passent par-dessus tout, sans couper personne
export async function annoncer(k) { if (!A || A.state !== 'running') return; const b = await preparer(k); if (!b) return; const s = A.createBufferSource(), g = A.createGain(); s.buffer = b; g.gain.value = .95 * reglage.voix; s.connect(g).connect(sortie); s.start(); }
export async function parler(k) { if (!A) return 0; const b = await preparer(k); if (!b) return 0; taire(); const s = A.createBufferSource(), g = A.createGain(); s.buffer = b; g.gain.value = 1.25 * reglage.voix; s.connect(g).connect(sortie); s.start(); enCours = s; musique.gain.setTargetAtTime(reglage.musique * .22, A.currentTime, .2); s.onended = () => { if (enCours === s) taire(); }; return b.duration; }
// musique : l'orgue en voyage, « Nuit rouge peur » (Vorakh) quand ça chauffe ; fondu de l'une à l'autre
let theme = 'orgue'; const pistes = {}; let veille = false; export const tendre = v => { theme = v > .5 ? combat : 'orgue'; }; let combat = 'nuit_rouge'; export const musiqueCombat = n => { combat = n; };
function piste(n) { if (pistes[n]) return pistes[n]; const e = new Audio(`musique/${n}.mp3`), g = A.createGain(); e.loop = true; e.preload = 'auto'; g.gain.value = 0; A.createMediaElementSource(e).connect(g).connect(musique); e.addEventListener('ended', () => { e.load(); e.play().catch(() => {}); }); return pistes[n] = { e, g, v: -1, fin: 0 }; }
function lancerMusique() { for (const n of ['orgue', 'nuit_rouge', 'bataille']) { const p = piste(n); if (p.pret) { if (p.v > 0 && p.e.paused) p.e.play().catch(() => {}); continue; } p.e.play().then(() => { p.pret = true; if (n !== theme) p.e.pause(); }).catch(() => {}); } } // un geste du doigt autorise les deux
export function dormir(v) { veille = v; for (const p of Object.values(pistes)) if (v) p.e.pause(); else if (p.v > 0) p.e.play().catch(() => {}); }
export const ambiance = () => {};
// fond sonore de chaque secteur : vent, lave, océan, orage, glace, vide
let fondN = null; const FONDS = { vent: [420, 'bandpass', .10, .13, 0], lave: [120, 'lowpass', .42, .21, 38], ocean: [520, 'lowpass', .20, .11, 0], orage: [260, 'lowpass', .34, .3, 31], glace: [2600, 'bandpass', .035, .07, 660], vide: [150, 'lowpass', .20, .05, 44] };
export function fond(n) { if (!A) return; if (fondN) { const f = fondN; f.g.gain.setTargetAtTime(0, A.currentTime, .6); setTimeout(() => f.l.forEach(x => { try { x.stop(); } catch (e) { /* déjà arrêté */ } }), 3000); fondN = null; } const F = FONDS[n]; if (!F) return; const s = A.createBufferSource(), q = A.createBiquadFilter(), g = A.createGain(), o = A.createOscillator(), d = A.createGain(), l = [s, o]; s.buffer = bruitBuf; s.loop = true; q.type = F[1]; q.frequency.value = F[0]; q.Q.value = .8; o.frequency.value = F[3]; d.gain.value = F[0] * .45; o.connect(d).connect(q.frequency); s.connect(q).connect(g).connect(effets); g.gain.value = 0; g.gain.setTargetAtTime(F[2], A.currentTime, 2); if (F[4]) { const t = A.createOscillator(), v = A.createGain(); t.frequency.value = F[4]; v.gain.value = F[4] > 300 ? .16 : .3; t.connect(v).connect(g); t.start(); l.push(t); } s.start(); o.start(); fondN = { g, l }; }
export function battre() { if (!A || A.state !== 'running' || veille) return; for (const n in pistes) { const p = pistes[n], v = n === theme ? 1 : 0; if (!p.pret) continue; if (v !== p.v) { p.v = v; p.fin = A.currentTime + 5; p.g.gain.setTargetAtTime(v * (n === 'orgue' ? 1.35 : .8), A.currentTime, v ? .7 : 1.1); if (v && p.e.paused) p.e.play().catch(() => {}); } else if (!v && !p.e.paused && A.currentTime > p.fin) p.e.pause(); } }
