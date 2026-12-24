"""Cheval bai brun à taille réelle (1,65 m au garrot) : anatomie sculptée, crins, squelette et allures.
python3 tools/make_horse.py  ->  models/cheval.glb        (numpy, scipy, scikit-image)
Repère : mètres, y vers le haut, z vers la tête, x+ = côté gauche du cheval."""
import sys
import numpy as np
from pathlib import Path
from scipy.optimize import least_squares
from scipy.ndimage import gaussian_filter
from skimage.measure import marching_cubes
from glb import Glb

rng = np.random.default_rng(4)
VOX = float(sys.argv[1]) if len(sys.argv) > 1 else 0.0075

# ---------------- squelette (x, y, z)
B = [("racine", None, (0, 0, 0)), ("bassin", "racine", (0, 1.36, -.48)), ("dos", "bassin", (0, 1.38, -.08)), ("garrot", "dos", (0, 1.36, .30)),
     ("cou1", "garrot", (0, 1.42, .58)), ("cou2", "cou1", (0, 1.70, .84)), ("tete", "cou2", (0, 2.00, 1.09)), ("criniere1", "cou1", (0, 1.70, .66)), ("criniere2", "cou2", (0, 1.98, .92)),
     ("queue1", "bassin", (0, 1.49, -.80)), ("queue2", "queue1", (0, 1.30, -.93)), ("queue3", "queue2", (0, 1.04, -.97)), ("queue4", "queue3", (0, .78, -.98))]
for s, x in (("G", 1), ("D", -1)):
    B += [("oreille" + s, "tete", (x * .055, 2.085, 1.105)),
          ("epaule" + s, "garrot", (x * .15, 1.47, .40)), ("bras" + s, "epaule" + s, (x * .17, 1.12, .62)), ("avantbras" + s, "bras" + s, (x * .165, .93, .40)), ("canonA" + s, "avantbras" + s, (x * .15, .50, .43)), ("paturonA" + s, "canonA" + s, (x * .148, .215, .425)),
          ("cuisse" + s, "bassin", (x * .14, 1.30, -.60)), ("jambe" + s, "cuisse" + s, (x * .165, .98, -.42)), ("canonP" + s, "jambe" + s, (x * .145, .60, -.715)), ("paturonP" + s, "canonP" + s, (x * .145, .215, -.70))]
NAMES = [b[0] for b in B]
REST = {b[0]: np.array(b[2], float) for b in B}

# ---------------- volumes : (os0, os1, p0(y,z), p1(y,z), x0, x1, a0, a1, b0, b1, fondu)
# a = demi-épaisseur vue de profil, b = demi-largeur vue de face
V = []


def v(o0, o1, p0, p1, a0, a1, b0, b1, x0=0.0, x1=None, k=.05):
    V.append((o0, o1, np.array(p0, float), np.array(p1, float), x0, x0 if x1 is None else x1, a0, a1, b0, b1, k))


