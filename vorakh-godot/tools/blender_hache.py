"""Hache de guerre wpn_axe_war_darkfantasy_01, d'après la planche, raccourcie à 72 cm (LONG) : tête 24,2 x 18,2 cm, douille 4,5 cm, manche ovale 3,6 x 2,9 cm.
Pivot au point de prise de la main droite, +Z vers la tête, +Y vers le tranchant, X l'épaisseur (-X porte les anneaux, côté dos).

Dans Blender (onglet Scripting, ou `blender -P`) : construit LOD0, LOD1, LOD2 dans la scène, un seul dépliage sans recouvrement.
Atelier (Python 3.13 avec bpy) : python tools/blender_hache.py --sortie   ->  models/hache.glb, textures/hache_c|n|orm.webp (2K)"""
import sys, os
import numpy as np
import bpy

ICI = os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else os.getcwd()
CM = .01
LONG, PRISE = 72.0, 28.5            # longueur totale, hauteur du pivot depuis le bas de l'anneau
KY, KZ = 24.2 / 304, 18.2 / 211      # échelle de la planche (cm par pixel) en largeur et en hauteur, d'après ses cotes
AXE = 297.
RY, RX = 1.8, 1.45                   # manche ovale
CUIR0, CUIR1 = 8.4, 34.9             # zone de grip : 26,5 cm
y_ = lambda px: (AXE - np.asarray(px, float)) * KY
z_ = lambda py: LONG - (np.asarray(py, float) - 232) * KZ


def courbe(P, t):
    """Catmull-Rom passant par les points P, t dans 0..1 (abscisse curviligne)."""
    P = np.asarray(P, float); d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); d /= d[-1]
    Q = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]]); t = np.clip(np.asarray(t, float), 0, 1)
    i = np.clip(np.searchsorted(d, t, "right") - 1, 0, len(P) - 2); k = ((t - d[i]) / (d[i + 1] - d[i]))[..., None]
    a, b, c, e = Q[i], Q[i + 1], Q[i + 2], Q[i + 3]
    return .5 * (2 * b + (c - a) * k + (2 * a - 5 * b + 4 * c - e) * k ** 2 + (3 * b - a - 3 * c + e) * k ** 3)


pt = lambda L: np.stack([y_([p[0] for p in L]), z_([p[1] for p in L])], 1)
TRANCHANT = pt([(150, 232), (140, 262), (134, 300), (135, 335), (142, 370), (157, 405), (181, 443)])
DESSUS = pt([(268, 264), (240, 266), (205, 261), (175, 249), (150, 232)])
DESSOUS = pt([(268, 322), (245, 322), (226, 329), (212, 343), (206, 362), (207, 384), (213, 404), (181, 443)])
BEC_H = pt([(322, 272), (338, 279), (350, 283), (359, 273), (366, 271), (390, 277), (415, 292), (438, 316)])
BEC_B = pt([(322, 318), (338, 314), (350, 309), (359, 314), (366, 313), (385, 308), (410, 307), (438, 316)])
ENTAILLES = [(.17, .16), (.33, .09), (.52, .20), (.60, .08), (.78, .13)]  # place sur le fil, profondeur en cm


def fil(t):
    P = courbe(TRANCHANT, t); q = np.zeros_like(np.asarray(t, float))
    for c, p in ENTAILLES:
        q = np.maximum(q, p * np.clip(1 - np.abs(t - c) / .012, 0, 1))
    P = P.copy(); P[..., 0] -= q
    return P


