// Musiques du jeu fondues d'un monde à l'autre, vent, grondement de lave et pas.
import { clamp, lerp } from './base.js';
export const Son = {
  ctx: null, coupe: false, vol: .8,
  lancer() {
    if (this.ctx) { this.ctx.resume(); return; } try { const c = this.ctx = new (window.AudioContext || window.webkitAudioContext)(), m = this.m = c.createGain(); m.gain.value = 0; m.connect(c.destination);
      const n = this.br = c.createBuffer(1, c.sampleRate * 3, c.sampleRate), d = n.getChannelData(0); let l = 0; for (let i = 0; i < d.length; i++) { l = l * .97 + (Math.random() * 2 - 1) * .03; d[i] = l * 6 * Math.min(1, i / 4000, (d.length - i) / 4000); }
      const nappe = (type, f, q) => { const s = c.createBufferSource(), b = c.createBiquadFilter(), g = c.createGain(); s.buffer = n; s.loop = true; b.type = type; b.frequency.value = f; b.Q.value = q; g.gain.value = 0; s.connect(b).connect(g).connect(m); s.start(); return { b, g }; }; this.vent = nappe('bandpass', 520, 1.1); this.lave = nappe('lowpass', 130, .8);
      this.pistes = ['mines', 'nivharden'].map(k => { const a = new Audio('son/' + k + '.mp3'); a.loop = true; a.preload = 'auto'; const g = c.createGain(); g.gain.value = 0; c.createMediaElementSource(a).connect(g).connect(m); a.play().catch(() => { }); return { a, g }; }); } catch (e) { this.ctx = null; }
  },
  maj(b, lave, t) { if (!this.ctx) return; const c = this.ctx.currentTime, g = (n, v, k = .8) => n.gain.setTargetAtTime(v, c, k); g(this.m, this.coupe || document.hidden ? 0 : this.vol, .15); g(this.pistes[0].g, .55 * Math.cos(b * Math.PI / 2)); g(this.pistes[1].g, .55 * Math.sin(b * Math.PI / 2)); g(this.vent.g, lerp(.10, .55, b) * (.7 + .3 * Math.sin(t * .4) * Math.sin(t * .17))); this.vent.b.frequency.setTargetAtTime(420 + 260 * Math.sin(t * .31), c, .5); g(this.lave.g, (1 - b) * lerp(.5, 1.5, lave)); },
  pas(neige, fort) { if (!this.ctx || this.coupe) return; const c = this.ctx, t = c.currentTime, s = c.createBufferSource(), f = c.createBiquadFilter(), g = c.createGain(); s.buffer = this.br; f.type = neige ? 'bandpass' : 'lowpass'; f.frequency.value = neige ? 1500 + Math.random() * 700 : 380 + Math.random() * 180; f.Q.value = neige ? .6 : 1.2; const v = (neige ? 1.5 : .9) * fort; g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(v, t + .008); g.gain.exponentialRampToValueAtTime(.001, t + (neige ? .19 : .11)); s.connect(f).connect(g).connect(this.m); s.start(t, Math.random() * 2.5, .25); },
};
