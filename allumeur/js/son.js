// Tout le son est fabriqué ici : réacteurs, lasers, explosions, sauts ; la musique et les voix sont des fichiers.
import { themeDe } from './emotions.js';
let A = null, sortie, musique, effets, lit, envoi, vers = null, parole = 0, bruitBuf, moteur, salle, muet = null;
export const reglage = { musique: .8, effets: .9, voix: 1 };
export function reveiller() {
  if (!A) {
    try { if (navigator.audioSession) navigator.audioSession.type = 'playback'; } catch (e) { /* ancien téléphone */ }
    const S = window.AudioContext || window.webkitAudioContext; if (!S) return; A = new S({ latencyHint: 'interactive' });
    sortie = A.createDynamicsCompressor(); sortie.threshold.value = -14; sortie.ratio.value = 5; const g = A.createGain(); g.gain.value = 1.5; sortie.connect(g).connect(A.destination);
    musique = A.createGain(); effets = A.createGain(); musique.connect(sortie); effets.connect(sortie); lit = A.createGain(); lit.connect(effets); volumes();
    bruitBuf = A.createBuffer(1, A.sampleRate * 2, A.sampleRate); const d = bruitBuf.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
    salle = A.createConvolver(); const r = A.createBuffer(2, A.sampleRate * (matchMedia('(pointer:coarse)').matches ? 1.6 : 3.2), A.sampleRate); for (let c = 0; c < 2; c++) { const q = r.getChannelData(c); for (let i = 0; i < q.length; i++) q[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / q.length, 2.6); } salle.buffer = r; const sg = A.createGain(); sg.gain.value = .5; salle.connect(sg).connect(sortie); envoi = sg;
    const o = A.createOscillator(), o2 = A.createOscillator(), n = A.createBufferSource(), f = A.createBiquadFilter(), fn = A.createBiquadFilter(), gm = A.createGain(), gn = A.createGain(); o.type = 'sawtooth'; o2.type = 'square'; o.frequency.value = 46; o2.frequency.value = 23.4; n.buffer = bruitBuf; n.loop = true; f.type = 'lowpass'; f.frequency.value = 160; fn.type = 'bandpass'; fn.frequency.value = 420; fn.Q.value = .6; gm.gain.value = 0; gn.gain.value = 0;
    o.connect(f); o2.connect(f); f.connect(gm).connect(effets); n.connect(fn).connect(gn).connect(effets); o.start(); o2.start(); n.start(); moteur = { o, o2, f, fn, gm, gn };
    if (!navigator.audioSession && matchMedia('(pointer:coarse)').matches) { // anciens iPhone en mode silencieux
      const N = 4000, b = new DataView(new ArrayBuffer(44 + N)), t = (q, x) => [...x].forEach((c, i) => b.setUint8(q + i, c.charCodeAt(0))); t(0, 'RIFF'); b.setUint32(4, 36 + N, true); t(8, 'WAVEfmt '); b.setUint32(16, 16, true); b.setUint16(20, 1, true); b.setUint16(22, 1, true); b.setUint32(24, 8000, true); b.setUint32(28, 8000, true); b.setUint16(32, 1, true); b.setUint16(34, 8, true); t(36, 'data'); b.setUint32(40, N, true); for (let i = 0; i < N; i++) b.setUint8(44 + i, 128);
      muet = new Audio(URL.createObjectURL(new Blob([b.buffer], { type: 'audio/wav' }))); muet.loop = true; }
  }
  if (A.state !== 'running') A.resume().catch(() => {}); lancerMusique(); if (muet && muet.paused) muet.play().catch(() => {});
  if (A) chargerSons();
}
export function volumes() { if (A) { if (!emo) musique.gain.setTargetAtTime(reglage.musique * .55 * (parole ? .4 : 1), A.currentTime, .1); effets.gain.setTargetAtTime(reglage.effets * (parole ? .62 : 1), A.currentTime, .12); lit.gain.setTargetAtTime(parole ? .45 : 1, A.currentTime, .3); } }
export const etat = () => A && A.state;
export function moteurs(v, turbo) { if (!A) return; const t = A.currentTime; moteur.o.frequency.setTargetAtTime(38 + v * 34 + turbo * 26, t, .15); moteur.o2.frequency.setTargetAtTime(19.3 + v * 17 + turbo * 13, t, .15); moteur.f.frequency.setTargetAtTime(110 + v * 240 + turbo * 700, t, .15); moteur.gm.gain.setTargetAtTime(v ? .10 + v * .05 + turbo * .07 : 0, t, .2); moteur.gn.gain.setTargetAtTime(v ? .02 + turbo * .16 : 0, t, .2); moteur.fn.frequency.setTargetAtTime(300 + turbo * 900, t, .3); }
const env = (g, t, a, v, d) => { g.gain.setValueAtTime(.0001, t); g.gain.exponentialRampToValueAtTime(v, t + a); g.gain.exponentialRampToValueAtTime(.0001, t + a + d); };
function ton(type, f0, f1, d, v, { a = .004, echo = 0, q = 0, retard = 0 } = {}) { const t = A.currentTime + retard, o = A.createOscillator(), g = A.createGain(); o.type = type; o.frequency.setValueAtTime(f0, t); o.frequency.exponentialRampToValueAtTime(f1, t + a + d); env(g, t, a, v, d); let s = o; if (q) { const f = A.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = q; s = o.connect(f); } s.connect(g); g.connect(vers || effets); if (echo) { const e = A.createGain(); e.gain.value = echo; g.connect(e).connect(salle); } o.start(t); o.stop(t + a + d + .05); }
function souffle(f0, f1, d, v, { a = .004, type = 'lowpass', Q = .7, echo = 0, retard = 0 } = {}) { const t = A.currentTime + retard, n = A.createBufferSource(), f = A.createBiquadFilter(), g = A.createGain(); n.buffer = bruitBuf; n.loop = true; f.type = type; f.Q.value = Q; f.frequency.setValueAtTime(f0, t); f.frequency.exponentialRampToValueAtTime(f1, t + a + d); env(g, t, a, v, d); n.connect(f).connect(g).connect(vers || effets); if (echo) { const e = A.createGain(); e.gain.value = echo; g.connect(e).connect(salle); } n.start(t, Math.random()); n.stop(t + a + d + .05); }
// un son tout fait (sons/, voir outils/boum.py), jamais deux fois à la même hauteur ; rend faux tant qu'il n'est pas chargé
const sons = {}, charger = n => sons[n] ??= fetch(`sons/${n}.mp3`).then(r => r.ok ? r.arrayBuffer() : Promise.reject(r.status)).then(b => A.decodeAudioData(b)).then(b => { sons[n] = b; }).catch(() => {});
function fichier(n, v, echo = .3) { const b = charger(n); if (!b || !b.duration) return false; const s = A.createBufferSource(), g = A.createGain(), e = A.createGain(); s.buffer = b; s.playbackRate.value = .88 + Math.random() * .22; g.gain.value = v; e.gain.value = echo * v; s.connect(g).connect(vers || effets); s.connect(e).connect(salle); s.start(); return true; }
export const chargerSons = () => ['boum1', 'boum2', 'boum3', 'colosse1', 'colosse2'].forEach(charger);
const declic = (v, r = 0) => { souffle(3800, 2200, .018, .3 * v, { retard: r, type: 'bandpass', Q: 3 }); ton('square', 1700, 900, .014, .07 * v, { retard: r }); };
function zip(f0, f1, d, v, fm = 130) { const t = A.currentTime, o = A.createOscillator(), m = A.createOscillator(), p = A.createGain(), g = A.createGain(), e = A.createGain(), k = .94 + Math.random() * .12; o.type = 'sawtooth'; o.frequency.setValueAtTime(f0 * k, t); o.frequency.exponentialRampToValueAtTime(f1 * k, t + d); m.frequency.setValueAtTime(fm * 1.7, t); m.frequency.exponentialRampToValueAtTime(fm * .5, t + d); p.gain.setValueAtTime(f0 * .42, t); p.gain.exponentialRampToValueAtTime(12, t + d); m.connect(p).connect(o.frequency); env(g, t, .002, .2 * v, d); const l = A.createBiquadFilter(); l.type = 'lowpass'; l.frequency.setValueAtTime(7000, t); l.frequency.exponentialRampToValueAtTime(900, t + d); o.connect(l).connect(g).connect(vers || effets); e.gain.value = .32; g.connect(e).connect(salle); o.start(t); m.start(t); o.stop(t + d + .05); m.stop(t + d + .05); souffle(6500, 900, .04, .18 * v); ton('sine', 150, 42, .1, .34 * v); declic(v * .45, .012); }
// le bruit des pas dépend du sol
let terrain = 'metal';
const PAS = {
  metal: v => { souffle(900 + Math.random() * 500, 160, .06, .2 * v, { echo: .25 }); ton('sine', 110, 60, .06, .22 * v); const f = 310 + Math.random() * 60; ton('sine', f, f * .97, .11, .05 * v, { echo: .5 }); },
  sable: v => { souffle(1500 + Math.random() * 500, 420, .13, .24 * v, { a: .025, type: 'bandpass', Q: .5 }); ton('sine', 80, 48, .06, .16 * v); },
  neige: v => { for (let i = 0; i < 4; i++) souffle(2300 + Math.random() * 1300, 1000, .035, .22 * v, { a: .008, retard: i * .024, type: 'bandpass', Q: 1.4 }); ton('sine', 90, 52, .07, .16 * v); },
  herbe: v => { souffle(2700, 900, .12, .13 * v, { a: .03, type: 'bandpass', Q: .5 }); souffle(420, 120, .07, .3 * v); },
  roche: v => { souffle(1300, 240, .05, .28 * v); for (let i = 0; i < 2; i++) souffle(3200 + Math.random() * 1600, 1300, .025, .12 * v, { retard: .03 + Math.random() * .07, type: 'bandpass', Q: 2 }); ton('sine', 100, 55, .05, .18 * v); },
};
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
  explose: v => { if (fichier('boum' + (1 + Math.floor(Math.random() * 3)), v)) return; souffle(5200, 50, 1.9, .95 * v, { echo: .7 }); ton('sine', 105, 20, 1.5, 1.05 * v, { a: .004 }); souffle(8000, 1200, .12, .5 * v); souffle(1600, 60, 1.2, .5 * v, { retard: .14, echo: .5 }); for (let i = 0; i < 5; i++) souffle(3000, 600, .07, .16 * v, { retard: .3 + Math.random() * .8, type: 'bandpass', echo: .4 }); },
  colosse: v => { if (fichier('colosse' + (1 + Math.floor(Math.random() * 2)), v * 1.15, .6)) return; souffle(9000, 30, 5, 1.1 * v, { echo: 1 }); ton('sine', 70, 14, 5, 1.2 * v, { echo: .6 }); ton('sawtooth', 160, 20, 1.6, .4 * v, { q: 600, echo: .6 }); for (let i = 0; i < 9; i++) souffle(2200, 45, 1.4, .5 * v, { retard: .2 + i * .24, echo: .8 }); },
  geant: v => { for (let i = 0; i < 7; i++) souffle(1800, 45, 1.6, .6 * v, { retard: i * .33, echo: .8 }); ton('sine', 84, 18, 4, 1.0 * v, { echo: .5 }); },
  degat: v => { ton('square', 180, 60, .22, .3 * v, { q: 900 }); souffle(1500, 200, .25, .4 * v); },
  verrou: v => { ton('sine', 1180, 1180, .05, .12 * v); ton('sine', 1560, 1560, .07, .12 * v, { retard: .08 }); },
  alarme: v => { ton('square', 440, 430, .16, .1 * v, { q: 1400 }); ton('square', 350, 345, .16, .1 * v, { q: 1400, retard: .2 }); },
  sirene: v => { ton('sawtooth', 390, 800, 1.05, .17 * v, { q: 1900, a: .04, echo: .5 }); ton('square', 196, 400, 1.05, .08 * v, { q: 900, a: .04, echo: .4 }); },
  bip: v => { ton('square', 1040, 1040, .13, .15 * v, { q: 3200, echo: .3 }); },
  porte: v => { souffle(500, 2600, .45, .3 * v, { a: .05, type: 'bandpass', echo: .5 }); ton('sawtooth', 70, 46, .4, .2 * v, { q: 500, echo: .3 }); ton('sine', 90, 50, .16, .5 * v, { retard: .36 }); },
  pas: v => PAS[terrain](v),
  coeur: v => { ton('sine', 62, 38, .13, .9 * v); ton('sine', 56, 34, .16, .7 * v, { retard: .2 }); },
  retour: v => ton('triangle', 420, 300, .06, .18 * v),
  survol: v => { souffle(260, 1900, .9, .5 * v, { a: .8, type: 'bandpass', Q: .9 }); souffle(1700, 130, 1.8, .55 * v, { a: .05, retard: .85, echo: .2 }); ton('sawtooth', 210, 74, 2, .2 * v, { a: .7, q: 700 }); },
  // la vie des lieux : de petits bruits qui viennent de quelque part
  craque: v => { const f = 70 + Math.random() * 60; ton('sawtooth', f, f * (.7 + Math.random() * .5), 1.1 + Math.random(), .16 * v, { a: .3, q: 420, echo: .8 }); souffle(500, 260, .9, .1 * v, { a: .3, type: 'bandpass', Q: 9, echo: .7 }); },
  vapeur: v => { souffle(5200, 2600, .9 + Math.random() * .7, .26 * v, { a: .05, type: 'bandpass', Q: .6, echo: .2 }); },
  grille: v => { for (let i = 0; i < 4; i++) souffle(4200 + Math.random() * 3000, 1500, .03, .4 * v, { retard: i * .05 + Math.random() * .06, type: 'bandpass', echo: .3 }); },
  goutte: v => { ton('sine', 900 + Math.random() * 500, 1900, .05, .2 * v, { echo: 1 }); ton('sine', 1500, 1100, .05, .08 * v, { retard: .11, echo: 1 }); },
  ordi: v => { const n = 2 + Math.floor(Math.random() * 4); for (let i = 0; i < n; i++) { const f = 900 + Math.floor(Math.random() * 6) * 170; ton('sine', f, f, .05, .1 * v, { retard: i * .09, echo: .2 }); } },
  ferraille: v => { for (const k of [1, 2.76, 5.4]) ton('sine', 190 * k, 186 * k, .9 / k ** .5, .2 * v / k, { echo: 1 }); souffle(1600, 300, .07, .3 * v, { echo: .8 }); },
  annonce: v => { let t = 0; ton('sine', 780, 780, .18, .1 * v, { echo: .7 }); ton('sine', 590, 590, .25, .1 * v, { retard: .2, echo: .7 }); t = .7; for (let i = 0; i < 9; i++) { const f = 380 + Math.random() * 700; souffle(f, f * 1.2, .06 + Math.random() * .08, .3 * v, { a: .02, retard: t, type: 'bandpass', Q: 6, echo: .8 }); t += .12 + Math.random() * .12; } },
  rafale: v => { souffle(280, 760, 1.9, .34 * v, { a: 1.3, type: 'bandpass', Q: 1.4 }); },
  tonnerre: v => { souffle(700, 45, 3.4, .7 * v, { a: .12, echo: .7 }); ton('sine', 52, 24, 2.6, .5 * v, { a: .1 }); },
  gronde: v => { souffle(130, 50, 2.6, .8 * v, { a: .7 }); ton('sine', 44, 30, 2.4, .45 * v, { a: .6 }); },
  vague: v => { souffle(320, 1500, 2.2, .3 * v, { a: 1.6 }); souffle(3400, 900, 1.8, .07 * v, { a: .5, retard: 1.6, type: 'highpass' }); },
  oiseau: v => { const f = 2100 + Math.random() * 1500, n = 2 + Math.floor(Math.random() * 4); for (let i = 0; i < n; i++) ton('sine', f * (1 + .12 * Math.random()), f * (1.25 - .5 * Math.random()), .09, .05 * v, { a: .02, retard: i * (.13 + .05 * Math.random()), echo: .6 }); },
  chant: v => { const f = 82 + Math.random() * 30; ton('sine', f, f * 1.5, 2.2, .24 * v, { a: .7, echo: 1 }); ton('triangle', f * 2, f * 2.9, 2, .05 * v, { a: .8, echo: 1 }); ton('sine', f * 1.5, f * .9, 2.6, .2 * v, { a: .6, retard: 2, echo: 1 }); },
  bete: v => { const f = 300 + Math.random() * 260; ton('triangle', f, f * 1.7, .35, .2 * v, { a: .1, echo: .9 }); ton('triangle', f * 1.6, f * .8, .5, .18 * v, { a: .06, retard: .42, echo: .9 }); },
  cristal: v => { const g = [1046, 1318, 1568, 2093, 2637]; for (let i = 0; i < 3; i++) { const f = g[Math.floor(Math.random() * 5)]; ton('sine', f, f, 1.6, .09 * v, { a: .02, retard: i * .19, echo: 1 }); } },
  front: v => { const n = 2 + Math.floor(Math.random() * 4); for (let i = 0; i < n; i++) { souffle(260, 48, .9, .7 * v, { retard: i * .28 + Math.random() * .2, echo: .5 }); ton('sine', 66, 28, .6, .5 * v, { retard: i * .28 }); } },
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
// p : l'endroit d'où vient le bruit. On l'entend à gauche ou à droite, et étouffé quand il est loin.
const oreille = { x: 0, y: 0, z: 0, dx: 1, dz: 0, k: 1 };
export function ecouteur(cam, k = 1) { const e = cam.matrixWorld.elements; oreille.x = e[12]; oreille.y = e[13]; oreille.z = e[14]; oreille.dx = e[0]; oreille.dz = e[2]; oreille.k = k; }
export function jouer(n, v = 1, p = null) {
  if (!A || A.state !== 'running' || !(v > .02) || !S[n]) return; v = Math.min(1.2, v); dernier = A.currentTime;
  if (!p || !A.createStereoPanner) return S[n](v);
  const x = p.x - oreille.x, z = p.z - oreille.z, d = Math.hypot(x, (p.y || 0) - oreille.y, z), l = (d * oreille.k), c = A.createStereoPanner(), f = A.createBiquadFilter(); c.pan.value = d > .5 ? Math.max(-.85, Math.min(.85, (x * oreille.dx + z * oreille.dz) / d * Math.min(1, l / 3))) : 0; f.type = 'lowpass'; f.frequency.value = Math.max(700, 17000 * Math.exp(-l / 24)); f.connect(c).connect(effets); vers = f; try { S[n](v); } finally { vers = null; }
}
let dernier = -9; export const silence = () => A ? A.currentTime - dernier : 0;
// chaque lieu : son fond, son écho, son sol, et les bruits qui y vivent [nom, secondes entre deux, force]
const LIEUX = {
  bord: { fond: 'bord', echo: .5, sol: 'metal', vie: [['craque', 13, .7], ['ferraille', 19, .3], ['vapeur', 12, .5], ['ordi', 9, .7], ['annonce', 47, .5]] },
  allie: { fond: 'calme', echo: .42, sol: 'metal', vie: [['ordi', 7, .7], ['annonce', 38, .4], ['ferraille', 26, .22], ['vapeur', 21, .35]] },
  reacteur: { fond: 'coeurR', echo: .8, sol: 'metal', vie: [['grille', 8, .6], ['gronde', 15, .5], ['vapeur', 8, .6], ['craque', 17, .6]] },
  grotte: { fond: 'grotte', echo: 1, sol: 'roche', vie: [['goutte', 3.2, .7], ['gronde', 21, .4], ['craque', 23, .4], ['ferraille', 31, .25]] },
  forge: { fond: 'lave', echo: .6, sol: 'metal', vie: [['gronde', 10, .7], ['ferraille', 9, .45], ['vapeur', 9, .5], ['craque', 16, .6]] },
  mer: { fond: 'ocean', echo: .06, sol: 'sable', vie: [['vague', 6, .8], ['rafale', 15, .6], ['bete', 24, .3], ['front', 14, .5]] },
  paix: { fond: 'ocean', echo: .16, sol: 'herbe', vie: [['oiseau', 5, .55], ['oiseau', 8, .4], ['vague', 7, .5], ['rafale', 12, .45], ['chant', 24, .6]] },
  paixNuit: { fond: 'ocean', echo: .4, sol: 'herbe', vie: [['chant', 13, .7], ['cristal', 9, .35], ['vague', 8, .4], ['goutte', 7, .25]] },
  paixNeige: { fond: 'glace', echo: .25, sol: 'neige', vie: [['rafale', 10, .5], ['craque', 21, .35], ['chant', 19, .55], ['cristal', 15, .3]] },
  paixMarais: { fond: 'ocean', echo: .3, sol: 'herbe', vie: [['oiseau', 4, .5], ['goutte', 4, .35], ['chant', 20, .5], ['oiseau', 9, .3]] },
  paixDesert: { fond: 'vent', echo: .1, sol: 'sable', vie: [['rafale', 11, .5], ['oiseau', 14, .3], ['chant', 23, .5]] },
  desert: { fond: 'vent', echo: .1, sol: 'sable', vie: [['rafale', 7, .9], ['front', 13, .55]] },
  volcan: { fond: 'lave', echo: .12, sol: 'roche', vie: [['gronde', 7, .9], ['vapeur', 11, .5], ['front', 15, .5]] },
  glace: { fond: 'glace', echo: .2, sol: 'neige', vie: [['rafale', 8, .8], ['craque', 17, .5], ['cristal', 19, .4], ['front', 17, .4]] },
  marais: { fond: 'orage', echo: .14, sol: 'herbe', vie: [['bete', 8, .6], ['tonnerre', 19, .7], ['goutte', 6, .3], ['front', 17, .45]] },
  lune: { fond: 'vide', echo: .1, sol: 'roche', vie: [['gronde', 16, .5], ['front', 12, .5]] },
  prisme: { fond: 'glace', echo: .5, sol: 'roche', vie: [['cristal', 6, .7], ['tonnerre', 23, .5], ['front', 15, .45]] },
};
let lieu = null, dehorsN = null;
export function entrer(n) { const L = LIEUX[n] || LIEUX.bord; lieu = { n, L, t: L.vie.map(q => q[1] * (.3 + Math.random() * .8)) }; terrain = L.sol; poserFond(L.fond); if (A) envoi.gain.setTargetAtTime(L.echo, A.currentTime, .4); return lieu; }
export function sortir(q) { if (!lieu || q !== lieu) return; lieu = null; terrain = 'metal'; poserFond(dehorsN); if (A) envoi.gain.setTargetAtTime(.5, A.currentTime, .4); }
export function vivre(dt, calme = 1) { if (!lieu || !A || A.state !== 'running') return; lieu.L.vie.forEach(([n, s, v], i) => { if ((lieu.t[i] -= dt) > 0) return; lieu.t[i] = s * (.6 + Math.random() * .9); const a = Math.random() * 6.283, d = n === 'front' || n === 'tonnerre' ? 60 : 9 + Math.random() * 12; jouer(n, v * calme * (.7 + Math.random() * .3), { x: oreille.x + Math.cos(a) * d, y: oreille.y, z: oreille.z + Math.sin(a) * d }); }); }
// voix : chargées à la demande, gardées en mémoire
const paroles = {}; let enCours = null;
// les voix voyagent par paquets (voix/table.json : clé → paquet, début, longueur) ; sans table, un fichier par réplique
const octets = u => fetch(u).then(r => r.ok ? r.arrayBuffer() : Promise.reject(r.status)), paquets = {}; let table = null;
const voix = async k => { const q = (await (table ??= fetch('voix/table.json').then(r => r.ok ? r.json() : {}).catch(() => ({}))))[k]; if (!q) return octets(`voix/${k}.mp3`); const [n, d, l] = q; paquets[n] ??= octets(`voix/paquet${n}.mp3`).catch(e => { delete paquets[n]; throw e; }); return (await paquets[n]).slice(d, d + l); };
export const preparer = k => paroles[k] ??= voix(k).then(b => A.decodeAudioData(b)).catch(() => { delete paroles[k]; return null; });
export function taire() { if (parole) { parole = 0; volumes(); } if (enCours) { try { enCours.stop(); } catch (e) { /* déjà finie */ } enCours = null; if (A) { emoFin = A.currentTime + 2.6; fondMusique(); } } }
// les annonces de bord passent par-dessus tout, sans couper personne
export async function annoncer(k) { if (!A || A.state !== 'running') return; const b = await preparer(k); if (!b) return; const s = A.createBufferSource(), g = A.createGain(); s.buffer = b; g.gain.value = .95 * reglage.voix; s.connect(g).connect(sortie); s.start(); }
// la musique d'une phrase importante : elle prend la place de celle du lieu, enfle dans les silences, s'efface après
let emo = null, emoFin = 0; const airs = {};
function couperEmo(d = 1.1) { const e = emo; if (!e) return; emo = null; e.g.gain.setTargetAtTime(0, A.currentTime, d); setTimeout(() => { try { e.s.stop(); } catch (x) { /* déjà finie */ } }, d * 5000); fondMusique(); }
function fondMusique() { musique.gain.setTargetAtTime(reglage.musique * .55 * (emo ? .1 : parole ? .4 : 1), A.currentTime,   .5); if (emo) emo.g.gain.setTargetAtTime(reglage.musique * (parole ? .5 : .85), A.currentTime, parole ? .25 : .6); }
export const chargerAir = k => { const n = themeDe(k); if (A && n) airs[n] ??= octets(`musique/${n}.mp3`).then(b => A.decodeAudioData(b)).catch(() => { delete airs[n]; return null; }); };
async function emouvoir(k) { const n = themeDe(k); emoFin = A.currentTime + 4; if (!n) { return; } if (emo && emo.n === n) return; chargerAir(k); const b = await airs[n]; if (!b || !enCours || dite !== k || (emo && emo.n === n)) return; couperEmo(.6); const s = A.createBufferSource(), g = A.createGain(); s.buffer = b; g.gain.value = 0; s.connect(g).connect(sortie); s.start(); const e = emo = { n, s, g }; s.onended = () => { if (emo === e) { emo = null; fondMusique(); } }; fondMusique(); }
let dite = null; export const airEnCours = () => emo && emo.n;
export async function parler(k) { if (!A) return 0; const b = await preparer(k); if (!b) return 0; taire(); const s = A.createBufferSource(), g = A.createGain(); s.buffer = b; g.gain.value = 1.25 * reglage.voix; s.connect(g).connect(sortie); s.start(); enCours = s; parole = 1; volumes(); dite = k; fondMusique(); emouvoir(k); s.onended = () => { if (enCours === s) taire(); }; return b.duration; }
// musique : l'orgue en voyage, « Nuit rouge peur » (Vorakh) quand ça chauffe ; fondu de l'une à l'autre
let theme = 'orgue'; const pistes = {}; let veille = false; export const tendre = v => { theme = v > .5 ? combat : 'orgue'; }; let combat = 'nuit_rouge'; export const musiqueCombat = n => { combat = n; };
function piste(n) { if (pistes[n]) return pistes[n]; const e = new Audio(`musique/${n}.mp3`), g = A.createGain(); e.loop = true; e.preload = 'auto'; g.gain.value = 0; A.createMediaElementSource(e).connect(g).connect(musique); e.addEventListener('ended', () => { e.load(); e.play().catch(() => {}); }); return pistes[n] = { e, g, v: -1, fin: 0 }; }
function lancerMusique() { for (const n of ['orgue', 'nuit_rouge', 'bataille']) { const p = piste(n); if (p.pret) { if (p.v > 0 && p.e.paused) p.e.play().catch(() => {}); continue; } p.e.play().then(() => { p.pret = true; if (n !== theme) p.e.pause(); }).catch(() => {}); } } // un geste du doigt autorise les deux
export function dormir(v) { veille = v; if (v && emo) couperEmo(.15); for (const p of Object.values(pistes)) if (v) p.e.pause(); else if (p.v > 0) p.e.play().catch(() => {}); }
export const ambiance = () => {};
// fond sonore de chaque secteur : vent, lave, océan, orage, glace, vide
let fondN = null; const FONDS = { vent: [420, 'bandpass', .10, .13, 0], lave: [120, 'lowpass', .42, .21, 38], ocean: [520, 'lowpass', .20, .11, 0], orage: [260, 'lowpass', .34, .3, 31], glace: [2600, 'bandpass', .035, .07, 660], vide: [150, 'lowpass', .20, .05, 44], bord: [190, 'lowpass', .26, .07, 52], calme: [330, 'lowpass', .10, .06, 61], coeurR: [240, 'lowpass', .3, .9, 74], grotte: [300, 'bandpass', .10, .09, 0] };
export function fond(n) { dehorsN = n; if (!lieu) poserFond(n); }
function poserFond(n) { if (!A) return; if (fondN) { const f = fondN; f.g.gain.setTargetAtTime(0, A.currentTime, .6); setTimeout(() => f.l.forEach(x => { try { x.stop(); } catch (e) { /* déjà arrêté */ } }), 3000); fondN = null; } const F = FONDS[n]; if (!F) return; const s = A.createBufferSource(), q = A.createBiquadFilter(), g = A.createGain(), o = A.createOscillator(), d = A.createGain(), l = [s, o]; s.buffer = bruitBuf; s.loop = true; q.type = F[1]; q.frequency.value = F[0]; q.Q.value = .8; o.frequency.value = F[3]; d.gain.value = F[0] * .45; o.connect(d).connect(q.frequency); s.connect(q).connect(g).connect(lit); g.gain.value = 0; g.gain.setTargetAtTime(F[2], A.currentTime, 2); if (F[4]) { const t = A.createOscillator(), v = A.createGain(); t.frequency.value = F[4]; v.gain.value = F[4] > 300 ? .16 : .3; t.connect(v).connect(g); t.start(); l.push(t); } s.start(); o.start(); fondN = { g, l }; }
export function battre() { if (!A || A.state !== 'running' || veille) return; if (emo && !parole && A.currentTime > emoFin) couperEmo(1.3); if (!fondN && (lieu || dehorsN)) poserFond(lieu ? lieu.L.fond : dehorsN); for (const n in pistes) { const p = pistes[n], v = n === theme ? 1 : 0; if (!p.pret) continue; if (v !== p.v) { p.v = v; p.fin = A.currentTime + 5; p.g.gain.setTargetAtTime(v * (n === 'orgue' ? 1.35 : .8), A.currentTime, v ? .7 : 1.1); if (v && p.e.paused) p.e.play().catch(() => {}); } else if (!v && !p.e.paused && A.currentTime > p.fin) p.e.pause(); } }