def fer(u, v):
    """Plan du fer : u du haut au bas, v de la douille (0) au fil (1). Renvoie (y, z), demi-épaisseur."""
    u, v = np.broadcast_arrays(np.asarray(u, float), np.asarray(v, float)); U, V = u[..., None], v[..., None]
    T, B, S, E = courbe(DESSUS, v), courbe(DESSOUS, v), DESSUS[0] * (1 - U) + DESSOUS[0] * U, fil(u)
    P = (1 - U) * T + U * B + (1 - V) * S + V * E - ((1 - U) * (1 - V) * DESSUS[0] + (1 - U) * V * TRANCHANT[0] + U * (1 - V) * DESSOUS[0] + U * V * TRANCHANT[-1])
    e = np.interp(v, [0, .12, .45, .84, 1], [1.35, .85, .5, .33, .02])
    bord = np.minimum(u, 1 - u); e = e * (.55 + .45 * np.clip(bord / .07, 0, 1) ** .6)
    return P, e


def axe(z):
    """Léger galbe du manche, d'avant en arrière."""
    return .22 * np.sin((z - 35) / (LONG - 48) * np.pi) * ((z > 35) & (z < LONG - 13))


# ---------------------------------------------------------------- pièces : f(a, b) -> position en cm ; La, Lb : taille à plat
PIECES = []


def piece(nom, m, f, La, Lb, a, b, ferme=False, envers=False, plan=None):
    """a, b : pour chaque LOD, les paramètres où couper. plan : dépliage à plat (y, z) au lieu de (a, b)."""
    PIECES.append(dict(nom=nom, m=m, f=f, La=La, Lb=Lb, a=a, b=b, ferme=ferme, envers=envers, plan=plan))


L = np.linspace
pack = lambda *p: np.stack(np.broadcast_arrays(*p), -1)
# fer barbu, une face à la fois
US = [np.unique(np.concatenate([L(0, 1, 19), [.05, .95]] + [[c - .012, c, c + .012] for c, _ in ENTAILLES])), L(0, 1, 15), np.array([0, .15, .35, .6, .8, 1])]
VS = [np.array([0, .12, .3, .5, .7, .84, 1]), np.array([0, .2, .5, .84, 1]), np.array([0, .4, .8, 1])]
Y0, Y1, Z0, Z1 = 1.8, 13.2, LONG - 18.5, LONG + .2
for s in (1, -1):
    def f(a, b, s=s):
        P, e = fer(a, b); return pack(s * e, P[..., 0], P[..., 1])
    piece("fer%+d" % s, "fer", f, Y1 - Y0, Z1 - Z0, US, VS, envers=s < 0, plan=lambda p: ((p[..., 1] - Y0) / (Y1 - Y0), (Z1 - p[..., 2]) / (Z1 - Z0)))
for n, u in (("dessus", 0.), ("dessous", 1.)):
    def f(a, b, u=u):
        P, e = fer(np.full_like(a, u), a); return pack((b * 2 - 1) * e, P[..., 0], P[..., 1])
    piece("fer_" + n, "chant", f, 12. if u == 0 else 19., 2.2, [L(0, 1, 9), L(0, 1, 5), L(0, 1, 4)], [L(0, 1, 2)] * 3, envers=u == 1)


# douille : enveloppe le manche, se prolonge en pointe sur chaque joue
def douille(a, b):
    t = a * 2 * np.pi; c, s = np.cos(t), np.sin(t); q = 3.2
    r = (np.abs(c) ** q + np.abs(s) ** q) ** (-1 / q); x, y = r * c * 2.25, r * s * 2.2
    haut = z_(263.); bas = z_(322.) - (z_(322.) - z_(339.)) * np.clip(1 - np.abs(y) / 1.7, 0, 1) * (np.abs(c) > .5)
    z = haut + (bas - haut) * b; g = 1 + .05 * (np.exp(-(b / .07) ** 2) + np.exp(-((1 - b) / .07) ** 2)) - .03 * np.sin(b * np.pi)
    return pack(x * g, y * g + axe(z), z)


