"""Matières du jeu : RVB = dessin sans lumière cuite (relatif, la teinte vient de chaque pièce), A = hauteur
(creux/bosse, d'où l'occlusion et la rugosité). _n = relief. Usage : python3 tools/make_textures.py"""
import numpy as np, os
from PIL import Image
S, D = "../vorakh-monde/img/", "textures/"
os.makedirs(D, exist_ok=True)


def lire(n, t=1024): return np.asarray(Image.open(S + n).convert("RGB").resize((t, t), Image.LANCZOS)).astype(float) / 255
def flou(a, s):  # flou gaussien périodique
    f = np.fft.fftfreq(a.shape[0])[:, None] ** 2 + np.fft.fftfreq(a.shape[1])[None] ** 2
    return np.real(np.fft.ifft2(np.fft.fft2(a, axes=(0, 1)) * np.exp(-2 * np.pi ** 2 * s * s * (f if a.ndim == 2 else f[..., None])), axes=(0, 1)))
def norme(a, lo=2, hi=98):
    p, q = np.percentile(a, lo), np.percentile(a, hi)
    return np.clip((a - p) / (q - p), 0, 1)
def bruit(t, base, octaves, graine, gain=.5, etire=(1, 1)):
    r = np.random.default_rng(graine); fx, fy = np.fft.fftfreq(t) * t, np.fft.fftfreq(t) * t
    k = np.hypot(fx[:, None] * etire[0], fy[None] * etire[1])
    s = np.fft.fft2(r.normal(size=(t, t))) * np.where((k >= base) & (k < base * 2 ** octaves), 1 / np.maximum(k, 1) ** (1 + 2 * (1 - gain) - .6), 0)
    return norme(np.real(np.fft.ifft2(s)), .5, 99.5)
def cellules(t, n, graine):  # distances aux deux plus proches germes, périodique
    p = np.random.default_rng(graine).random((n, 2)) * t; y, x = np.mgrid[0:t, 0:t]
    a = np.full((t, t), 1e9); b = a.copy()
    for q in p:
        dx, dy = np.abs(x - q[0]), np.abs(y - q[1]); d = np.hypot(np.minimum(dx, t - dx), np.minimum(dy, t - dy))
        b = np.where(d < a, a, np.minimum(b, d)); a = np.minimum(a, d)
    return a, b
def relief(h, force):
    gx, gy = np.roll(h, -1, 1) - np.roll(h, 1, 1), np.roll(h, -1, 0) - np.roll(h, 1, 0)
    n = np.dstack([-gx * force, gy * force, np.ones_like(h)]); return n / np.linalg.norm(n, axis=2, keepdims=True) * .5 + .5
def ecrire(n, a, mode=None): Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype("uint8"), mode).save(D + n + ".webp", quality=94, method=6, exact=True)


for n, source, couleur in [("moellon",) * 2 + (.5,), ("roche",) * 2 + (.5,), ("bois",) * 2 + (.2,)]:
    a = lire(source + ".webp"); l = a @ [.3, .59, .11]
    d = l / np.maximum(flou(l, 90), .02)
    c = a / np.maximum(l, .02)[..., None]; c = 1 + (c / c.mean((0, 1)) - 1) * couleur
    h = norme(flou(l, 2) / np.maximum(flou(l, 60), .02))
    ecrire(n, np.dstack([d[..., None] ** 1.05 * .72 * c, h]))
    Image.open(S + source + "_n.webp").convert("RGB").save(D + n + "_n.webp", quality=94, method=6)
