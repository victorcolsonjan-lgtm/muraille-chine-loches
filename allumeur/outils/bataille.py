"""Compose « La dernière étoile », morceau original de bataille pour orchestre de synthèse : python outils/bataille.py"""
import numpy as np, subprocess, os
R = 44100; T = 60 / 132; BARRE = 4 * T; N = 56; D = N * BARRE; n = int(D * R); sec = np.zeros((2, n + 6 * R)); rng = np.random.default_rng(9)
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
def lisse(x, fc): # passe-bas doux par Fourier
    f = np.fft.rfftfreq(len(x), 1 / R); return np.fft.irfft(np.fft.rfft(x) / (1 + (f / fc) ** 4), len(x))
def poser(x, t0, v, pan=0.):
    a = int(t0 * R); L = min(len(x), sec.shape[1] - a); sec[0, a:a + L] += x[:L] * v * (1 - pan); sec[1, a:a + L] += x[:L] * v * (1 + pan)
memo = {}
def cordes(m, d, court): # pupitre de violons : cinq archets désaccordés, attaque franche ou longue
    k = ("c", m, round(d, 3), court)
    if k not in memo:
        L = int((d + (.12 if court else .5)) * R); t = np.arange(L) / R; x = np.zeros(L)
        for i in range(5):
            f = hz(m) * 2 ** (rng.normal(0, 5) / 1200); vib = 0 if court else .004 * np.sin(2 * np.pi * (5.3 + .2 * i) * t + i) * np.clip(t / .4, 0, 1); p = f * np.cumsum(1 + vib) / R + rng.random()
            for h in range(1, 13):
                if f * h < 9000: x += np.sin(2 * np.pi * h * p) / h ** (1.15 if court else 1.35)
        e = np.clip(t / (.012 if court else .16), 0, 1) * (np.exp(-t * (7 if court else .15)) if court else 1) * np.clip((L / R - t) / (.1 if court else .45), 0, 1); memo[k] = (x + (lisse(rng.standard_normal(L), 4000) * .5 * np.exp(-t * 40) if court else 0)) * e / 5
    return memo[k]
def cuivre(m, d, f=1.): # cors et trombones : plus on souffle fort, plus le son s'ouvre
    k = ("b", m, round(d, 3), round(f, 1))
    if k not in memo:
        L = int((d + .35) * R); t = np.arange(L) / R; e = np.clip(t / .07, 0, 1) ** .7 * np.clip((d + .35 - t) / .35, 0, 1); ouv = e * (.55 + .45 * np.exp(-t * 2.5)) * f; x = np.zeros(L)
        for i in range(3):
            g = hz(m) * 2 ** (rng.normal(0, 4) / 1200)
            for h in range(1, 15):
                if g * h < 8000: x += np.sin(2 * np.pi * g * h * t + i * h) / h * np.exp(-(h - 1) * .42 * (1.35 - ouv))
        memo[k] = x * e / 3
    return memo[k]
def choeur(m, d):
    k = ("v", m, round(d, 3))
    if k not in memo:
        L = int((d + .9) * R); t = np.arange(L) / R; x = np.zeros(L)
        for i in range(6):
            f = hz(m) * 2 ** (rng.normal(0, 9) / 1200); p = f * t + .02 * np.sin(2 * np.pi * (4.8 + .25 * i) * t + i)
            for h in range(1, 16):
                q = f * h
                if q < 5000: x += np.sin(2 * np.pi * h * p + i) / h * (np.exp(-((q - 650) / 200) ** 2) + .8 * np.exp(-((q - 1080) / 180) ** 2) + .28 * np.exp(-((q - 2700) / 350) ** 2) + .1)
        memo[k] = x * np.clip(t / .3, 0, 1) * np.clip((L / R - t) / .85, 0, 1) / 4
    return memo[k]
def tambour(f0, dur, grain):
    L = int(dur * R); t = np.arange(L) / R; return np.sin(2 * np.pi * (f0 * t + f0 * .9 * (1 - np.exp(-t * 22)) / 22)) * np.exp(-t * 4.6 / dur) + lisse(rng.standard_normal(L), 900) * np.exp(-t * 34) * grain