COINS = np.sort(np.concatenate([(np.array([-.17, -.115, 0, .115, .17])[:, None] / 1 + np.arange(2) * .5).ravel() % 1, [.25, .75, 1.]]))
piece("douille", "fer", douille, 15.2, 6.6, [np.unique(np.concatenate([[0], COINS])), L(0, 1, 11), L(0, 1, 7)], [np.array([0, .1, .5, .9, 1]), np.array([0, 1]), np.array([0, 1])], ferme=True, envers=True)
for n, b0 in (("haut", 0.), ("bas", 1.)):
    def f(a, b, b0=b0):
        P = douille(a, np.full_like(a, b0)); k = 1 - .30 * b; P = P.copy(); P[..., 0] *= k; P[..., 1] = (P[..., 1] - axe(P[..., 2])) * (1 - .18 * b) + axe(P[..., 2]); return P
    piece("levre_" + n, "fer", f, 15.2, .6, [np.unique(np.concatenate([[0], COINS])), L(0, 1, 11), L(0, 1, 7)], [L(0, 1, 2)] * 3, ferme=True, envers=b0 == 1)


# bec de corbin : section en losange, épaulement forgé
def bec(a, b):
    H, B = courbe(BEC_H, b), courbe(BEC_B, b); M, D = (H + B) / 2, (H - B) / 2
    e = np.interp(b, [0, .14, .24, .32, .36, 1], [1.7, 1.15, .8, 1.25, 1.15, .02]); t = a * 2 * np.pi; c, s = np.cos(t), np.sin(t)
    n = np.abs(c) + np.abs(s); n = n ** .75
    return pack(e * s / n, M[..., 0] + D[..., 0] * c / n, M[..., 1] + D[..., 1] * c / n)


piece("bec", "bec", bec, 7.5, 11.2, [L(0, 1, 9), L(0, 1, 5), L(0, 1, 5)], [np.array([0, .13, .24, .32, .38, .52, .68, .85, 1]), np.array([0, .24, .33, .65, 1]), np.array([0, .35, 1])], ferme=True, envers=True)


# manche de frêne
def manche(a, b, z0=CUIR1 - .8, z1=z_(250.)):
    t = a * 2 * np.pi; z = z0 + (z1 - z0) * b
    r = 1 + .02 * np.sin(z * .55 + 1) + .025 * np.exp(-((z - LONG + 24.4) / 5) ** 2) - .06 * np.exp(-((z_(250.) - z) / .35) ** 2)
    return pack(RX * r * np.cos(t), RY * r * np.sin(t) + axe(z), z)


NM = [17, 11, 7]; COUPE = LONG - 26
piece("manche", "bois", lambda a, b: manche(a, b, z1=COUPE), 10.3, COUPE - 34.1, [L(0, 1, n) for n in NM], [L(0, 1, 6), L(0, 1, 3), L(0, 1, 2)], ferme=True)
piece("manche_haut", "bois", lambda a, b: manche(a, b, z0=COUPE), 10.3, z_(250.) - COUPE, [L(0, 1, n) for n in NM], [np.array([0, .1, .4, .97, 1]), np.array([0, 1]), L(0, 1, 2)], ferme=True)


def bout(a, b):
    P = manche(a, np.ones_like(a)); c = np.array([0, 0., z_(250.) + .12]); return P * (1 - b[..., None]) + c * b[..., None]


piece("bout", "bois_bout", bout, 10.3, 1.7, [L(0, 1, n) for n in NM], [L(0, 1, 2)] * 3, ferme=True)
RG = lambda z: 1.13 + .02 * np.sin(z * 1.9) + .03 * np.exp(-((z - CUIR0) / .9) ** 2) + .03 * np.exp(-((z - CUIR1) / .5) ** 2)


def gaine(a, b):
    t = a * 2 * np.pi; z = CUIR0 - .4 + (CUIR1 - CUIR0 + .4) * b; r = RG(z) * (1 - .10 * (b > .999))
    return pack(RX * r * np.cos(t), RY * r * np.sin(t), z)