m = lire("metal.webp", 512) @ [.3, .59, .11]; d = m / np.maximum(flou(m, 40), .02); usure = bruit(512, 3, 5, 4)
h = np.clip(.75 * norme(d) + .35 * usure, 0, 1)
ecrire("metal", np.dstack([np.dstack([d * .72] * 3), h])); ecrire("metal_n", relief(flou(h, .7), 2.2))
r = bruit(512, 4, 4, 11, .5, (1, 2.4)); g = bruit(512, 60, 2, 12)
h = np.clip(.8 * r + .2 * g, 0, 1); ecrire("neige", np.dstack([np.dstack([.68 + .08 * h] * 3), h])); ecrire("neige_n", relief(flou(h, 1), 5))
r, g = bruit(512, 5, 6, 21), bruit(512, 50, 3, 22)
h = np.clip(.6 * r + .4 * g, 0, 1); ecrire("enduit", np.dstack([np.dstack([.58 + .26 * h] * 3), h])); ecrire("enduit_n", relief(flou(h, .8), 5))
# masque commun : grandes taches, grain, fissures
a, b = cellules(512, 34, 5); w = bruit(512, 3, 5, 6)
f = np.clip(1 - (b - a + (bruit(512, 20, 3, 7) - .5) * 5) / 2.6, 0, 1) * (w > .5) * np.clip((w - .5) * 6, 0, 1)
ecrire("masques", np.dstack([bruit(512, 2, 7, 8), bruit(512, 24, 4, 9), f]))
# personnages (512, un motif = 31 cm) : _c = usure peinte, relative à la teinte du modèle ; _n = relief
t = 512; y, x = np.mgrid[0:t, 0:t] / t * 2 * np.pi
def perso(n, ton, h, force, chaud=0.): ecrire(n + "_c", ton[..., None] * (1 + (ton - ton.mean())[..., None] * chaud * np.array([1, .1, -.7]))); ecrire(n + "_n", relief(flou(h, .7), force))
def craquelures(n, g, seuil=.5, large=1.4):
    a, b = cellules(t, n, g); return np.clip(1 - np.abs(b - a + (bruit(t, 14, 4, g + 1) - .5) * 5) / large, 0, 1) * np.clip((bruit(t, 2, 4, g + 2) - seuil) * 5, 0, 1)
trame = np.where(np.sin(x * 40) * np.sin(y * 40) > 0, np.abs(np.sin(x * 40)), np.abs(np.sin(y * 40)))
froisse = 1 - np.abs(bruit(t, 3, 5, 31) * 2 - 1); tache = bruit(t, 2, 6, 40); use = np.clip((bruit(t, 5, 6, 41) - .62) * 4, 0, 1)
fil = np.clip(1 - np.abs(((y / 2 / np.pi * 512 + 6 * np.sin(x * 2)) % 171) - 85) / 1.2, 0, 1); point = fil * (np.sin(x * 48) > -.2)
perso("tissu", .58 + .15 * tache + .10 * trame + .09 * use + .10 * froisse - .28 * fil + .34 * point, trame * .10 + froisse * .9 + point * .10 - fil * .10, 3.6, .3)
a, b = cellules(t, 1500, 32); grain = norme(b - a); cr = craquelures(40, 33); use = np.clip((bruit(t, 4, 6, 43) - .60) * 4, 0, 1)
perso("cuir", .56 + .14 * bruit(t, 2, 6, 44) + .10 * grain + .20 * use - .22 * cr, grain * .10 + bruit(t, 4, 4, 45) * .5 - cr * .22, 3.4, .7)
a, b = cellules(t, 3000, 34); pore = norme(b - a); marbre = bruit(t, 3, 5, 46)
perso("peau", .71 + .07 * marbre + .05 * pore - .05 * np.clip((bruit(t, 14, 3, 47) - .72) * 6, 0, 1), pore * .05 + bruit(t, 8, 4, 35) * .16, 3.)
rouge = np.clip((bruit(t, 4, 4, 48) - .5) * 2, 0, 1)[..., None]; im = np.asarray(Image.open(D + "peau_c.webp")) / 255.; ecrire("peau_c", im * (1 + rouge * np.array([.02, -.035, -.035])))
rg = np.random.default_rng(36); s = np.zeros((t, t))
for _ in range(520):
    p, an, L = rg.random(2) * t, rg.normal(.5, .6), rg.exponential(50) + 8
    k = np.arange(0, L, .5); s[(p[0] + np.sin(an) * k).astype(int) % t, (p[1] + np.cos(an) * k).astype(int) % t] = rg.random()
