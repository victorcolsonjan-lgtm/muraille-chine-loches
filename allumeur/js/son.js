// Tout le son est fabriqué ici : réacteurs, lasers, explosions, sauts, et une musique lente propre à chaque système.
let A = null, sortie, musique, effets, bruitBuf, moteur, salle, nappe = [], muet = null;
export const reglage = { musique: .8, effets: .9, voix: 1 };
export function reveiller() {
  if (!A) {
    try { if (navigator.audioSession) navigator.audioSession.type = 'playback'; } catch (e) { /* ancien téléphone */ }
    const S = window.AudioContext || window.webkitAudioContext; if (!S) return; A = new S({ latencyHint: 'interactive' });
    sortie = A.createDynamicsCompressor(); sortie.threshold.value = -14; sortie.ratio.value = 5; const g = A.createGain(); g.gain.value = 1.5; sortie.connect(g).connect(A.destination);
    musique = A.createGain(); effets = A.createGain(); musique.connect(sortie); effets.connect(sortie); volumes();
    bruitBuf = A.createBuffer(1, A.sampleRate * 2, A.sampleRate); const d = bruitBuf.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
    salle = A.createConvolver(); const r = A.createBuffer(2, A.sampleRate * 3.5, A.sampleRate); for (let c = 0; c < 2; c++) { const q = r.getChannelData(c); for (let i = 0; i < q.length; i++) q[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / q.length, 2.6); } salle.buffer = r; const sg = A.createGain(); sg.gain.value = .5; salle.connect(sg).connect(sortie);
    const o = A.createOscillator(), o2 = A.createOscillator(), n = A.createBufferSource(), f = A.createBiquadFilter(), fn = A.createBiquadFilter(), gm = A.createGain(), gn = A.createGain(); o.type = 'sawtooth'; o2.type = 'square'; o.frequency.value = 46; o2.frequency.value = 23.4; n.buffer = bruitBuf; n.loop = true; f.type = 'lowpass'; f.frequency.value = 160; fn.type = 'bandpass'; fn.frequency.value = 420; fn.Q.value = .6; gm.gain.value = 0; gn.gain.value = 0;
    o.connect(f); o2.connect(f); f.connect(gm).connect(effets); n.connect(fn).connect(gn).connect(effets); o.start(); o2.start(); n.start(); moteur = { o, o2, f, fn, gm, gn };
    if (!navigator.audioSession && matchMedia('(pointer:coarse)').matches) { // anciens iPhone en mode silencieux
      const N = 4000, b = new DataView(new ArrayBuffer(44 + N)), t = (q, x) => [...x].forEach((c, i) => b.setUint8(q + i, c.charCodeAt(0))); t(0, 'RIFF'); b.setUint32(4, 36 + N, true); t(8, 'WAVEfmt '); b.setUint32(16, 16, true); b.setUint16(20, 1, true); b.setUint16(22, 1, true); b.setUint32(24, 8000, true); b.setUint32(28, 8000, true); b.setUint16(32, 1, true); b.setUint16(34, 8, true); t(36, 'data'); b.setUint32(40, N, true); for (let i = 0; i < N; i++) b.setUint8(44 + i, 128);
      muet = new Audio(URL.createObjectURL(new Blob([b.buffer], { type: 'audio/wav' }))); muet.loop = true; }
  }
  if (A.state !== 'running') A.resume().catch(() => {}); if (muet && muet.paused) muet.play().catch(() => {});
}
export function volumes() { if (A) { musique.gain.setTargetAtTime(reglage.musique * .55, A.currentTime, .1); effets.gain.setTargetAtTime(reglage.effets, A.currentTime, .05); } }
export const etat = () => A && A.state;
export function moteurs(v, turbo) { if (!A) return; const t = A.currentTime; moteur.o.frequency.setTargetAtTime(38 + v * 34 + turbo * 26, t, .15); moteur.o2.frequency.setTargetAtTime(19.3 + v * 17 + turbo * 13, t, .15); moteur.f.frequency.setTargetAtTime(110 + v * 240 + turbo * 700, t, .15); moteur.gm.gain.setTargetAtTime(v ? .10 + v * .05 + turbo * .07 : 0, t, .2); moteur.gn.gain.setTargetAtTime(v ? .02 + turbo * .16 : 0, t, .2); moteur.fn.frequency.setTargetAtTime(300 + turbo * 900, t, .3); }
const env = (g, t, a, v, d) => { g.gain.setValueAtTime(.0001, t); g.gain.exponentialRampToValueAtTime(v, t + a); g.gain.exponentialRampToValueAtTime(.0001, t + a + d); };
function ton(type, f0, f1, d, v, { a = .004, echo = 0, q = 0, retard = 0 } = {}) { const t = A.currentTime + retard, o = A.createOscillator(), g = A.createGain(); o.type = type; o.frequency.setValueAtTime(f0, t); o.frequency.exponentialRampToValueAtTime(f1, t + a + d); env(g, t, a, v, d); let s = o; if (q) { const f = A.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = q; s = o.connect(f); } s.connect(g); g.connect(effets); if (echo) { const e = A.createGain(); e.gain.value = echo; g.connect(e).connect(salle); } o.start(t); o.stop(t + a + d + .05); }
function souffle(f0, f1, d, v, { a = .004, type = 'lowpass', Q = .7, echo = 0, retard = 0 } = {}) { const t = A.currentTime + retard, n = A.createBufferSource(), f = A.createBiquadFilter(), g = A.createGain(); n.buffer = bruitBuf; n.loop = true; f.type = type; f.Q.value = Q; f.frequency.setValueAtTime(f0, t); f.frequency.exponentialRampToValueAtTime(f1, t + a + d); env(g, t, a, v, d); n.connect(f).connect(g).connect(effets); if (echo) { const e = A.createGain(); e.gain.value = echo; g.connect(e).connect(salle); } n.start(t, Math.random()); n.stop(t + a + d + .05); }
const S = {
  laser: v => { ton('sawtooth', 1500, 190, .13, .16 * v, { q: 3600, echo: .15 }); ton('square', 760, 90, .09, .08 * v, { q: 2400 }); souffle(5200, 700, .06, .10 * v); },
  laserEnnemi: v => { ton('sawtooth', 700, 120, .2, .13 * v, { q: 1800, echo: .3 }); souffle(1800, 300, .1, .08 * v); },
  missile: v => { souffle(300, 3400, .9, .4 * v, { a: .08, type: 'bandpass', echo: .3 }); ton('sawtooth', 90, 260, .7, .16 * v, { q: 700 }); },
  touche: v => { souffle(3600, 500, .09, .26 * v); ton('triangle', 520, 130, .09, .18 * v); },
  explosion: v => { souffle(2600, 60, 1.3, .8 * v, { echo: .6 }); ton('sine', 130, 28, .9, .8 * v, { a: .006 }); souffle(6500, 900, .16, .35 * v); },
  geant: v => { for (let i = 0; i < 7; i++) souffle(1800, 45, 1.6, .6 * v, { retard: i * .33, echo: .8 }); ton('sine', 84, 18, 4, 1.0 * v, { echo: .5 }); },
  degat: v => { ton('square', 180, 60, .22, .3 * v, { q: 900 }); souffle(1500, 200, .25, .4 * v); },
  verrou: v => { ton('sine', 1180, 1180, .05, .12 * v); ton('sine', 1560, 1560, .07, .12 * v, { retard: .08 }); },
  alarme: v => { ton('square', 440, 430, .16, .1 * v, { q: 1400 }); ton('square', 350, 345, .16, .1 * v, { q: 1400, retard: .2 }); },
  porte: v => { souffle(500, 2600, .45, .3 * v, { a: .05, type: 'bandpass', echo: .5 }); ton('sawtooth', 70, 46, .4, .2 * v, { q: 500, echo: .3 }); ton('sine', 90, 50, .16, .5 * v, { retard: .36 }); },
  pas: v => { souffle(900 + Math.random() * 500, 160, .06, .2 * v, { echo: .25 }); ton('sine', 110, 60, .06, .22 * v); },
  clic: v => ton('triangle', 620, 420, .05, .2 * v),
  etincelle: v => [523, 659, 784, 1046, 1318].forEach((f, i) => ton('sine', f, f, 1.5, .18 * v, { retard: i * .09, echo: 1, a: .01 })),
  eclat: v => ton('sine', 1046 * (1 + Math.floor(Math.random() * 3) * .25), 1046, .35, .16 * v, { echo: .7 }),
  charge: v => { souffle(120, 5200, 1.5, .5 * v, { a: 1.2, type: 'bandpass', echo: .4 }); ton('sawtooth', 50, 900, 1.6, .2 * v, { a: 1.3, q: 2200 }); },
  saut: v => { souffle(7000, 90, 2.4, .8 * v, { echo: .9 }); ton('sine', 160, 24, 2.2, .9 * v, { echo: .5 }); },
  soleil: v => { ton('sine', 40, 84, 5, .8 * v, { a: 2, echo: .8 }); souffle(200, 6000, 4, .5 * v, { a: 2.5, echo: 1 }); [261.6, 329.6, 392, 523.2, 659.2, 784].forEach((f, i) => ton('triangle', f, f, 5, .13 * v, { retard: 2.2 + i * .16, echo: 1, a: .3 })); },
};
export const jouer = (n, v = 1) => { if (A && A.state === 'running' && v > .02) S[n](Math.min(1.2, v)); };
// voix : chargées à la demande, gardées en mémoire
const paroles = {}; let enCours = null;
export const preparer = k => paroles[k] ??= fetch(`voix/${k}.mp3`).then(r => r.ok ? r.arrayBuffer() : Promise.reject(r.status)).then(b => A.decodeAudioData(b)).catch(() => { delete paroles[k]; return null; });
export function taire() { if (enCours) { try { enCours.stop(); } catch (e) { /* déjà finie */ } enCours = null; if (A) musique.gain.setTargetAtTime(reglage.musique * .55, A.currentTime, .3); } }
export async function parler(k) { if (!A) return 0; const b = await preparer(k); if (!b) return 0; taire(); const s = A.createBufferSource(), g = A.createGain(); s.buffer = b; g.gain.value = 1.25 * reglage.voix; s.connect(g).connect(sortie); s.start(); enCours = s; musique.gain.setTargetAtTime(reglage.musique * .22, A.currentTime, .2); s.onended = () => { if (enCours === s) taire(); }; return b.duration; }
// musique : quatre voix lentes, une basse, des notes qui tombent ; en combat, un battement
let accord = [110, 165, 220, 277], pas = 0, prochain = 0; export let tension = 0; export const tendre = v => { tension = v; };
export function ambiance(a) { accord = a; if (!A) return; const t = A.currentTime; for (const n of nappe) { n.g.gain.setTargetAtTime(0, t, 1.5); n.o.forEach(o => o.stop(t + 8)); } nappe = a.map((f, i) => { const g = A.createGain(), fl = A.createBiquadFilter(), l = A.createOscillator(), lg = A.createGain(); fl.type = 'lowpass'; fl.frequency.value = 420 + i * 130; l.frequency.value = .05 + i * .023; lg.gain.value = 260; l.connect(lg).connect(fl.frequency); g.gain.value = 0; g.gain.setTargetAtTime(.10 - i * .012, t, 2.5); const o = [-5, 4].map(c => { const q = A.createOscillator(); q.type = 'sawtooth'; q.frequency.value = f; q.detune.value = c; q.connect(fl); q.start(); return q; }); l.start(); fl.connect(g); g.connect(musique); g.connect(salle); return { g, o: [...o, l] }; }); }
export function battre() { if (!A || A.state !== 'running') return; const t = A.currentTime; if (t < prochain) return; const d = tension > .5 ? .27 : 1.15; prochain = t + d; pas++;
  const note = (f, type, v, l, fl) => { const o = A.createOscillator(), g = A.createGain(), q = A.createBiquadFilter(); q.type = 'lowpass'; q.frequency.value = fl; o.type = type; o.frequency.value = f; env(g, t, .01, v, l); o.connect(q).connect(g); g.connect(musique); g.connect(salle); o.start(t); o.stop(t + l + .1); };
  if (tension > .5) { note(accord[0] / 2 * ([1, 1, 1.5, 1, 1, 1.189, 1, 1.5][pas % 8]), 'sawtooth', .34, .2, 520); if (pas % 4 === 0) { const o = A.createOscillator(), g = A.createGain(); o.frequency.setValueAtTime(130, t); o.frequency.exponentialRampToValueAtTime(38, t + .2); env(g, t, .003, .9, .28); o.connect(g).connect(musique); o.start(t); o.stop(t + .4); } if (pas % 16 === 8) note(accord[pas % 3 + 1], 'triangle', .3, 1.6, 1800); }
  else if (Math.random() < .6) note(accord[Math.floor(Math.random() * 4)] * (Math.random() < .5 ? 2 : 4), 'triangle', .13, 2.6, 2600); }