# tronc : poitrail, passage de sangle, côtes, flanc, croupe
v("garrot", "garrot", (1.225, .50), (1.205, .30), .305, .395, .195, .258, k=.07)
v("garrot", "dos", (1.205, .30), (1.195, -.06), .400, .362, .262, .312, k=.07)
v("dos", "bassin", (1.195, -.06), (1.265, -.40), .362, .328, .312, .282, k=.07)
v("bassin", "bassin", (1.265, -.40), (1.315, -.62), .328, .245, .270, .225, k=.07)
v("garrot", "garrot", (1.50, .42), (1.545, .28), .115, .085, .070, .062, k=.10)
v("garrot", "dos", (1.545, .28), (1.47, .02), .085, .075, .062, .10, k=.10)
v("bassin", "bassin", (1.485, -.40), (1.42, -.70), .125, .085, .13, .085, k=.08)
v("garrot", "garrot", (1.20, .70), (1.06, .60), .095, .105, .085, .080, .072, k=.035)
# encolure et tête
v("garrot", "cou1", (1.30, .50), (1.45, .665), .270, .225, .165, .128, k=.09)
v("cou1", "cou2", (1.45, .665), (1.70, .855), .225, .172, .128, .098, k=.06)
v("cou2", "tete", (1.70, .855), (1.93, 1.055), .172, .122, .098, .076, k=.05)
v("tete", "tete", (1.995, 1.125), (1.925, 1.215), .095, .100, .078, .088, k=.04)
v("tete", "tete", (1.925, 1.215), (1.80, 1.345), .100, .078, .080, .057, k=.04)
v("tete", "tete", (1.80, 1.345), (1.675, 1.455), .078, .060, .054, .047, k=.03)
v("tete", "tete", (1.665, 1.468), (1.640, 1.487), .066, .060, .058, .054, k=.025)
v("tete", "tete", (1.865, 1.165), (1.815, 1.205), .105, .092, .030, .028, .045, k=.03)
v("tete", "tete", (1.77, 1.255), (1.625, 1.425), .046, .034, .036, .034, k=.03)
v("tete", "tete", (1.600, 1.437), (1.592, 1.452), .032, .028, .036, .032, k=.02)
v("tete", "tete", (1.972, 1.212), (1.948, 1.243), .026, .024, .020, .020, .074, k=.022)
v("tete", "tete", (1.905, 1.225), (1.825, 1.310), .012, .008, .012, .008, .068, .054, k=.03)
v("tete", "tete", (1.655, 1.500), (1.640, 1.512), .024, .020, .019, .018, .036, k=.018)
# membre antérieur
v("epauleG", "epauleG", (1.42, .40), (1.17, .58), .115, .125, .060, .078, .125, .150, k=.07)
v("epauleG", "brasG", (1.17, .58), (1.02, .44), .115, .115, .075, .078, .150, .155, k=.06)
v("brasG", "avantbrasG", (1.03, .40), (.90, .405), .115, .092, .062, .066, .160, .160, k=.05)
v("avantbrasG", "avantbrasG", (.90, .410), (.60, .432), .086, .047, .064, .044, .160, .151, k=.03)
v("avantbrasG", "canonAG", (.555, .438), (.480, .438), .046, .042, .044, .038, .150, k=.025)
v("canonAG", "canonAG", (.455, .440), (.250, .436), .0285, .027, .0265, .0265, .149, k=.02)
v("canonAG", "canonAG", (.455, .408), (.245, .404), .016, .017, .014, .015, .149, k=.018)
v("canonAG", "paturonAG", (.222, .428), (.205, .428), .038, .038, .034, .034, .148, k=.02)
v("paturonAG", "paturonAG", (.190, .432), (.110, .468), .030, .032, .029, .034, .148, k=.02)
v("paturonAG", "paturonAG", (.090, .474), (.018, .492), .044, .060, .046, .058, .148, k=.010)
# membre postérieur
v("bassin", "cuisseG", (1.33, -.58), (1.16, -.66), .185, .170, .085, .088, .145, .145, k=.07)
v("cuisseG", "cuisseG", (1.24, -.54), (1.02, -.45), .175, .120, .085, .076, .150, .160, k=.07)
v("cuisseG", "cuisseG", (1.12, -.72), (.92, -.66), .105, .075, .066, .056, .130, .145, k=.06)
v("cuisseG", "jambeG", (1.00, -.455), (.90, -.520), .108, .095, .070, .064, .162, .158, k=.05)
v("jambeG", "jambeG", (.90, -.520), (.68, -.675), .092, .047, .062, .036, .158, .146, k=.035)
v("jambeG", "canonPG", (.645, -.700), (.545, -.718), .050, .041, .038, .034, .145, k=.025)
v("jambeG", "canonPG", (.715, -.735), (.640, -.752), .016, .020, .015, .019, .145, k=.05)
v("canonPG", "canonPG", (.530, -.712), (.250, -.698), .0320, .0285, .0270, .0270, .145, k=.02)
v("canonPG", "canonPG", (.560, -.752), (.245, -.733), .017, .017, .015, .015, .145, k=.018)
v("canonPG", "paturonPG", (.222, -.705), (.205, -.705), .039, .039, .035, .035, .145, k=.02)
v("paturonPG", "paturonPG", (.190, -.700), (.110, -.662), .030, .032, .029, .034, .145, k=.02)
v("paturonPG", "paturonPG", (.090, -.656), (.018, -.638), .044, .059, .044, .056, .145, k=.010)
# creux qui dessinent les muscles : (p0, p1, x, rayon, profondeur)
CUT = [((1.60, .50), (1.22, .73), .150, .026, .017), ((1.40, .27), (1.06, .22), .275, .035, .016), ((1.46, -.30), (1.20, -.35), .285, .06, .024), ((1.28, -.42), (1.04, -.30), .255, .045, .020),
       ((1.36, -.74), (.96, -.60), .225, .016, .016), ((1.44, -.52), (1.16, -.50), .235, .020, .013), ((1.12, .52), (.95, .33), .235, .018, .017), ((1.36, .47), (1.16, .47), .225, .028, .009), ((1.18, .56), (1.02, .47), .225, .024, .008),
       ((1.24, .20), (1.05, .28), .270, .020, .010), ((.90, .425), (.62, .438), .212, .010, .009), ((.86, .385), (.64, .405), .218, .008, .007), ((.90, -.56), (.70, -.68), .212, .011, .010), ((.94, -.48), (.74, -.62), .215, .009, .007),
       ((1.86, .97), (1.50, .74), .118, .016, .016), ((1.80, .90), (1.62, .62), .110, .020, .008), ((1.52, .74), (1.42, .62), .15, .02, .010),
       ((1.985, 1.16), (1.96, 1.18), .098, .022, .014), ((1.90, 1.28), (1.73, 1.41), .066, .012, .011), ((1.84, 1.255), (1.72, 1.36), .062, .010, .008), ((1.895, 1.262), (1.905, 1.235), .092, .010, .008),
       ((1.634, 1.505), (1.654, 1.508), .058, .0120, .034), ((1.612, 1.500), (1.640, 1.425), .056, .0045, .013), ((1.93, 1.13), (1.80, 1.12), .070, .018, .012)]