taiko, grave, caisse = tambour(62, .9, 2.4), tambour(41, 1.6, 1.6), lisse(rng.standard_normal(int(.22 * R)), 6500) * np.exp(-np.arange(int(.22 * R)) / R * 19)
cy = np.arange(int(2.6 * R)) / R; cymbale = rng.standard_normal(len(cy)); cymbale = (cymbale - lisse(cymbale, 3500)) * np.exp(-cy * 1.9); montee = cymbale[::-1] * .7
# accords (basse, trois voix) et thème ; ré mineur, large, puis la lumière en ré majeur
G = [(38, [62, 65, 69]), (34, [62, 65, 70]), (41, [60, 65, 69]), (36, [60, 64, 67]), (38, [62, 65, 69]), (43, [62, 67, 70]), (34, [62, 65, 70]), (33, [61, 64, 69])]
THEME = [[(0, 62, 1.5), (1.5, 69, 2.5)], [(0, 70, 1), (1, 69, 1), (2, 65, 2)], [(0, 67, 1.5), (1.5, 72, 2.5)], [(0, 70, 1), (1, 67, 1), (2, 64, 2)], [(0, 65, 1.5), (1.5, 74, 2.5)], [(0, 72, 1), (1, 70, 1), (2, 67, 2)], [(0, 69, 1), (1, 70, 1), (2, 74, 2)], [(0, 73, 2), (2, 69, 2)]]
force = lambda b: float(np.interp(b, [0, 7, 8, 24, 25, 31, 32, 47, 48, 55], [.45, .6, .75, .9, .4, .7, 1, 1, .75, .6]))
for b in range(N):
    basse, voix = G[b % 8]; f = force(b); t = b * BARRE; calme = 24 <= b < 32
    motif = [voix[0], voix[0], voix[1], voix[0], voix[2], voix[0], voix[1], voix[0]] * 2 # ostinato d'archets
    for k in range(16):
        ac = 1.5 if k % 4 == 0 or k in (3, 6, 11) else 1
        if not calme or b >= 28: poser(cordes(motif[k] - 12, T * .22, True), t + k * T / 4, .085 * f * ac, -.35 + .12 * (k % 3))
        if b >= 16 and not calme: poser(cordes(motif[(k + 2) % 16], T * .2, True), t + k * T / 4, .045 * f * ac, .4)
    for k in (0, 1.5, 3) if not calme else (0,): poser(cordes(basse, T * .8, True), t + k * T, .24 * f, .1); poser(cuivre(basse, T * .55, f), t + k * T, .1 * f, -.1)
    for i, m in enumerate(voix):
        if b >= 8: poser(cordes(m, BARRE - .1, False), t, .035 * f, (i - 1) * .4)
        if calme or b >= 32 and b < 48: poser(choeur(m + (0 if i else 12), BARRE - .15), t, .05 * (.8 if calme else 1), (1 - i) * .35)
    if 8 <= b < 24 or 32 <= b < 48:
        for (q, m, d) in THEME[b % 8]:
            poser(cuivre(m - 12, d * T - .06, f), t + q * T, .17 * f, .12)
            if b >= 16: poser(cuivre(m, d * T - .06, f * .9), t + q * T, .085 * f, -.2)
            if b >= 32: poser(cordes(m + 12, d * T - .05, False), t + q * T, .075, -.3)
    if calme:
        for (q, m, d) in THEME[b % 8]: poser(cordes(m, d * T, False), t + q * T, .11, .15)
    frappes = [(0, 1), (.75, .6), (1.5, .9), (2.5, .7), (3, .9), (3.5, .6)] if not calme else [(0, .6)] + ([(2, .4), (3, .5), (3.5, .6)] if b >= 28 else [])
    for q, v in frappes: poser(taiko, t + q * T, .3 * f * v, rng.uniform(-.3, .3))
    if b % 2 == 0: poser(grave, t, .42 * f)
    if not calme and b >= 8:
        for k in range(16): poser(caisse, t + k * T / 4, (.1 if k % 4 == 2 else .03) * f, .15)
    if b in (8, 16, 32, 40, 48): poser(cymbale, t, .1, .2)
    if b in (7, 15, 31): poser(montee, t + BARRE - len(montee) / R, .12, -.2)
# salle : grande scène, et la queue revient au début pour que la boucle ne se sente pas
L = int(2.6 * R); q = np.arange(L) / R; nef = [lisse(rng.standard_normal(L) * np.exp(-q * 2.4) * np.clip(q / .015, 0, 1), 5200) for _ in (0, 1)]; nef = [x / np.sqrt((x ** 2).sum()) for x in nef]; M = sec.shape[1] + L
eau = np.array([np.fft.irfft(np.fft.rfft(sec[c], M) * np.fft.rfft(nef[c], M), M) for c in (0, 1)]); x = np.pad(sec, ((0, 0), (0, L))) * .8 + eau * .3; b = x[:, :n].copy(); s = x[:, n:]; b[:, :s.shape[1]] += s
b = np.tanh(b / np.percentile(np.abs(b), 99.7) * .95) * .84; ou = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../musique/bataille.mp3")
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(R), "-ac", "2", "-i", "-", "-b:a", "128k", ou], input=b.T.astype("<f4").tobytes(), check=True); print("durée", round(D, 1), "crête", round(float(np.abs(b).max()), 2))