piece("gaine", "cuir", gaine, 11.8, 27., [L(0, 1, n) for n in NM], [np.array([0, .25, .5, .75, .995, 1]), np.array([0, .995, 1]), L(0, 1, 2)], ferme=True)
TOURS, LAN = 6.0, 1.35


def laniere(sens, k):
    def f(a, b):
        q = (k + a) / 3; t = sens * q * TOURS * 2 * np.pi + (np.pi * .5 if sens > 0 else -np.pi * .5); z = CUIR0 + .9 + (CUIR1 - CUIR0 - 1.8) * q
        w = b * 2 - 1; z = z + w * LAN / 2 * .93; t = t - sens * w * LAN / 2 * .36 / 1.75
        h = np.interp(np.abs(w), [0, .7, 1], [.20, .18, .0]) + (.05 if sens > 0 else 0); r = RG(z)
        return pack((RX * r + h) * np.cos(t), (RY * r + h) * np.sin(t), z)
    return f


for sens in (1, -1):
    for k in range(3):
        piece("laniere%+d_%d" % (sens, k), "laniere", laniere(sens, k), 25., LAN + .2, [L(0, 1, 23), None, None], [np.array([0, .15, .85, 1]), None, None], envers=sens < 0)


# attelles de fer, sur chaque joue du manche
def attelle(s):
    zh, zb = z_(326.), z_(515.)
    def f(a, b):
        z = zh + (zb - zh) * a; l = 1.12 * np.clip((1 - a) / .085, 0, 1) ** .9 * (1 - .05 * np.sin(a * 9)); w = b * 2 - 1
        y = np.clip(w * 1.35, -1, 1) * l; e = np.interp(np.abs(w), [0, .74, 1], [.34, .30, -.1])
        x = RX * np.sqrt(np.clip(1 - (y / RY) ** 2, 0, 1)) * .55 + RX * .47 + e
        return pack(s * x, y + axe(z), z)
    return f


for s in (1, -1):
    piece("attelle%+d" % s, "fer", attelle(s), 16.6, 3.2, [np.array([0, .3, .6, .915, 1]), np.array([0, .915, 1]), np.array([0, .915, 1])], [np.array([0, .13, .5, .87, 1]), np.array([0, .13, .87, 1]), L(0, 1, 3)], envers=s < 0)


def dome(c, n, r, h):
    n = np.array(n, float); u = np.array([0, 0, 1.]) if abs(n[2]) < .5 else np.array([0, 1., 0]); v = np.cross(n, u)
    def f(a, b):
        t = a * 2 * np.pi; q = b * np.pi / 2; R = r * np.cos(q) ** .7
        return np.array(c) + (np.cos(t) * R)[..., None] * u + (np.sin(t) * R)[..., None] * v + (h * np.sin(q))[..., None] * n
    return f


RIVETS = [(0, z_(295.), 2.2), (0, z_(358.), 1.62), (0, z_(422.), 1.62), (0, z_(486.), 1.62)]
for i, (y, z, x) in enumerate(RIVETS):
    for s in (1, -1):
        piece("rivet%d%+d" % (i, s), "rivet", dome((s * x, y + axe(np.array(z)), z), (s, 0, 0), .46, .32), 2.9, .75, [L(0, 1, 8), L(0, 1, 6), None], [np.array([0, .45, 1]), L(0, 1, 2), None], ferme=True)


# pommeau : embout, collerette, patte et anneau
def embout(a, b):
    t = a * 2 * np.pi; Z = np.array([8.9, 8.75, 8.1, 7.9, 5.5, 5.3, 5.05, 5.0]); R = np.array([1.12, 1.24, 1.24, 1.17, 1.2, 1.22, 1.08, 0.]); i = b * 7
    z, r = np.interp(i, np.arange(8), Z), np.interp(i, np.arange(8), R); return pack(RX * r * 1.06 * np.cos(t), RY * r * np.sin(t), z)


