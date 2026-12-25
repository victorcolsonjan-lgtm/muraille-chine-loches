"""Fabrique les bruitages et les ambiances du jeu : audio/sons/<nom>_<n>.ogg et audio/ambiance/<nom>.ogg. Tout est calculé, rien n'est emprunté.
  pip install numpy scipy ; ffmpeg ; python3 tools/voix/faire_sons.py [sons|ambiances]"""
import numpy as np, subprocess, sys, os, zlib
from scipy.signal import butter, sosfilt, fftconvolve
R = 44100
rng = np.random.default_rng(3)
def T(s): return np.arange(int(s * R)) / R
def passe(x, bas=None, haut=None, o=2):
    if bas: x = sosfilt(butter(o, bas, "high", fs=R, output="sos"), x)
    if haut: x = sosfilt(butter(o, min(haut, 20000), "low", fs=R, output="sos"), x)
    return x
def bruit(s, bas, haut, o=2):
    x = passe(rng.standard_normal(int(s * R)), bas, haut, o); return x / (np.abs(x).max() + 1e-9)
def env(s, att, chute): t = T(s); return np.minimum(1, t / max(att, 1e-4)) * np.exp(-np.maximum(0, t - att) / chute)
def cloche_env(s, centre, large): return np.exp(-((T(s) - centre) / large) ** 2)
def modes(s, freqs, amps, chutes, flou=.006):
    t = T(s); return sum(a * np.sin(2 * np.pi * f * (1 + rng.uniform(-flou, flou)) * t + rng.uniform(0, 6)) * np.exp(-t / c) for f, a, c in zip(freqs, amps, chutes))
def acier(s, base, chute, n=11): # une lame : partiels inharmoniques serrés, les aigus meurent d'abord
    k = np.array([1, 1.52, 2.76, 3.41, 4.07, 5.4, 6.2, 7.35, 8.9, 10.3, 12.1])[:n]
    return modes(s, base * k * rng.uniform(.985, 1.015, n), 1 / np.sqrt(k) * rng.uniform(.5, 1, n), chute / k ** .55)
def grave(s, a, b, chute): # corps du choc : une hauteur qui tombe
    t = T(s); f = b + (a - b) * np.exp(-t * 38); return np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-t / chute)
def grains(s, n, bas, haut, dur=.004, forme=None): # craquements, gravier, neige
    x = np.zeros(int(s * R)); p = rng.random(n) if forme is None else rng.choice(len(forme), n, p=forme / forme.sum()) / len(forme)
    for q in p:
        g = bruit(dur * 4, bas, haut, 1) * np.exp(-T(dur * 4) / dur) * rng.uniform(.2, 1); i = int(q * (len(x) - len(g) - 1)); x[i:i + len(g)] += g
    return x
def mix(s, *q):
    x = np.zeros(int(s * R))
    for y, v, a in q: i = int(a * R); y = y[:len(x) - i]; x[i:i + len(y)] += v * y
    return x
def salle(x, s=.7, part=.2, haut=5000):
    r = bruit(s, 150, haut) * np.exp(-T(s) / (s / 5)); y = fftconvolve(x, r); y *= np.abs(x).max() / (np.abs(y).max() + 1e-9); return np.pad(x, (0, len(y) - len(x))) + part * y
def souffle(s, f0, f1, centre, large, bande=.5): # air fendu : bruit dont la couleur glisse
    n = bruit(s, 60, 12000); t = T(s); f = f0 * (f1 / f0) ** (t / s); y = np.zeros(len(n)); a = b = 0.0; q = bande
    w = 2 * np.sin(np.pi * np.minimum(f, 9000) / R)
    for i in range(len(n)):
        a += w[i] * b; h = n[i] - a - q * b; b += w[i] * h; y[i] = b
    y *= cloche_env(s, centre, large); return y / np.abs(y).max()