# veines et côtes : bourrelets fins
RELIEF = [((1.30, .10), (.98, .06), .315, .022, .005), ((1.32, .00), (.98, -.05), .322, .022, .005), ((1.32, -.10), (1.00, -.16), .318, .022, .005), ((1.84, 1.27), (1.76, 1.325), .070, .004, .004), ((1.80, 1.30), (1.72, 1.40), .062, .0035, .003),
          ((.88, .44), (.60, .455), .222, .004, .003), ((.98, .10), (.99, -.24), .24, .006, .004), ((1.955, 1.232), (1.965, 1.262), .090, .006, .007)]


def segment(p, y0, z0, x0, y1, z1, x1):
    ax = np.array([x1 - x0, y1 - y0, z1 - z0])
    L = max(ax @ ax, 1e-9)
    t = np.clip(((p[..., 0] - x0) * ax[0] + (p[..., 1] - y0) * ax[1] + (p[..., 2] - z0) * ax[2]) / L, 0, 1)
    return t, p[..., 0] - x0 - t * ax[0], p[..., 1] - y0 - t * ax[1], p[..., 2] - z0 - t * ax[2]


def volume(p, q):
    _, _, p0, p1, x0, x1, a0, a1, b0, b1, _ = q
    t, dx, dy, dz = segment(p, p0[0], p0[1], x0, p1[0], p1[1], x1)
    a = a0 + (a1 - a0) * t
    b = b0 + (b1 - b0) * t
    r2 = (dx / b) ** 2 + (dy * dy + dz * dz) / (a * a)
    k0 = np.sqrt(r2 + 1e-9)
    k1 = np.sqrt((dx / (b * b)) ** 2 + (dy * dy + dz * dz) / a ** 4 + 1e-9)
    return k0 * (k0 - 1) / k1, t


def corps(p):
    """p : x >= 0 (symétrie)."""
    d = None
    for q in V:
        e, _ = volume(p, q)
        if d is None:
            d = e
            continue
        k = q[10]
        h = np.maximum(k - np.abs(d - e), 0) / k
        d = np.minimum(d, e) - h * h * h * k / 6
    for p0, p1, x, r, prof in CUT:
        _, dx, dy, dz = segment(p, p0[0], p0[1], x, p1[0], p1[1], x)
        d = d + prof * np.exp(-(dx * dx + dy * dy + dz * dz) / (2 * r * r))
    for p0, p1, x, r, prof in RELIEF:
        _, dx, dy, dz = segment(p, p0[0], p0[1], x, p1[0], p1[1], x)
        d = d - prof * np.exp(-(dx * dx + dy * dy + dz * dz) / (2 * r * r))
    return np.maximum(d, -(p[..., 1] - .004))


def bruit(p, f, seed):
    """Bruit de valeur lissé, 0..1."""
    r = np.random.default_rng(seed)
    g = gaussian_filter(r.random((48, 48, 48)), .8, mode="wrap")
    g = (g - g.min()) / (g.max() - g.min())
    q = (p * f) % 48
    i = np.floor(q).astype(int)
    w = q - i
    w = w * w * (3 - 2 * w)
    out = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                out = out + g[(i[..., 0] + a) % 48, (i[..., 1] + b) % 48, (i[..., 2] + c) % 48] * np.where(a, w[..., 0], 1 - w[..., 0]) * np.where(b, w[..., 1], 1 - w[..., 1]) * np.where(c, w[..., 2], 1 - w[..., 2])
    return out


S = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
mix = lambda a, b, t: a + (b - a) * np.clip(t, 0, 1)[..., None]


def maillage():
    ax = [np.arange(-2 * VOX, .42, VOX), np.arange(-.01, 2.14, VOX), np.arange(-1.02, 1.62, VOX)]
    d = np.empty([len(a) for a in ax], "float32")
    Y, Z = np.meshgrid(ax[1], ax[2], indexing="ij")
    for i, x in enumerate(ax[0]):
        d[i] = corps(np.stack([np.full_like(Y, abs(x)), Y, Z], -1))
    full = np.concatenate([d[:2:-1], d[2:]], 0)  # miroir autour de x = 0
    p, f, _, _ = marching_cubes(full, 0.0)
    n0 = d.shape[0] - 3
    p = p * VOX + [-n0 * VOX, ax[1][0], ax[2][0]]
    e = .003
    q = np.abs(p * [1, 0, 0]) + p * [0, 1, 1]
    n = np.stack([corps(q + np.eye(3)[k] * e) - corps(q - np.eye(3)[k] * e) for k in range(3)], -1)
    n[:, 0] *= np.sign(p[:, 0])
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    a, b, c = p[f[:, 0]], p[f[:, 1]], p[f[:, 2]]
    if np.mean(np.einsum("ij,ij->i", np.cross(b - a, c - a), n[f[:, 0]])) < 0:
        f = f[:, ::-1]
    return p, n, f.copy()


