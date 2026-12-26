# Simule une explosion dans le vide (fluide 3D), puis la range en planche d'images : R chaleur, V fumée éclairée, B opacité.
# usage : python3 outils/feu.py graine sortie.npy [grille] [images]
import sys, numpy as np
from scipy import fft
from scipy.ndimage import map_coordinates, gaussian_filter
from concurrent.futures import ThreadPoolExecutor
g, out = int(sys.argv[1]), sys.argv[2]; N = int(sys.argv[3]) if len(sys.argv) > 3 else 128; IM = int(sys.argv[4]) if len(sys.argv) > 4 else 32
R = np.random.default_rng(g); f4 = np.float32; ax = (np.arange(N, dtype=f4) - N / 2 + .5) / (N / 2); X, Y, Z = np.meshgrid(ax, ax, ax, indexing='ij'); G = np.stack(np.meshgrid(*[np.arange(N, dtype=f4)] * 3, indexing='ij')); pool = ThreadPoolExecutor(4)
def bruit(s): b = gaussian_filter(R.standard_normal((N, N, N)).astype(f4), s, mode='wrap'); return b / b.std()
rad = np.sqrt(X * X + Y * Y + Z * Z) + 1e-5
b = bruit(N / 14) * .55 + bruit(N / 30) * .33 + bruit(N / 64) * .22
T = np.zeros((N,) * 3, f4)
for i in range(9): # plusieurs foyers : la boule n'est jamais ronde
    c = R.standard_normal(3); c = c / np.linalg.norm(c) * R.uniform(.02, .15); r = R.uniform(.07, .13); d = np.sqrt((X - c[0]) ** 2 + (Y - c[1]) ** 2 + (Z - c[2]) ** 2); T = np.maximum(T, np.clip((r * (1 + .35 * b) - d) / .03, 0, 1))
D = T.copy(); force = 8.4 * np.clip(1 + .75 * bruit(N / 13), .05, 3); U = np.stack([X, Y, Z]) / rad * force * np.exp(-(rad / .26) ** 2) * np.clip(rad / .05, 0, 1); U += np.stack([bruit(N / 24) * 1.6 + bruit(N / 50) * 2.2 for _ in range(3)]) * np.exp(-(rad / .3) ** 2)
k = fft.fftfreq(N).astype(f4) * 2 * np.pi; kz = fft.rfftfreq(N).astype(f4) * 2 * np.pi; K = np.stack(np.meshgrid(k, k, kz, indexing='ij')); S = np.sin(K); S2 = (S ** 2).sum(0); S2[S2 < 1e-6] = 1e9
grad = lambda a, i: (np.roll(a, -1, i) - np.roll(a, 1, i)) * .5
def bouger(q, dt): # aller, retour, correction : garde les détails fins
    P = G - U * (dt * N / 2); lire = lambda a, p: map_coordinates(a, p, order=1, mode='grid-wrap'); P2 = G + U * (dt * N / 2)
    def un(a): v = lire(a, P); e = lire(v, P2); w = v + .5 * (a - e); m = f4(.0); return np.clip(w, a.min() if a.min() < 0 else m, a.max())
    return list(pool.map(un, q))
def pression(div): # la divergence voulue : le gaz se dilate au début
    F = fft.rfftn(U, axes=(1, 2, 3), workers=4); p = (1j * S * F).sum(0) - fft.rfftn(div, workers=4); F += 1j * S * p / S2 * 1.0; return fft.irfftn(F, s=(N,) * 3, axes=(1, 2, 3), workers=4).astype(f4)
planche = []; L = np.array([.45, -.6, .66]); t = 0.; sub = 2
for im in range(IM):
    dt = .012 + .034 * (im / IM) ** .8
    for _ in range(sub):
        w = np.stack([grad(U[2], 1) - grad(U[1], 2), grad(U[0], 2) - grad(U[2], 0), grad(U[1], 0) - grad(U[0], 1)]); m = np.sqrt((w ** 2).sum(0)); n = np.stack([grad(m, i) for i in range(3)]); n /= np.sqrt((n ** 2).sum(0)) + 1e-6
        U = U + np.cross(n, w, axis=0).astype(f4) * dt * N * .11; U = pression(T * (46 * np.exp(-t * 6)) / (N / 2)); r = bouger([U[0], U[1], U[2], T, D], dt); U = np.stack(r[:3]) * f4(1 - 1.6 * dt); T, D = r[3], r[4]
        T = np.clip(T - dt * (.4 + 1.7 * T ** 3) * (.35 + .65 * np.clip(1.4 - D, 0, 1.4)), 0, 1); D *= f4(1 - dt * (.25 + 1.5 * (im / IM) ** 2)); t += dt
    d = D * 30 / N * np.clip(1.15 - rad ** 6, 0, 1); omb = np.exp(-gaussian_filter(np.cumsum(d[:, ::-1], 1)[:, ::-1], 1.2) * 1.1) # lumière venue du haut
    a = 1 - np.exp(-d * 1.5); tr = np.cumprod(1 - a, 2); tr = np.concatenate([np.ones((N, N, 1), f4), tr[:, :, :-1]], 2); feu = np.clip((T - .1) / .75, 0, 1) ** 2.1
    planche.append(np.stack([(feu * a * tr).sum(2) * 1.25, (omb * a * tr).sum(2), 1 - tr[:, :, -1] * (1 - a[:, :, -1])], -1).transpose(1, 0, 2)); print(im, round(t, 2), planche[-1].max((0, 1)).round(2), float((planche[-1][..., 2] > .05).mean().round(3)), flush=True)
np.save(out, np.array(planche, f4))