def son(nom):
    v = rng.uniform(.93, 1.07)
    if nom == "lame": return mix(.42, (souffle(.4, 500 * v, 2600 * v, .15, .06), 1, 0), (souffle(.4, 2500, 6500, .17, .04), .35, 0))
    if nom == "hache": return mix(.6, (souffle(.55, 170 * v, 700 * v, .22, .1), 1, 0), (souffle(.55, 900, 2400, .24, .06), .3, 0))
    if nom == "esquive": return mix(.5, (souffle(.4, 300 * v, 900 * v, .13, .08, .9), .8, 0), (grains(.35, 26, 2500, 7000), .25, .05))
    if nom == "roulade": return mix(.9, (grave(.4, 130, 55, .08), .8, .06), (grave(.4, 110, 50, .09), .7, .33), (bruit(.8, 150, 900) * env(.8, .1, .2), .5, 0), (grains(.7, 34, 1800, 6500, .006), .5, .05))
    if nom == "touche": return mix(.45, (grave(.4, 190 * v, 58, .07), 1, 0), (bruit(.3, 300, 2600) * env(.3, .002, .035), .8, 0), (bruit(.3, 200, 1100) * env(.3, .02, .06), .45, .02), (acier(.35, 1500 * v, .05, 5), .1, 0))
    if nom == "blesse": return mix(.6, (grave(.5, 150 * v, 45, .12), 1, 0), (acier(.5, 620 * v, .09, 7), .3, 0), (bruit(.4, 200, 1500) * env(.4, .003, .06), .6, 0))
    if nom in ("garde", "parade"):
        d = .16 if nom == "garde" else .45; b = (980 if nom == "garde" else 1320) * v
        return salle(mix(.25 + d * 3, (acier(.25 + d * 3, b, d), .6, 0), (acier(.25 + d * 3, b * 1.31, d * .7), .4, .004), (bruit(.1, 2500, 14000) * env(.1, .0005, .012), .9, 0), (grave(.2, 260, 110, .04), .5, 0)), .8, .14)
    if nom == "brise": return salle(mix(1.1, (grave(.9, 210, 38, .2), 1, 0), (acier(1.0, 440 * v, .3), .45, 0), (bruit(.6, 200, 5000) * env(.6, .001, .1), .7, 0), (grains(.7, 30, 1500, 9000, .008), .5, .06)), 1.1, .3)
    if nom in ("degaine", "rengaine"):
        a = souffle(.5, *((1500, 5200) if nom == "degaine" else (4200, 1200)), .2, .11, .25); fin = acier(.7, 1750 * v, .22) if nom == "degaine" else mix(.7, (grave(.2, 240, 90, .03), 1, 0), (acier(.3, 900, .04, 5), .4, 0))
        return mix(.95, (a, .55, 0), (fin, .4 if nom == "degaine" else .8, .27))
    if nom == "choc_chair": return son("touche")
    if nom == "choc_cuir": return mix(.4, (grave(.35, 230 * v, 80, .05), 1, 0), (bruit(.25, 300, 1700) * env(.25, .002, .04), .8, 0))
    if nom == "choc_maille": return mix(.5, (grains(.35, 60, 2500, 12000, .009), .8, 0), (grave(.3, 200, 75, .06), .9, 0), (acier(.4, 2100 * v, .06, 6), .25, 0))
    if nom == "choc_plaque": return salle(mix(.9, (acier(.85, 520 * v, .22), .8, 0), (grave(.4, 220, 70, .08), .9, 0), (bruit(.1, 1500, 9000) * env(.1, .0005, .014), .7, 0)), .8, .18)
    if nom == "choc_pierre": return mix(.6, (grave(.3, 330 * v, 120, .035), .8, 0), (bruit(.3, 700, 6000) * env(.3, .0005, .03), 1, 0), (grains(.5, 22, 1200, 6000, .007), .5, .05), (acier(.3, 1900, .04, 5), .2, 0))
    if nom == "choc_spectre": return mix(.8, (souffle(.7, 900 * v, 250, .12, .14, .15), 1, 0), (modes(.7, [310, 466, 622], [.4, .3, .2], [.2, .16, .12]), .5, 0))
    if nom == "arme": return mix(.3, (bruit(.25, 250, 1800) * env(.25, .01, .05), .6, 0), (acier(.28, 1500 * v, .05, 6), .5, .03))
    if nom == "armure": return mix(.22, (grains(.16, 7, 2200, 9000, .006), .7, 0), (acier(.2, 1700 * v * rng.uniform(.8, 1.3), .025, 6), .4, rng.uniform(0, .03)))
    if nom == "pas_neige": return mix(.32, (grains(.24, 46, 900, 5200, .005, np.hanning(100) + .05), 1, 0), (grave(.2, 105 * v, 52, .035), .7, 0), (bruit(.24, 400, 2200) * env(.24, .03, .05), .5, 0))
    if nom == "pas_pierre": return mix(.3, (grave(.2, 160 * v, 68, .03), 1, 0), (bruit(.12, 700, 3800) * env(.12, .001, .013), .7, 0), (grains(.18, 9, 1800, 6500, .004), .4, .03), (bruit(.1, 500, 2600) * env(.1, .002, .012), .3, .055))
    if nom == "pas_bois": return mix(.35, (modes(.3, [118 * v, 203 * v, 341 * v], [1, .6, .3], [.05, .035, .02]), 1, 0), (bruit(.1, 300, 2200) * env(.1, .001, .014), .6, 0))
    if nom == "alerte": return salle(mix(.9, (modes(.8, [392, 466, 784], [.5, .45, .2], [.3, .28, .1]) * np.minimum(1, T(.8) / .03), .8, 0), (grave(.5, 120, 48, .15), .8, 0)), 1.0, .3)
    if nom == "aigle": return salle(mix(1.3, (modes(1.2, [523, 784, 1046, 1568], [.4, .35, .2, .1], [.5, .45, .35, .25]) * np.minimum(1, T(1.2) / .08), .7, 0), (souffle(1.1, 300, 2600, .4, .25, .3), .4, 0)), 1.6, .4)
    if nom == "plainte":
        t = T(1.7); f = (205 * v) * (1 + .1 * np.sin(2 * np.pi * .7 * t) + .012 * np.sin(2 * np.pi * 5.2 * t)); p = 2 * np.pi * np.cumsum(f) / R
        x = sum(np.sin(k * p) / k * g for k, g in ((1, .6), (2, .9), (3, .7), (4, .3), (5, .35), (6, .15))) * .4 + .35 * bruit(1.7, 500, 2400)
        return salle(passe(x, 120, 2400) * cloche_env(1.7, .75, .42), 1.8, .5, 2500)
    if nom == "dissout": return salle(mix(1.8, (souffle(1.6, 3800, 300, .35, .4, .3), .9, 0), (grains(1.5, 90, 3000, 11000, .006, np.linspace(1, .05, 100)), .4, 0), (modes(1.5, [174, 261, 349], [.4, .3, .2], [.6, .5, .4]), .4, 0)), 1.4, .35)
    if nom == "parfaite": return salle(mix(1.3, (acier(1.2, 1560, .5), .4, 0), (modes(1.2, [880, 1320, 1760], [.4, .3, .15], [.5, .4, .3]), .4, .02), (souffle(.6, 2500, 500, .15, .1), .5, 0)), 1.2, .3)
    if nom == "charge": t = T(1.1); return mix(1.1, (passe(np.sin(2 * np.pi * np.cumsum(55 + 70 * t) / R) * .8 + .5 * bruit(1.1, 80, 600), 40, 900) * np.minimum(1, t / .9) ** 1.5 * np.minimum(1, (1.1 - t) / .08), 1, 0))
    if nom == "verrou": return mix(.12, (acier(.1, 1300 * v, .018, 5), .6, 0), (bruit(.04, 1500, 7000) * env(.04, .0005, .006), .6, 0))
    # le jeu parle : clic, étape, quête, sceau, erreur, niveau
    if nom == "clic": return mix(.16, (modes(.14, [420, 930], [.8, .3], [.022, .012]), 1, 0), (bruit(.03, 800, 5000) * env(.03, .0005, .004), .5, 0))
    def corde(hz, s=1.8, c=.55): return modes(s, hz * np.arange(1, 9), 1 / np.arange(1, 9) ** 1.25, c / np.arange(1, 9) ** .6, .001) * np.minimum(1, T(s) / .004)
    if nom == "etape": return salle(mix(1.6, (corde(293.7), .6, 0), (corde(440), .6, .13)), 1.8, .35)
    if nom == "quete": return salle(mix(2.4, (corde(146.8, 2.2, .9), .8, 0), (corde(293.7, 2, .7), .5, .16), (corde(349.2, 2, .7), .5, .32), (grave(1.0, 90, 45, .3), .5, 0)), 2.2, .4)
    if nom == "erreur": return mix(.7, (corde(110, .65, .16), .8, 0), (corde(116.5, .65, .16), .8, .02))
    if nom == "niveau": return salle(mix(2.4, *[(corde(h, 1.9, .7), .5, .11 * i) for i, h in enumerate((293.7, 349.2, 440, 587.3))]), 2.2, .45)
    if nom == "sceau": # la pierre se fend, puis la cloche libérée
        fente = mix(1.8, (grave(1.5, 95, 30, .5), 1, .1), (bruit(1.4, 90, 2600) * env(1.4, .004, .22), .9, .1), (grains(1.6, 90, 700, 6500, .012, np.linspace(1, .05, 100)), .6, .08), (bruit(.05, 1500, 9000) * env(.05, .0005, .01), .7, .1))
        glas = modes(3.4, [146.8, 293.7, 349.4, 440, 587, 804, 1090], [.5, .7, .45, .3, .35, .2, .12], [1.6, 1.2, .9, .7, .6, .35, .2])
        return salle(mix(4.0, (fente, 1, 0), (glas, .4, .55)), 2.6, .4)
    raise KeyError(nom)