def poids(p):
    W = np.zeros((len(p), len(B)))
    q = np.abs(p * [1, 0, 0]) + p * [0, 1, 1]
    cote = S(-.03, .03, p[:, 0])
    for u in V:
        d, t = volume(q, u)
        w = np.exp(-np.maximum(d, -.02) / .018)
        t = S(.0, 1., t)
        for o, k in ((u[0], 1 - t), (u[1], t)):
            if o.endswith("G"):
                W[:, NAMES.index(o)] += w * k * cote
                W[:, NAMES.index(o[:-1] + "D")] += w * k * (1 - cote)
            else:
                W[:, NAMES.index(o)] += w * k
    return quatre(W)


def quatre(W):
    j = np.argsort(-W, 1)[:, :4]
    w = np.take_along_axis(W, j, 1)
    return j, w / w.sum(1, keepdims=True)


def robe(p, n):
    """Bai brun : dessus et crins noirs, côtes acajou pommelées, bout du nez fauve puis noir, balzanes absentes."""
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    b1, b2, b3 = bruit(p, 7, 1), bruit(p, 26, 2), bruit(p * [1, .35, 1], 120, 3)
    noir, brun, acajou, fauve = (np.array(c) for c in ([.0062, .0050, .0048], [.0165, .0085, .0056], [.036, .0135, .0064], [.088, .0385, .0205]))
    c = mix(np.broadcast_to(noir, p.shape), brun, S(.25, .75, b1 * .5 + .4))
    flanc = S(1.52, 1.22, y) * S(.86, 1.06, y) * S(-.52, -.25, z) * S(.62, .30, z) * S(.10, .20, x)
    c = mix(c, acajou, flanc * (.35 + .65 * b1))
    pom = S(.50, .72, bruit(p, 23, 5)) * S(.25, .6, flanc)
    c = mix(c, fauve * .9, pom * .55)
    c = mix(c, acajou, S(.62, .85, z) * S(1.95, 1.4, y) * S(1.0, 1.2, y) * (.18 + .3 * b1))
    c = mix(c, acajou, S(1.02, .9, y) * S(.62, .82, y) * S(-.3, -.5, z) * .45)
    tete = S(1.10, 1.20, z)
    c = mix(c, brun * 1.2, tete * .7)
    c = mix(c, fauve, tete * S(1.35, 1.43, z) * S(1.495, 1.455, z) * (.65 + .35 * b1))
    c = mix(c, acajou, tete * S(1.80, 1.88, y) * S(.055, .075, x) * S(1.32, 1.25, z) * .6)
    c = mix(c, np.array([.026, .020, .019]) * 1.0, S(1.462, 1.492, z))
    c = mix(c, np.array([.0015, .001, .001]), np.exp(-(((x - .052) / .016) ** 2 + ((y - 1.645) / .017) ** 2 + ((z - 1.508) / .016) ** 2)) * 1.3 * (z > 1.4))
    c = mix(c, np.array([.004, .003, .003]), S(.0065, .002, np.abs(y - (1.612 + (1.5 - z) * -.37 + (1.5 - z) * .74))) * S(1.42, 1.45, z) * .8)
    etoile = np.exp(-((x / .016) ** 2 + ((y - 1.965) / .035) ** 2)) * S(1.21, 1.24, z)
    c = mix(c, np.array([.20, .165, .15]), etoile * (.35 + .4 * b3))
    c = mix(c, noir, S(.64, .52, y))
    c = c * (.80 + .40 * b3[:, None]) * (.85 + .3 * b2[:, None])
    corne = mix(np.broadcast_to(np.array([.030, .023, .019]), p.shape), np.array([.085, .066, .052]), S(.2, .8, bruit(p * [1, .12, 1], 130, 8)))
    return mix(c, corne, S(.094, .086, y))


def ruban(pts, larg, cote, couleur, os, w):
    """Mèche effilée ; os et w : (n, 4) par point."""
    n = len(pts)
    t = np.linspace(0, 1, n)
    prof = larg * (1 - t ** 2.2) * (.55 + .45 * S(0, .2, t))
    tan = np.gradient(pts, axis=0)
    tan /= np.linalg.norm(tan, axis=1, keepdims=True) + 1e-9
    lat = cote - (np.einsum("ij,ij->i", np.broadcast_to(cote, tan.shape), tan))[:, None] * tan
    lat /= np.linalg.norm(lat, axis=1, keepdims=True) + 1e-9
    nor = np.cross(tan, lat)
    p = np.stack([pts - lat * prof[:, None], pts + nor * prof[:, None] * .35, pts + lat * prof[:, None]], 1).reshape(-1, 3)
    m = np.stack([nor - lat * .7, nor, nor + lat * .7], 1).reshape(-1, 3)
    m /= np.linalg.norm(m, axis=1, keepdims=True)
    f = []
    for i in range(n - 1):
        for k in (0, 1):
            a = i * 3 + k
            f += [(a, a + 1, a + 3), (a + 1, a + 4, a + 3)]
    co = np.repeat(couleur[None] * (1.25 - .5 * t[:, None]), 3, 0) if False else np.repeat(couleur[None] * (.7 + .6 * t[:, None]), 3, 0)
    return p, m, np.array(f), co, np.repeat(os, 3, 0), np.repeat(w, 3, 0)


