"""Fabrique les sons d'explosion : python outils/boum.py  ->  sons/boum1..3.mp3 (chasseur) et sons/colosse1..2.mp3 (géant).
Claquement, corps saturé, grave qui descend, grondement qui roule, débris qui retombent, puis l'écho."""
import os, subprocess
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
R = 44100; ici = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../sons"); os.makedirs(ici, exist_ok=True)
def filtre(x, a, b=None): return sosfilt(butter(2, a if b is None else [a, b], "low" if b is None else "band", fs=R, output="sos"), x)
def boum(g, d, geant):
    n = int(d * R); t = np.arange(n) / R; r = np.random.default_rng(g); b = lambda: r.standard_normal(n); y = np.zeros(n)
    y += filtre(b(), 1500, 9000) * np.exp(-t * 55) * 1.6                                   # le claquement
    y += np.tanh(filtre(b(), 900) * np.exp(-t * (2.6 if geant else 6)) * 7) * .8            # le corps, saturé
    f = 22 + (75 if geant else 110) * np.exp(-t * (2.2 if geant else 7)); y += np.tanh(np.sin(2 * np.pi * np.cumsum(f) / R) * 2.2) * np.exp(-t * (.9 if geant else 2.8)) * 1.1  # le grave
    h = np.abs(filtre(b(), 7)); h /= h.max(); y += filtre(b(), 170) * h * np.exp(-t * (.55 if geant else 1.5)) * 9 * np.minimum(1, t * 6)  # le grondement qui roule
    for k in range(7 if geant else 1):                                                       # les coups qui suivent
        i = int((.18 + k * .3 + r.random() * .16) * R); m = n - i
        if m > 0: u = t[:m]; y[i:] += np.tanh(filtre(b()[:m], 500 + r.random() * 900) * np.exp(-u * 7) * 5) * (.55 if geant else .35) * (1 - k * .09)
    for k in range(70 if geant else 26):                                                     # les débris
        i = int((.15 + r.random() ** 1.6 * d * .7) * R); m = min(int(.12 * R), n - i)
        if m > 200: u = t[:m]; c = 700 + r.random() * 3800; y[i:i + m] += filtre(b()[:m], c * .8, c * 1.25) * np.exp(-u * (35 + r.random() * 50)) * r.random() * .5 * np.exp(-i / R * .5)
    e = int((2.4 if geant else 1.1) * R); ir = r.standard_normal(e) * np.exp(-np.arange(e) / R * (2.1 if geant else 5)); ir = filtre(ir, 1700); w = fftconvolve(y, ir)[:n]; y = y / np.abs(y).max() + .4 * w / np.abs(w).max()
    y = np.tanh(y * 1.7) * np.minimum(1, (d - t) / .5); return y / np.abs(y).max() * .95
for nom, g, d, k in [("boum1", 3, 2.4, 0), ("boum2", 8, 2.6, 0), ("boum3", 21, 2.2, 0), ("colosse1", 5, 7, 1), ("colosse2", 12, 7.5, 1)]:
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-b:a", "96k", os.path.join(ici, nom + ".mp3")], input=boum(g, d, k).astype("<f4").tobytes(), check=True)