SONS = {"pas_neige": 5, "pas_pierre": 5, "pas_bois": 4, "armure": 5, "lame": 4, "hache": 3, "touche": 4, "blesse": 2, "garde": 3, "parade": 3, "brise": 2, "degaine": 2, "rengaine": 2, "choc_chair": 3, "choc_cuir": 2, "choc_maille": 2, "choc_plaque": 3, "choc_pierre": 3, "choc_spectre": 2, "arme": 3,
        "esquive": 2, "roulade": 2, "alerte": 1, "aigle": 1, "plainte": 3, "dissout": 2, "parfaite": 1, "charge": 1, "verrou": 1, "clic": 1, "etape": 1, "quete": 1, "erreur": 1, "niveau": 1, "sceau": 1}
# ---- ambiances : boucles de 20 s sans couture (la fin est fondue dans le début), en stéréo
def lent(s, pas): k = rng.random(int(s / pas) + 3); x = np.arange(int(s * R)) / R / pas; i = x.astype(int); f = x - i; f = f * f * (3 - 2 * f); return k[i] * (1 - f) + k[i + 1] * f
def vent(s, bas=90, haut=600, siffle=.25): return bruit(s, bas, haut) * (.25 + .75 * lent(s, 3.1)) + siffle * passe(bruit(s, 700, 1300), 800, 1100, 3) * lent(s, 2.3) ** 3
def semer(s, x, faire, n, part): # événements posés au hasard, jamais au bord
    for q in rng.uniform(.04, .82, n):
        y = faire(); i = int(q * s * R); y = y[:len(x) - i]; x[i:i + len(y)] += part * rng.uniform(.4, 1) * y