def crins():
    parts = []
    I = NAMES.index
    crete = np.array([(1.585, .42), (1.700, .555), (1.835, .705), (1.965, .835), (2.055, .945), (2.105, 1.055), (2.095, 1.135)])
    s = np.linspace(0, 1, len(crete))
    at = lambda u: np.array([np.interp(u, s, crete[:, 0]), np.interp(u, s, crete[:, 1])])
    for i in range(1050):  # crinière, tombée à gauche
        u = rng.random() ** .85
        y, z = at(u)
        c = -1 if rng.random() < .10 else 1
        L = (.30 + .20 * np.sin(np.pi * min(1, u * 1.1))) * rng.uniform(.75, 1.15)
        n = 9
        t = np.linspace(0, 1, n)
        largeur = .055 + .10 * (1 - u) + .03
        out = c * (.012 + largeur * S(0, .45, t) * 1.05 + .035 * t * rng.uniform(.2, 1.4))
        h = y + .012 + .022 * np.sin(np.pi * np.clip(t * 2.6, 0, 1)) - L * t ** 1.25
        zz = z - .03 * t + rng.normal(0, .012) + .035 * np.sin(t * 4 + rng.random() * 6) * t + rng.normal(0, .05) * t
        pts = np.stack([out, h, zz], 1)
        base = I("cou1") if u < .5 else I("cou2")
        lib = I("criniere1") if u < .5 else I("criniere2")
        o = np.tile([base, lib, 0, 0], (n, 1))
        if u < .12:
            o[:, 0] = I("garrot")
        k = S(.15, 1, t) * .95
        co = np.array([.0040, .0035, .0035]) * rng.uniform(.6, 1.9)
        parts.append(ruban(pts, rng.uniform(.006, .013), np.array([0, .15, 1.0]), co, o, np.stack([1 - k, k, 0 * k, 0 * k], 1)))
    for i in range(170):  # toupet
        n = 8
        t = np.linspace(0, 1, n)
        x0 = rng.normal(0, .020)
        e = x0 * (1 + 1.6 * t) + rng.normal(0, .022) * t
        L = rng.uniform(.13, .25)
        pts = np.stack([e, 2.105 + .018 * np.sin(np.pi * t) - L * t * .80, 1.135 + .035 * S(0, .4, t) + L * t * .66], 1)
        parts.append(ruban(pts, rng.uniform(.005, .010), np.array([1.0, 0, 0]), np.array([.0040, .0035, .0035]) * rng.uniform(.6, 1.9), np.tile([I("tete"), 0, 0, 0], (n, 1)), np.tile([1., 0, 0, 0], (n, 1))))
    chaine = np.array([(1.500, -.800), (1.465, -.875), (1.30, -.945), (1.04, -.985), (.78, -.985), (.50, -.965)])
    so = np.array([0, .10, .27, .52, .76, 1.])
    qo = np.array([I("queue1"), I("queue2"), I("queue3"), I("queue4")])
    ko = np.array([.05, .27, .52, .76])
    for i in range(760):  # queue
        n = 13
        d0 = rng.random() ** 1.5 * .42
        L = rng.uniform(.66, 1.0)
        t = np.linspace(d0, max(L, d0 + .3), n)
        t = np.minimum(t, 1.04)
        ro = rng.random() ** .5
        a = rng.random() * 2 * np.pi
        ep = (.022 + .085 * np.sin(np.pi * np.clip(t * .95 + .05, 0, 1)) ** .8) * ro
        pts = np.stack([np.cos(a) * ep, np.interp(t, so, chaine[:, 0]), np.interp(t, so, chaine[:, 1]) + np.sin(a) * ep * .8], 1) + rng.normal(0, .012, 3) * S(d0, 1, t)[:, None]
        w4 = np.exp(-((t[:, None] - ko[None] - .10) / .14) ** 2) + 1e-6
        w4 /= w4.sum(1, keepdims=True)
        parts.append(ruban(pts, rng.uniform(.006, .012), np.array([np.sin(a), 0, -np.cos(a)]) * .8 + np.array([.4, 0, 0]), np.array([.0040, .0035, .0035]) * rng.uniform(.6, 1.9), np.tile(qo, (n, 1)), w4))
    p, n, c, j, w, f, k = [], [], [], [], [], [], 0
    for q in parts:
        p.append(q[0]); n.append(q[1]); f.append(q[2] + k); c.append(q[3]); j.append(q[4]); w.append(q[5])
        k += len(q[0])
    return tuple(np.concatenate(a) for a in (p, n, c, j, w, f))