piece("embout", "fer", embout, 12.6, 6.2, [L(0, 1, n) for n in (19, 11, 7)], [np.arange(8) / 7, np.array([0, 1, 4, 6, 7]) / 7, np.array([0, 1, 6, 7]) / 7], ferme=True, envers=True)
for s in (1, -1):
    piece("rivet_embout%+d" % s, "rivet", dome((s * 1.80, 0, 6.7), (s, 0, 0), .40, .28), 2.5, .65, [L(0, 1, 8), None, None], [np.array([0, .45, 1]), None, None], ferme=True)


def patte(a, b):
    t = a * 2 * np.pi; z = 5.2 - 1.35 * b; k = 1 - .25 * b; c, s = np.cos(t), np.sin(t); r = (np.abs(c) ** 4 + np.abs(s) ** 4) ** -.25
    return pack(r * c * .5 * k, r * s * .85 * k, z)


piece("patte", "fer", patte, 4.6, 1.5, [np.array([0, .125, .375, .625, .875, 1])] * 2 + [None], [L(0, 1, 2)] * 2 + [None], ferme=True, envers=True)


def tore(c, r, e, bas=0., plat=0.):
    """Anneau dans le plan YZ. plat : anneau en D, le haut aplati."""
    def f(a, b):
        t, q = a * 2 * np.pi, b * 2 * np.pi; R = r + e * np.cos(q); y, z = R * np.sin(t), R * np.cos(t); z = np.where(z > 0, z * (1 - plat), z)
        return np.array(c) + pack(e * np.sin(q) + bas * (1 - np.cos(t)) / 2, y, z)
    return f


piece("anneau", "anneau", tore((0, 0, 2.5), 2.18, .32), 13.7, 2.0, [L(0, 1, 17), L(0, 1, 11), L(0, 1, 7)], [L(0, 1, 7), L(0, 1, 4), L(0, 1, 4)], ferme=True, envers=True)
# attaches du harnais, côté dos : passant de cuir et anneau en D
ANNEAUX = [(z_(362.), .30), (CUIR1 - 1.6, .0)]
for i, (z, plus) in enumerate(ANNEAUX):
    x0 = -(1.78 + plus)
    def f(a, b, x0=x0, z=z):
        w = b * 2 - 1; q = np.interp(a, [0, .1, .8, 1], [.9, .8, -1.0, -1.45]); e = np.interp(a, [0, .1, .6, .8, 1], [-.1, .16, .2, .42, .1])
        return pack(x0 - e * np.where(np.abs(w) > .8, .35, 1.), w * 1.0, z + q)
    piece("passant%d" % i, "passant", f, 2.6, 2.4, [np.array([0, .1, .8, 1]), np.array([0, .1, .8, 1]), None], [np.array([0, .1, .9, 1]), L(0, 1, 2), None], envers=True)
    piece("anneau_d%d" % i, "anneau", tore((x0 - .32, axe(np.array(z)), z - 2.35), 1.62, .24, plat=.25), 10.2, 1.5, [L(0, 1, 17), L(0, 1, 9), None], [L(0, 1, 5), L(0, 1, 4), None], ferme=True, envers=True)
    piece("rivet_passant%d" % i, "rivet", dome((x0 - .16, 0, z + .35), (-1, 0, 0), .28, .2), 1.8, .5, [L(0, 1, 7), None, None], [L(0, 1, 2), None, None], ferme=True)


# ---------------------------------------------------------------- dépliage : un rectangle par pièce, même densité partout
def ranger(cote, marge=.22):
    x = y = h = 0; out = {}
    for i in sorted(range(len(PIECES)), key=lambda i: -min(PIECES[i]["La"], PIECES[i]["Lb"])):
        a, b = PIECES[i]["La"], PIECES[i]["Lb"]; couche = b > a; w, k = (b, a) if couche else (a, b)
        if x + w + marge > cote:
            x, y, h = 0, y + h, 0
        if y + k + marge > cote or w + marge > cote:
            return None
        out[i] = (x + marge / 2, y + marge / 2, w, k, couche); x += w + marge; h = max(h, k + marge)
    return out