def goutte(): return salle(modes(.25, [rng.uniform(900, 2100)], [1], [.03]) * np.minimum(1, T(.25) / .002), 1.6, .6, 4000)
def feu(s, n): return .5 * bruit(s, 60, 420) * (.6 + .4 * lent(s, .4)) + .9 * grains(s, n, 1200, 8000, .003) + .5 * grains(s, n // 9, 300, 2500, .014)
def ambiance(nom, s=23.0):
    if nom == "neige": x = vent(s) * .9
    elif nom == "tempete": x = vent(s, 110, 900, .6) * 1.1
    elif nom == "nef": x = .35 * passe(vent(s, 60, 300, .1), 50, 500); semer(s, x, lambda: salle(modes(3, [196, 233, 392], [.3, .25, .15], [1.1, .9, .6]) * np.minimum(1, T(3) / .02), 2.5, .6), 2, .10); semer(s, x, goutte, 4, .10)
    elif nom == "grotte": x = .5 * bruit(s, 35, 170) * (.6 + .4 * lent(s, 4)); semer(s, x, goutte, 15, .22); semer(s, x, lambda: salle(grains(.7, 14, 500, 3500, .01), 1.5, .6), 3, .2)
    elif nom == "cristal": x = .4 * bruit(s, 35, 150); semer(s, x, goutte, 9, .2); semer(s, x, lambda: salle(modes(2.5, [1174, 1760, 2637], [.3, .2, .1], [.8, .6, .4]) * np.minimum(1, T(2.5) / .15), 2.5, .7), 5, .10)
    elif nom == "lave": x = .8 * bruit(s, 30, 130) * (.5 + .5 * lent(s, 2)) + .5 * feu(s, 260); semer(s, x, lambda: grave(.5, 120, 40, .1) * np.minimum(1, T(.5) / .02), 16, .3)
    elif nom == "cendre": x = .5 * vent(s, 70, 420, .15) + .5 * feu(s, 150) + .3 * bruit(s, 30, 110)
    elif nom == "celeste": x = .55 * vent(s, 120, 800, .35) + .6 * bruit(s, 200, 1800) * lent(s, 3.8) ** 2; semer(s, x, lambda: salle(son("plainte") * 0 + 0 if False else modes(1.2, [82, 123, 178], [.5, .3, .2], [.25, .2, .12]) * np.minimum(1, T(1.2) / .05), 1.2, .4), 3, .2)
    elif nom == "fantome": x = .7 * vent(s, 70, 380, .5); semer(s, x, lambda: son("plainte"), 3, .16)
    elif nom == "surreel": t = T(s); x = .35 * sum(np.sin(2 * np.pi * f * t + 1.5 * np.sin(2 * np.pi * t / p)) for f, p in ((55, 7.6), (82.5, 11.5), (110.7, 5.75), (165.4, 23))) * (.5 + .5 * lent(s, 4)) * .5 + .3 * vent(s, 200, 900, .5); semer(s, x, lambda: son("dissout"), 2, .10)
    n = int(3 * R); f = np.sin(np.linspace(0, np.pi / 2, n)); tete = x[:n] * f + x[-n:] * f[::-1]; return np.concatenate([tete, x[n:-n]])
AMB = ["neige", "tempete", "nef", "grotte", "cristal", "lave", "cendre", "celeste", "fantome", "surreel"]
def ecrire(x, chemin, pic, canaux=1, debit="64k"):
    x = np.asarray(x); x = x - x.mean(axis=0); x = x / np.abs(x).max() * pic
    if canaux == 1: k = int(.004 * R); x[-k:] *= np.linspace(1, 0, k)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(R), "-ac", str(canaux), "-i", "-", "-c:a", "libvorbis", "-b:a", debit, chemin], input=x.astype(np.float32).tobytes(), check=True)
if __name__ == "__main__":
    quoi = sys.argv[1] if len(sys.argv) > 1 else "tout"
    os.makedirs("audio/sons", exist_ok=True); os.makedirs("audio/ambiance", exist_ok=True)
    if quoi != "ambiances":
        for nom, n in SONS.items():
            for i in range(n): rng = np.random.default_rng(zlib.crc32(f"{nom}{i}".encode())); ecrire(np.tanh(1.3 * (lambda y: y / np.abs(y).max())(son(nom))), f"audio/sons/{nom}_{i}.ogg", .89)
    if quoi != "sons":
        for nom in AMB:
            v = []
            for c in range(2): rng = np.random.default_rng(zlib.crc32(f"{nom}{c}".encode())); v.append(ambiance(nom))
            g = np.stack([v[0] + .35 * v[1], v[1] + .35 * v[0]], 1); g /= np.sqrt((g ** 2).mean()) * 9; ecrire(np.tanh(g), f"audio/ambiance/{nom}.ogg", .7, 2, "80k")
