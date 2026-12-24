"""Mailles, fumée et sol fendu. python3 tools/make_effets.py  ->  textures/maille_c, maille_n, fumee, fissures.webp"""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, distance_transform_edt
D = "textures/"
ecrire = lambda n, a, m=None: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype("uint8"), m).save(D + n + ".webp", quality=94, method=6, exact=True)
t, N = 1024, 14
y, x = np.mgrid[0:t, 0:t] / t * N
h = np.zeros((t, t))
# anneaux enlacés, un rang sur deux penché dans l'autre sens
for rang in range(-1, 2 * N + 2):
    pour = 1 if rang % 2 else -1
    cy, cx0 = rang * .5, (rang % 2) * .5
    cx = np.round(x - cx0) + cx0
    for d in (-1, 0, 1):
        u, v = x - cx - d, y - cy
        if rang in (-1, 2 * N, 2 * N + 1): pass
        r = np.hypot(u, v * 1.08)
        fil = np.sqrt(np.clip(1 - ((r - .47) / .125) ** 2, 0, 1))
        z = np.where(fil > 0, .45 + .38 * fil + .34 * pour * u + .12 * v, 0)
        h = np.maximum(h, z * (fil > 0))
g = gaussian_filter(h, 1.2, mode="wrap")
dx, dy = [(np.roll(g, -1, a) - np.roll(g, 1, a)) * 9 for a in (1, 0)]
nz = 1 / np.sqrt(dx ** 2 + dy ** 2 + 1)
ecrire("maille_n", np.dstack([.5 - .5 * dx * nz, .5 + .5 * dy * nz, .5 + .5 * nz]))
rg = np.random.default_rng(4); s = gaussian_filter(rg.normal(size=(t, t)), 40, mode="wrap"); s = (s - s.min()) / (s.max() - s.min())
c = np.clip(.05 + .95 * g ** 1.25, 0, 1) * (.75 + .4 * s)
ecrire("maille_c", np.dstack([c * (1 + .10 * (s > .6)), c * .985, c * .97]))


def nuage(t, graine, base=4):
    rg = np.random.default_rng(graine); a = 0
    for o in range(6):
        k = base * 2 ** o; q = np.asarray(Image.fromarray(rg.random((k, k)).astype("f4")).resize((t, t), Image.BICUBIC)); a = a + q * .56 ** o
    return (a - a.min()) / (a.max() - a.min())


# quatre bouffées de fumée, 2 x 2
f = np.zeros((1024, 1024, 4)); f[..., :3] = 1
Y, X = np.mgrid[0:512, 0:512] / 255.5 - 1
for i in range(4):
    a, b, w = nuage(512, i + 1), nuage(512, i + 20, 3), nuage(512, i + 40, 3)
    r = np.hypot(X + (b - .5) * .55, Y + (w - .5) * .55)
    m = np.clip((.80 - r) / .75, 0, 1) ** 1.1 * np.clip((a - .28) * 2.3, 0, 1) * np.clip((1 - np.hypot(X, Y)) * 6, 0, 1)
    o = (slice(512 * (i // 2), 512 * (i // 2) + 512), slice(512 * (i % 2), 512 * (i % 2) + 512))
    f[o + (3,)] = m; f[o + (slice(0, 3),)] = (.62 + .38 * np.clip(a - np.roll(a, 14, 0) + .5, 0, 1))[..., None]
ecrire("fumee", f, "RGBA")
# sol fendu : R = fente, G = proximité (chaleur), A = tout
t = 1024; img = np.zeros((t, t), bool); rg = np.random.default_rng(12)


def fente(p, a, l, ep):
    while l > 0 and ep > .4:
        a += rg.normal() * .28; q = p + 9 * np.array([np.cos(a), np.sin(a)])
        for s in np.linspace(0, 1, 10):
            u, v = p * (1 - s) + q * s; e = int(np.ceil(ep)); i, j = int(v), int(u)
            if 8 < i < t - 8 and 8 < j < t - 8: img[max(0, i - e // 2):i + (e + 1) // 2, max(0, j - e // 2):j + (e + 1) // 2] = True
        if rg.random() < .10: fente(q, a + rg.choice([-1, 1]) * rg.uniform(.4, 1.1), l * rg.uniform(.3, .6), ep * .65)
        p, l, ep = q, l - 9, ep * .975
for i in range(11): fente(np.array([512., 512.]), i / 11 * 6.283 + rg.normal() * .2, rg.uniform(230, 470), rg.uniform(7, 11))
Y, X = np.mgrid[0:t, 0:t]
for r0, l in ((95, 9), (190, 6)):  # anneaux brisés
    for a0 in np.linspace(0, 6.283, l, endpoint=False):
        if rg.random() < .8:
            p = 512 + r0 * np.array([np.cos(a0), np.sin(a0)]); fente(p, a0 + 1.7, r0 * .7, 5)
d = distance_transform_edt(~img); fen = np.clip(1.6 - d, 0, 1); ch = np.exp(-d / 13); R = np.hypot(X - 512, Y - 512) / 512; bord = np.clip((1 - R) * 3, 0, 1)
ecrire("fissures", np.dstack([gaussian_filter(fen, .7), ch, np.exp(-d / 40) * bord, np.clip(np.maximum(fen, ch * .55) * bord, 0, 1)]), "RGBA")