s = norme(flou(s, .6), 0, 99.8); bosse = bruit(t, 4, 3, 37); sale = np.clip((bruit(t, 3, 7, 49) - .50) * 3, 0, 1); rouille = np.clip((bruit(t, 4, 7, 50) - .75) * 5, 0, 1)
c = (.74 + .10 * bosse + .30 * s - .24 * sale)[..., None] * (1 - rouille[..., None]) + rouille[..., None] * np.array([.42, .235, .13]) * (.7 + .6 * bruit(t, 30, 3, 57)[..., None])
ecrire("acier_c", c); ecrire("acier_n", relief(flou(bosse * .9 - s * .12 + rouille * bruit(t, 40, 3, 58) * .3, .8), 1.7))
ecrire("acier_r", np.dstack([np.clip(.50 + .16 * bruit(t, 3, 6, 38) + .30 * sale + .45 * rouille + .15 * s, 0, 1)] * 3))
cr = craquelures(30, 70, .4, 1.8); perso("os", .60 + .24 * bruit(t, 2, 6, 71) + .08 * bruit(t, 40, 3, 72) - .36 * cr, bruit(t, 6, 5, 73) * .4 - cr * .22, 5., .5)
Image.open(S + "rameau.webp").save(D + "rameau.webp", quality=92, exact=True)


# pierre de taille : assises réglées, blocs inégaux, arêtes émoussées, éclats ; et pierre lisse pour les encadrements et les sols
def assises(t=1024, rangs=8):
    g = np.random.default_rng(51); y, x = np.mgrid[0:t, 0:t].astype(float)
    vague = (bruit(t, 6, 4, 52) - .5) * 9; y2 = (y + vague) % t; x2 = (x + np.roll(vague, 300, 0)) % t
    pas = t / rangs; r = (y2 // pas).astype(int) % rangs
    bord, bloc = np.full((t, t), 1e9), np.zeros((t, t))
    for k in range(rangs):
        n = int(g.integers(4, 6)); w = g.uniform(.75, 1.35, n); w = np.concatenate([[0], np.cumsum(w / w.sum())]) * t; d = g.uniform(0, t)
        u = (x2 + d) % t; i = np.clip(np.searchsorted(w, u, "right") - 1, 0, n - 1); m = r == k
        dv = np.minimum(y2 % pas, pas - y2 % pas); dh = np.minimum(u - w[i], w[i + 1] - u)
        bord = np.where(m, np.minimum(dv, dh), bord); bloc = np.where(m, i + k * 10, bloc)
    v = g.random(200)[bloc.astype(int)]
    return bord, v
b, v = assises(); fin = bruit(1024, 10, 6, 53); gros = bruit(1024, 3, 5, 54); piq = np.clip((bruit(1024, 40, 3, 55) - .66) * 5, 0, 1)
arete = 5 + 10 * np.clip(bruit(1024, 12, 4, 56) - .45, 0, 1) * 3
h = np.clip(b / arete, 0, 1) ** .6 * (.62 + .16 * v + .20 * fin + .10 * gros) - .22 * piq * (b > 6)
h = norme(h, .1, 99.9); ton = (.50 + .16 * v + .13 * gros + .10 * fin) * (.45 + .55 * np.clip(b / 7, 0, 1)) - .10 * piq
ch = 1 + (v - .5)[..., None] * np.array([.10, 0, -.12])
ecrire("taille", np.dstack([ton[..., None] * ch, h])); ecrire("taille_n", relief(flou(h, .9), 9))
a, bb = cellules(512, 26, 61); fil = np.clip(1 - np.abs(bb - a + (bruit(512, 12, 4, 62) - .5) * 8) / 1.6, 0, 1) * (bruit(512, 2, 3, 63) > .58)
fin, gros, piq = bruit(512, 8, 6, 64), bruit(512, 2, 5, 65), np.clip((bruit(512, 30, 3, 66) - .68) * 5, 0, 1)
h = np.clip(.45 * fin + .4 * gros + .15 - .35 * piq - .5 * flou(fil, .6), 0, 1)
ecrire("pierre", np.dstack([np.dstack([.56 + .14 * gros + .12 * fin - .14 * piq - .22 * fil] * 3), h])); ecrire("pierre_n", relief(flou(h, .8), 5.5))