COTE = next(c for c in np.arange(35, 90, .25) if ranger(c)); PLACES = ranger(COTE)


def uv_de(i, a, b, P):
    q = PIECES[i]; x, y, w, k, couche = PLACES[i]; s, t = q["plan"](P) if q["plan"] else (a, b)
    return np.stack([x + (t if couche else s) * w, y + (s if couche else t) * k], -1) / COTE


def maille(lod, fin=1):
    """Assemble un LOD : positions (m, pivot à la prise), normales, uv, faces."""
    V, N, T, F, o = [], [], [], [], 0
    for i, q in enumerate(PIECES):
        if q["a"][lod] is None:
            continue
        ga, gb = [np.unique(np.concatenate([g[:-1] + np.diff(g) * j / fin for j in range(fin)] + [g[-1:]])) for g in (q["a"][lod], q["b"][lod])]
        A, B = np.meshgrid(ga, gb, indexing="ij"); P = q["f"](A, B); h = 1e-3
        def d(da, db):
            a0, a1, b0, b1 = A - da, A + da, B - db, B + db
            if not q["ferme"]:
                a0, a1 = np.clip(a0, 0, 1), np.clip(a1, 0, 1)
            return q["f"](a1, np.clip(b1, 0, 1)) - q["f"](a0, np.clip(b0, 0, 1))
        n = np.cross(d(h, 0), d(0, h)); mal = np.linalg.norm(n, axis=-1) < 1e-9
        if mal.any(): # pôle : on lit la pente juste à côté
            B2 = np.clip(B, .02, .98); A2 = np.clip(A, .001, .999); n2 = np.cross(q["f"](A2 + h, B2) - q["f"](A2 - h, B2), q["f"](A2, B2 + h) - q["f"](A2, B2 - h)); n = np.where(mal[..., None], n2, n)
        n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-12
        na, nb = A.shape; I, J = np.meshgrid(np.arange(na - 1), np.arange(nb - 1), indexing="ij"); k = (I * nb + J).ravel()
        f = np.concatenate([np.stack([k, k + nb, k + 1], 1), np.stack([k + 1, k + nb, k + nb + 1], 1)])
        if q["envers"]:
            n = -n; f = f[:, ::-1]
        p = P.reshape(-1, 3); aire = np.linalg.norm(np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]), axis=1); f = f[aire > 1e-6]
        V.append(p); N.append(n.reshape(-1, 3)); T.append(uv_de(i, A, B, P).reshape(-1, 2)); F.append(f + o); o += len(p)
    return (np.concatenate(V) - [0, 0, PRISE]) * CM, np.concatenate(N), np.concatenate(T), np.concatenate(F)


def objet(nom, lod, fin=1):
    V, N, T, F = maille(lod, fin); me = bpy.data.meshes.new(nom); me.from_pydata(V.tolist(), [], F.tolist())
    c = me.uv_layers.new(name="UVMap"); ix = np.zeros(len(me.loops), int); me.loops.foreach_get("vertex_index", ix); t = T[ix].copy(); t[:, 1] = 1 - t[:, 1]
    c.data.foreach_set("uv", t.astype("f4").ravel()); me.normals_split_custom_set_from_vertices(N.tolist()); me.update()
    o = bpy.data.objects.new(nom, me); bpy.context.scene.collection.objects.link(o)
    return o


if "--sortie" not in sys.argv:
    for l in range(3):
        o = objet("wpn_axe_war_darkfantasy_01_LOD%d" % l, l); o.location.y = l * .4
        print(o.name, len(o.data.polygons), "triangles,", tuple(round(x, 4) for x in o.dimensions))
else:
    exec(compile(open(os.path.join(ICI, "hache_matieres.py")).read(), "hache_matieres.py", "exec"))