def oreille(s):
    """Cornet ouvert vers l'avant et le côté."""
    h, r = 11, 13
    P, F, C = [], [], []
    for i in range(h):
        t = i / (h - 1)
        ray = .045 * np.sin(np.pi * (.24 + .76 * t) ** 1.05) ** .7 * (1.02 - .10 * t) + .002
        for k in range(r):
            a = (k / (r - 1) - .5) * 2 * np.pi * (.93 - .42 * S(.05, .55, np.array(t)))
            P.append((np.sin(a) * ray + s * .012 * t, .180 * t, -np.cos(a) * ray * .85 + .012 * np.sin(t * 3)))
            C.append(np.array([.012, .0095, .0085]) * (1 + 1.2 * (abs(k - r // 2) < 3)))
    for i in range(h - 1):
        for k in range(r - 1):
            a = i * r + k
            F += [(a, a + 1, a + r), (a + 1, a + r + 1, a + r)]
    P, F = np.array(P), np.array(F)
    a = -s * .55
    P = P @ np.array([[np.cos(a), 0, -np.sin(a)], [0, 1, 0], [np.sin(a), 0, np.cos(a)]])
    P = P @ np.array([[np.cos(.16 * s), -np.sin(.16 * s), 0], [np.sin(.16 * s), np.cos(.16 * s), 0], [0, 0, 1]])
    P += [s * .052, 2.055, 1.115]
    return P, normales(P, F), np.array(C), F


def normales(p, f):
    n = np.zeros_like(p)
    c = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
    for k in range(3):
        np.add.at(n, f[:, k], c)
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)


def boule(c, r, ech=(1, 1, 1), n=18):
    P = np.array([(np.cos(a) * np.sin(b), np.cos(b), np.sin(a) * np.sin(b)) for b in np.linspace(0, np.pi, n) for a in np.linspace(0, 2 * np.pi, n * 2, endpoint=False)])
    m = n * 2
    F = np.array([t for i in range(n - 1) for k in range(m) for t in ((i * m + k, i * m + (k + 1) % m, (i + 1) * m + k), (i * m + (k + 1) % m, (i + 1) * m + (k + 1) % m, (i + 1) * m + k))])
    return P * r * np.array(ech) + c, P, F


# ---------------- allures
CH = {"A": ["epaule", "bras", "avantbras", "canonA", "paturonA"], "P": ["cuisse", "jambe", "canonP", "paturonP"]}
SOL = {"A": np.array([.0, .492]), "P": np.array([.0, -.638])}


def chaine2d(k):
    """Longueurs au repos dans le plan (y, z)."""
    o = [REST[n + "G"][1:] for n in CH[k]] + [SOL[k]]
    return np.array(o)


def fk(o, ang, dep):
    """ang : rotation locale autour de x ; renvoie le bout et l'angle total."""
    a, p = 0.0, dep.copy()
    for i in range(len(o) - 1):
        a += ang[i]
        d = o[i + 1] - o[i]
        p = p + np.array([d[0] * np.cos(a) - d[1] * np.sin(a), d[0] * np.sin(a) + d[1] * np.cos(a)])
    return p, a


def allure(T, vit, appuis, duty, leve, dy, tangage, avance, N=24):
    """Rend les angles de chaque membre pour N images ; les sabots posés reculent exactement à la vitesse vit."""
    out = {}
    corps_ = []
    for i in range(N + 1):
        ph = i / N
        corps_.append((dy(ph), tangage(ph)))
    for m, ph0 in appuis.items():
        k = m[0]
        o = chaine2d(k)
        res = np.zeros((N + 1, len(o) - 1))
        du = duty[k]
        course = vit * T * du
        prev = np.zeros(len(o) - 1)
        for i in list(range(N + 1)) * 2:  # second tour : boucle parfaite
            ph = i / N
            u = (ph - ph0) % 1.0
            h, tg = corps_[i]
            piv = o[0] + np.array([h + tg * (o[0][1]), 0.0])
            cz = SOL[k][1] + avance[k]
            if u < du:
                s = u / du
                but = np.array([0., cz + course * (.5 - s)])
                incl = .0 if s < .8 else (s - .8) / .2 * .55
                but[0] = .05 * np.sin(max(0, incl))
            else:
                s = (u - du) / (1 - du)
                e = s * s * (3 - 2 * s) * .6 + s * .4
                but = np.array([leve[k] * np.sin(np.pi * s) ** 1.15 * (1.25 - .5 * s), cz + course * (-.5 + e) + .10 * np.sin(np.pi * s) * (s - .35)])
                incl = .55 * (1 - S(0, .15, np.array(s))) + 1.15 * np.sin(np.pi * np.clip(s * 1.18, 0, 1)) - .12 * np.sin(np.pi * np.clip((s - .75) / .25, 0, 1))
            pli = np.sin(np.pi * np.clip((u - du) / (1 - du), 0, 1)) if u > du else 0
            if k == "A":
                av = (but[1] - cz)
                prior = np.array([-.18 * av, -.35 * av - .30 * pli, -.18 * av + .30 * pli * 0, 1.15 * pli * leve["A"] / .3, .25 * pli])
                pw = np.array([1.6, .5, .25, .22, .12])
                lim = (np.array([-.45, -1.0, -1.0, .0, -.9]), np.array([.40, .8, 1.0, 1.9, 1.5]))
            else:
                av = (but[1] - cz)
                prior = np.array([-.75 * av - .25 * pli, .30 * pli, -.55 * pli + .1 * av, .3 * pli])
                pw = np.array([.35, .3, .3, .12])
                lim = (np.array([-1.1, -.55, -1.35, -.9]), np.array([.75, 1.2, .45, 1.6]))

            def f(a):
                p, t = fk(o, a, piv)
                return np.concatenate([(p - but) * 14, [(t - incl) * .8], (a - prior) * pw * .5, (a - prev) * .05])
            x0 = np.clip(prev, lim[0] + 1e-3, lim[1] - 1e-3)
            prev = least_squares(f, x0, bounds=lim).x
            res[i] = prev
        res[N] = res[0]
        out[m] = res
    return np.linspace(0, T, N + 1), out, corps_


def qx(a):
    a = np.asarray(a)
    return np.stack([np.sin(a / 2), 0 * a, 0 * a, np.cos(a / 2)], -1)


def qyxz(rx, ry, rz):
    from scipy.spatial.transform import Rotation as R
    return R.from_euler("YXZ", np.stack([ry, rx, rz], -1)).as_quat()


def poser(g, nom, T, membres, corps_, cou, queue, crin, tete=lambda p: 0, oreilles=lambda p: 0, souffle=None):
    N = len(corps_) - 1
    ph = np.linspace(0, 1, N + 1)
    Q, M = {}, {}
    tg = np.array([c[1] for c in corps_])
    Q["racine"] = qx(-tg)
    y = np.array([c[0] for c in corps_])
    M["racine"] = np.stack([0 * y, y, 0 * y], 1)
    for m, a in membres.items():
        k, s = m[0], m[1]
        for i, n in enumerate(CH[k]):
            r = a[:, i] + (tg if i == 0 else 0)
            Q[n + s] = qx(r)
    e = lambda f: np.array([f(p) for p in ph])
    Q["cou1"] = qx(e(lambda p: cou(p) * .55)); Q["cou2"] = qx(e(lambda p: cou(p) * .45)); Q["tete"] = qx(e(lambda p: -cou(p) * .75 + tete(p)))
    for i in range(4):
        n = "queue%d" % (i + 1)
        Q[n] = qyxz(e(lambda p: queue(p - i * .10, i)[0]), 0 * ph, e(lambda p: queue(p - i * .10, i)[1]))
    for i in (1, 2):
        Q["criniere%d" % i] = qyxz(e(lambda p: crin(p - i * .12)[0]), 0 * ph, e(lambda p: crin(p - i * .12)[1]))
    Q["oreilleG"] = qx(e(oreilles)); Q["oreilleD"] = qx(e(lambda p: oreilles(p + .37)))
    g.animation(nom, np.linspace(0, T, N + 1), Q, M)


def main():
    si = lambda x: np.sin(2 * np.pi * x)
    p, n, f = maillage()
    print("corps", len(p), "sommets", len(f), "triangles ; garrot", round(p[(np.abs(p[:, 2] - .33) < .03)][:, 1].max(), 3), "m ; longueur", round(np.ptp(p[:, 2]), 2), "m")
    j, w = poids(p)
    g = Glb()
    g.skeleton(B)
    poil, crin, oeil, cuir = g.material("poil", .50), g.material("crin", .62, two=True), g.material("oeil", .06), g.material("cuir", .62, two=True)
    prims = [dict(p=p, n=n, c=robe(p, n), j=j, w=w, f=f, m=poil)]
    P, Nn, C, J, W, F = crins()
    prims.append(dict(p=P, n=Nn, c=C, j=J, w=W, f=F, m=crin))
    print("crins", len(F), "triangles")
    for s, o in ((1, "oreilleG"), (-1, "oreilleD")):
        a, b, c, d = oreille(s)
        t = S(2.06, 2.10, a[:, 1])
        ii = np.tile([NAMES.index(o), NAMES.index("tete"), 0, 0], (len(a), 1))
        prims.append(dict(p=a, n=b, c=c, j=ii, w=np.stack([t, 1 - t, 0 * t, 0 * t], 1), f=d, m=crin))
        a, b, d = boule(np.array([s * .0755, 1.940, 1.250]), .0250, (.86, .92, 1))
        c = np.where((np.linalg.norm(b - np.array([s * .93, .05, .36]), axis=1) < .45)[:, None], [.002, .002, .002], [.030, .013, .006])
        prims.append(dict(p=a, n=b, c=c, j=np.tile([NAMES.index("tete"), 0, 0, 0], (len(a), 1)), w=np.tile([1., 0, 0, 0], (len(a), 1)), f=d, m=oeil))
    g.mesh("Cheval", prims)
    # tapis et selle légère : la peau du dos, décollée
    q = np.abs(p[:, 0])
    dedans = (p[:, 2] > -.30) & (p[:, 2] < .27) & (p[:, 1] > 1.02 + .5 * np.abs(p[:, 2] + .02) ** 1.5)
    sangle = (np.abs(p[:, 2] - .13) < .045) & (p[:, 1] < 1.12) & (p[:, 1] > .7)
    ok = dedans | sangle
    fs = f[ok[f].all(1)]
    u, inv = np.unique(fs, return_inverse=True)
    fs = inv.reshape(-1, 3)
    siege = S(1.36, 1.46, p[u][:, 1]) * S(-.28, -.16, p[u][:, 2]) * S(.27, .17, p[u][:, 2])
    creux = 1.0 + 1.5 * (np.abs(p[u][:, 2] + .02) / .2) ** 2
    ps = p[u] + n[u] * (.012 + .018 * siege * creux)[:, None]
    cs = mix(np.broadcast_to(np.array([.035, .006, .006]), ps.shape), np.array([.045, .022, .012]), np.maximum(siege, sangle[u] * 1.0)) * (.7 + .6 * bruit(ps, 60, 9)[:, None])
    g.mesh("Selle", [dict(p=ps, n=normales(ps, fs), c=cs, j=j[u], w=w[u], f=fs, m=cuir)])

    rep = {m: np.zeros((49, 5 if m[0] == "A" else 4)) for m in ("AG", "AD", "PG", "PD")}
    calme = [(.0, .0)] * 49
    poser(g, "repos", 6.0, rep, [(.004 * si(i / 48 * 2) - .004, 0) for i in range(49)], lambda p: .05 * si(p) + .03 * si(2 * p), lambda p, i: (.02 * si(p), .10 * si(p * 2) * (i + 1) * .5), lambda p: (.0, .04 * si(p * 2)), lambda p: .03 * si(p * 2 + .2), lambda p: .22 * max(0, si(p * 2)) ** 3)
    t, m, c = allure(1.15, 1.55, {"PG": 0., "AG": .25, "PD": .5, "AD": .75}, {"A": .62, "P": .62}, {"A": .13, "P": .10}, lambda p: -.022 + .010 * si(2 * p + .1), lambda p: .008 * si(2 * p), {"A": .0, "P": .04})
    poser(g, "pas", 1.15, m, c, lambda p: .06 + .07 * si(2 * p + .15), lambda p, i: (.03, .10 * si(p)), lambda p: (.02, .07 * si(2 * p)), lambda p: .03 * si(2 * p))
    t, m, c = allure(.70, 3.7, {"PG": 0., "AD": .0, "PD": .5, "AG": .5}, {"A": .38, "P": .38}, {"A": .24, "P": .17}, lambda p: -.045 + .035 * si(2 * p + .52), lambda p: .0, {"A": .02, "P": .06})
    poser(g, "trot", .70, m, c, lambda p: .02 + .025 * si(2 * p), lambda p, i: (.18 if i < 2 else .08, .10 * si(p)), lambda p: (.22 + .08 * si(2 * p), .12 + .14 * si(2 * p)), lambda p: .02 * si(2 * p))
    t, m, c = allure(.46, 9.5, {"PG": 0., "PD": .12, "AG": .36, "AD": .50}, {"A": .235, "P": .235}, {"A": .36, "P": .27}, lambda p: -.075 + .055 * si(p + .62), lambda p: .070 * si(p + .02), {"A": .06, "P": .10})
    poser(g, "galop", .46, m, c, lambda p: .30 + .13 * si(p + .30), lambda p, i: ([.62, .42, -.10, -.42][i] + .14 * si(p), .07 * si(p)), lambda p: (.85 + .16 * si(p), .38 + .20 * si(p + .2)), lambda p: .03 * si(p), lambda p: .35)
    out = Path(__file__).parent.parent / "models" / "cheval.glb"
    g.save(out)
    print(out, round(out.stat().st_size / 1e6, 1), "Mo")
    # contrôle : écart de glissement pendant l'appui
    for m0, a in m.items():
        o = chaine2d(m0[0])
        z = [fk(o, a[i], o[0] + np.array([c[i][0] + c[i][1] * o[0][1], 0]))[0] for i in range(len(a))]
        print(m0, "hauteur mini du sabot au galop", round(min(q[0] for q in z), 3))


main()
