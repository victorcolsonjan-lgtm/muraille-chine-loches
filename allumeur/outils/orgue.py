"""Compose « Les quatre soleils », morceau original pour grand orgue, horloge et souffle : python outils/orgue.py"""
import numpy as np, subprocess, os
R = 44100; T = 60 / 72; BARRE = 3 * T; N = 44; D = N * BARRE + 7; n = int(D * R); sec = np.zeros((2, n)); rng = np.random.default_rng(4)
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
JEUX = {"flute": [(1, 1), (2, .22), (3, .05)], "principal": [(1, .8), (2, .6), (3, .22), (4, .3), (6, .1), (8, .1)], "plein": [(1, .7), (2, .7), (3, .4), (4, .5), (5, .1), (6, .28), (8, .3), (12, .12)], "pedale": [(.5, .8), (1, 1), (2, .3), (3, .08)]}
def note(m, t0, d, v, jeu, pan=0., att=.09, rel=.5):
    a = int(t0 * R); L = int((d + rel) * R); L = min(L, n - a); t = np.arange(L) / R
    e = np.clip(t / att, 0, 1) ** 1.5 * np.clip((d + rel - t) / rel, 0, 1) ** 2
    for c, s in ((0, -1), (1, 1)):
        x = sum(k * np.sin(2 * np.pi * hz(m) * h * (1 + s * 6e-4) * t + rng.random() * 6.28 + .05 * np.sin(2 * np.pi * 5.1 * t)) for h, k in JEUX[jeu] if hz(m) * h < 9000)
        sec[c, a:a + L] += v * (1 + s * pan) * e * x
# accords : deux mesures chacun ; basse, voix du milieu, note de la mélodie
G = [(38, [57, 62, 65, 69], 76), (34, [58, 62, 65, 69], 74), (41, [57, 60, 65, 67], 72), (36, [55, 60, 64, 67], 74), (43, [58, 62, 65, 70], 77), (34, [58, 62, 65, 70], 74), (38, [57, 62, 64, 69], 81), (45, [57, 61, 64, 69], 76)]
force = lambda b: np.interp(b, [0, 6, 14, 22, 30, 35, 40, 44], [.18, .34, .5, .72, 1, 1, .4, .12])
for b in range(0, N, 2):
    basse, voix, mel = G[(b // 2) % 8]; f = force(b); t = b * BARRE; d = 2 * BARRE
    if b >= N - 2: basse, voix, mel = G[0]
    for i, m in enumerate(voix): note(m, t, d - .1, .05 + .05 * f, "flute" if f < .5 else "principal", (i - 1.5) * .25, .5, 1.3)
    if b >= 6: note(basse, t, d - .1, .11 + .15 * f, "pedale", 0, .25, 1.2)
    if f > .65: [note(m + 12, t, d - .1, .032 * f, "plein", (1.5 - i) * .3, .2, 1.1) for i, m in enumerate(voix)]
    if b >= 10 and b < 40: note(mel, t, BARRE * 1.4, .06 + .05 * f, "principal" if f > .6 else "flute", .1, .12, 1); note({76: 77, 72: 74, 77: 79, 81: 79}.get(mel, 74) if (b // 2) % 2 == 0 else mel - 2, t + BARRE * 1.5, BARRE * .45, .05 + .04 * f, "flute", .1, .1, .8)
    if 4 <= b < 42: # la roue : croches qui tournent sans fin
        motif = [voix[0], voix[2], voix[3], voix[1] + 12, voix[3], voix[2]]
        for k in range(12): note(motif[k % 6] + 12, t + k * T / 2, T * .42, (.034 + .03 * f) * (1.25 if k % 6 == 0 else 1), "flute", .5 * np.sin(k), .012, .28)
# l'horloge, puis le souffle des tuyaux
for k in range(3 * N - 3):
    a = int(k * T * R); L = int(.09 * R); t = np.arange(L) / R; x = (np.sin(2 * np.pi * (1900 if k % 3 else 1420) * t) * np.exp(-t * 95) + rng.standard_normal(L) * np.exp(-t * 260) * .4) * .05 * (1 - .55 * force(k / 3)); sec[k % 2, a:a + L] += x; sec[1 - k % 2, a:a + L] += x * .6
F = np.fft.rfftfreq(n, 1 / R); air = np.array([np.fft.irfft(np.fft.rfft(rng.standard_normal(n)) / (1 + (F / 700) ** 2) * (F > 90), n) for _ in (0, 1)]); q = np.arange(n) / R; sec += air / np.abs(air).max() * .035 * (.6 + .4 * np.sin(q * .37))
# grande nef
L = int(5.5 * R); t = np.arange(L) / R; nef = np.array([rng.standard_normal(L) * np.exp(-t * 1.25) * np.clip(t / .03, 0, 1) for _ in (0, 1)]); W = np.fft.rfftfreq(L, 1 / R); nef = np.array([np.fft.irfft(np.fft.rfft(x) / (1 + (W / 2600) ** 2), L) for x in nef]); nef /= np.sqrt((nef ** 2).sum(1, keepdims=True)); M = n + L
eau = np.array([np.fft.irfft(np.fft.rfft(sec[c], M) * np.fft.rfft(nef[c], M), M)[:n] for c in (0, 1)]); x = sec * .55 + eau * .62
x *= np.clip(q / 2.5, 0, 1) * np.clip((D - q) / 5, 0, 1); x = np.tanh(x / np.abs(x).max() * 1.25) * .8
ou = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../musique/orgue.mp3")
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(R), "-ac", "2", "-i", "-", "-af", "volume=-1.5dB", "-ar", "44100", "-b:a", "112k", ou], input=x.T.astype("<f4").tobytes(), check=True); print("durée", round(D))
