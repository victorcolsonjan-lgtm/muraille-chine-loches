"""Fourreaux de Vaelen, taillés sur ses deux lames : espadon au dos (harnais par-dessus la cape), épée longue à la hanche.
Retire du corps les deux anciens fourreaux vides, qui traversaient la cape.
python3 tools/make_fourreaux.py  ->  models/fourreaux.glb, models/vaelen.glb (indices seulement)"""
import json, struct, sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import Glb
F = "models/vaelen.glb"
raw = open(F, "rb").read(); n = struct.unpack("<I", raw[12:16])[0]
J = json.loads(raw[20:20 + n]); B = bytearray(raw[28 + n:])
TY = {5126: "f4", 5123: "u2", 5125: "u4", 5121: "u1"}; NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def lire(i):
    a = J["accessors"][i]; v = J["bufferViews"][a["bufferView"]]; o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    c = NC[a["type"]]; d = np.dtype(TY[a["componentType"]])
    return np.ndarray((a["count"], c), d, bytes(B), o, (v.get("byteStride", 0) or d.itemsize * c, d.itemsize)).copy()


# ------------------------------------------------ les anciens fourreaux, reconnus à leur encombrement
ANCIENS = {0: [((-.16, 1.54, -.27), (.01, 1.71, -.20)), ((-.01, 1.25, -.28), (.11, 1.32, -.23)), ((.14, .80, -.31), (.25, .95, -.25))],
           2: [((-.14, .82, -.31), (.25, 1.68, -.21)), ((.17, .53, -.53), (.28, 1.09, .03))]}
retires = 0
for k, boites in ANCIENS.items():
    p = J["meshes"][0]["primitives"][k]; P = lire(p["attributes"]["POSITION"]).astype(float); I = lire(p["indices"]).reshape(-1, 3).astype(int)
    w = np.unique(np.round(P, 5), axis=0, return_inverse=True)[1].ravel(); par = np.arange(w.max() + 1); t = w[I]
    while True:
        m = par[t].min(1); q = par.copy()
        for c in range(3):
            np.minimum.at(q, t[:, c], m)
        q = q[q]
        if (q == par).all():
            break
        par = q
    ile = par[w]; ote = np.zeros(len(P), bool)
    for l in np.unique(ile):
        s = ile == l; a, b = P[s].min(0), P[s].max(0)
        if any(np.abs(a - x).max() < .012 and np.abs(b - y).max() < .012 for x, y in boites):
            ote |= s
    reste = I[~ote[I[:, 0]]]; retires += len(I) - len(reste)
    if len(reste) < len(I):
        a = J["accessors"][p["indices"]]; o = J["bufferViews"][a["bufferView"]].get("byteOffset", 0) + a.get("byteOffset", 0)
        d = reste.astype(TY[a["componentType"]]).tobytes(); B[o:o + len(d)] = d; a["count"] = reste.size
if retires:
    j = json.dumps(J, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4)
    open(F, "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(B)) + struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(B), b"BIN\0") + bytes(B))
print(retires, "triangles d'anciens fourreaux retirés")

# ------------------------------------------------ outils
g = Glb(); g.j["nodes"] = [{"name": "Racine", "children": []}]
CUIR = g.material("vaelen2", .66); ACIER = g.material("vaelen0", .38, .92); LAITON = g.material("vaelen6", .3, .95)
rng = np.random.default_rng(7)


def normales(P, F):
    N = np.zeros_like(P); c = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    for k in range(3):
        np.add.at(N, F[:, k], c)
    return N / (np.linalg.norm(N, axis=1, keepdims=True) + 1e-12)


def grille(P, coul, m, boucle=True, uv=None):
    """P : (longueur, tour, 3). Le tour est refermé si boucle."""
    a, b = P.shape[:2]
    if boucle:
        P = np.concatenate([P, P[:, :1]], 1); coul = np.concatenate([coul, coul[:, :1]], 1); b += 1
    i, k = np.meshgrid(np.arange(a - 1), np.arange(b - 1), indexing="ij"); q = (i * b + k).ravel()
    F = np.concatenate([np.stack([q, q + 1, q + b], 1), np.stack([q + 1, q + b + 1, q + b], 1)])
    p = P.reshape(-1, 3); N = normales(p, F)
    if boucle:
        N = N.reshape(a, b, 3); s = N[:, 0] + N[:, -1]; s /= np.linalg.norm(s, axis=1, keepdims=True) + 1e-12; N[:, 0] = N[:, -1] = s; N = N.reshape(-1, 3)
    tour = np.concatenate([np.zeros((a, 1)), np.cumsum(np.linalg.norm(np.diff(P, axis=1), axis=2), 1)], 1)
    long = np.concatenate([np.zeros((1, b)), np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=2), 0)], 0)
    return dict(p=p, n=N, c=coul.reshape(-1, 3), f=F, m=m, uv=np.stack([tour, long], 2).reshape(-1, 2) * 3.2)


def pose(pieces):
    """Une surface par matière."""
    out = []
    for m in sorted({q["m"] for q in pieces}):
        L = [q for q in pieces if q["m"] == m]; o = np.cumsum([0] + [len(q["p"]) for q in L])
        out.append(dict(m=m, f=np.concatenate([q["f"] + o[i] for i, q in enumerate(L)]), **{k: np.concatenate([q[k] for q in L]) for k in ("p", "n", "c", "uv")}))
    return out


def bruit(z, a, graine):
    r = np.random.default_rng(graine); s = np.zeros(np.broadcast(z, a).shape)
    for k in range(9):
        s = s + np.sin(z * r.uniform(6, 60) + a * r.integers(1, 5) + r.uniform(0, 6.3)) * r.uniform(.3, 1)
    return s / 4


TOUR = 32
ANG = np.linspace(0, 2 * np.pi, TOUR, endpoint=False)


def tranche(l, e):
    """Section en amande : large de l, épaisse de e, arête douce au milieu."""
    c, s = np.cos(ANG), np.sin(ANG)
    return np.sign(c) * np.abs(c) ** .92 * l, np.sign(s) * np.abs(s) ** 1.12 * e


def tube(z, larg, ep, coul, m, creux=None):
    P = np.zeros((len(z), TOUR, 3))
    for i, zz in enumerate(z):
        P[i, :, 0], P[i, :, 1] = tranche(larg[i], ep[i]); P[i, :, 2] = zz
    if creux is not None:
        n_ = P[:, :, :2] / (np.linalg.norm(P[:, :, :2], axis=2, keepdims=True) + 1e-9); P[:, :, :2] += n_ * creux[:, :, None]
    return grille(P, coul, m)


def anneau(centre, axe, r, e, m, coul, a0=0., a1=2 * np.pi):
    axe = np.array(axe, float); axe /= np.linalg.norm(axe); u = np.cross(axe, [0, 0, 1] if abs(axe[2]) < .9 else [1, 0, 0]); u /= np.linalg.norm(u); v = np.cross(axe, u)
    t = np.linspace(a0, a1, 25); k = np.linspace(0, 2 * np.pi, 9)[:-1]
    d = np.cos(t)[:, None] * u + np.sin(t)[:, None] * v
    P = np.array(centre) + d[:, None] * (r + e * np.cos(k))[None, :, None] + axe * (e * np.sin(k))[None, :, None]
    return grille(P, np.full((25, 8, 3), 1.) * coul, m)


def boule(centre, r, m, coul, aplati=1.):
    t = np.linspace(0, np.pi, 9); k = ANG[::2]
    P = np.array(centre) + np.stack([np.sin(t)[:, None] * np.cos(k) * r, np.sin(t)[:, None] * np.sin(k) * r * aplati, np.repeat(-np.cos(t)[:, None], len(k), 1) * r], 2)
    return grille(P, np.full((9, len(k), 3), 1.) * coul, m)


NOIR = np.array([.030, .017, .011]); BRUN = np.array([.085, .043, .023]); FER = np.array([.80, .80, .84]); OR = np.array([.52, .40, .22])


def fourreau(nom, epee, bandes, corde):
    lame = np.concatenate([lire(p["attributes"]["POSITION"]) for p in next(m for m in J["meshes"] if m["name"] == epee)["primitives"][:1]]).astype(float)
    garde = max(lire(p["attributes"]["POSITION"])[:, 2].max() for p in next(m for m in J["meshes"] if m["name"] == epee)["primitives"][1:])
    z0, bout = garde + .006, lame[:, 2].max() + .022
    z = np.linspace(z0, bout, 170)
    l = np.array([np.abs(lame[np.abs(lame[:, 2] - x) < .03, 0]).max(initial=0) for x in z])
    l = np.maximum.accumulate(l[::-1])[::-1] # jamais plus étroit que ce qui doit passer
    l = np.convolve(np.pad(l, 12, "edge"), np.ones(25) / 25, "valid") + .009
    fin = np.clip((bout - z) / .05, 0, 1); l = np.maximum(l, .02) * np.sqrt(np.maximum(1 - (1 - fin) ** 2, .02)); e = .0185 * (1 - .28 * (z - z0) / (bout - z0)) * np.sqrt(np.maximum(1 - (1 - fin) ** 2, .02))
    A, Z = np.meshgrid(ANG, z); dessus = np.abs(np.sin(A))
    # cuir : arête repoussée, deux filets, couture sur la tranche, craquelures
    creux = .0016 * np.exp(-((np.abs(np.cos(A)) - .0) / .10) ** 2) * dessus - .0013 * np.exp(-((np.abs(np.cos(A)) - .55) / .05) ** 2) + .0005 * bruit(Z, A, 3)
    point = (np.cos(A) > .97) * (np.sin(Z * 2 * np.pi / .011) > 0); creux = creux + .0011 * point
    ombre = 1 - .45 * np.exp(-((np.abs(np.cos(A)) - .55) / .06) ** 2)
    for zc, dz in bandes:
        ombre *= 1 - .55 * np.exp(-(np.maximum(np.abs(Z - zc) - dz, 0) / .012) ** 2)
    use = np.clip(bruit(Z * 1.7, A, 11) * .5 + .5, 0, 1); arete = np.exp(-(np.cos(A) / .12) ** 2)
    c = (NOIR + (BRUN - NOIR) * np.clip(use * .55 + arete * .5, 0, 1)[..., None]) * ombre[..., None] * 1.5
    if corde: # lanière enroulée sous la bouche
        zz = (Z - corde[0]) / (corde[1] - corde[0]); dans = (zz > 0) & (zz < 1); pas = np.sin((Z / .0125 + A / (2 * np.pi)) * 2 * np.pi)
        creux = np.where(dans, .0024 + .0016 * pas, creux); c = np.where(dans[..., None], BRUN * (1.05 + .5 * pas[..., None]), c)
    pieces = [tube(z, l, e, c, CUIR, creux)]
    larg = lambda x: np.interp(x, z, l); ep = lambda x: np.interp(x, z, e)

    def ferrure(a, b, m, coul, sur=.0035, n_=26, pointe=False):
        x = np.linspace(a, b, n_); bord = np.minimum(x - a, b - x if not pointe else 1.)
        s = sur + .0028 * np.exp(-(bord / .0045) ** 2); s = np.concatenate([[-.002], s, [-.002 if not pointe else sur]]); x = np.concatenate([[a], x, [b]])
        ll = larg(x) + s; ee = ep(x) + s
        t = .78 + .3 * np.exp(-(np.concatenate([[0], bord, [0]]) / .005) ** 2)[:, None, None] - .22 * (np.clip(bruit(x[:, None] * 2, ANG[None], 5), 0, 1))[..., None]
        pieces.append(tube(x, ll, ee, np.broadcast_to(coul * t, (len(x), TOUR, 3)), m))
    ferrure(z0 - .002, z0 + .085, ACIER, FER); ferrure(z0 + .088, z0 + .096, LAITON, OR, .005, 8)
    # bouche : lèvre rentrante, l'intérieur reste noir
    x = np.array([z0 - .002, z0 - .004, z0 + .002, z0 + .05]); pieces.append(tube(x, larg(x) + np.array([.003, -.001, -.006, -.008]), ep(x) + np.array([.003, -.001, -.008, -.010]), np.stack([np.full((TOUR, 3), v) for v in (.35, .22, .04, .01)]), ACIER))
    ferrure(bout - .17, bout, ACIER, FER, .0035, 40, True); ferrure(bout - .176, bout - .170, LAITON, OR, .005, 8); pieces.append(boule([0, 0, bout + .006], .0125, LAITON, OR))
    for zc, dz in bandes:
        ferrure(zc - dz, zc + dz, ACIER, FER, .0045, 14)
        for s in (-1, 1):
            pieces.append(boule([0, s * (ep(zc) + .0075), zc], .0055, LAITON, OR))
            pieces.append(anneau([s * (larg(zc) + .013), 0, zc], [0, 1, 0], .012, .0026, LAITON, OR * .9))
    g.mesh(nom, pose(pieces), skinned=False)
    print(nom, "bouche %.3f bout %.3f, demi-largeur %.3f" % (z0, bout, l.max()), sum(len(q["f"]) for q in pieces), "triangles")


fourreau("FourreauDos", "Epee", [(.40, .011), (.86, .011)], (.325, .375))
fourreau("FourreauHanche", "EpeeLongue", [(.33, .009), (.56, .009)], None)

# ------------------------------------------------ harnais : sangles posées sur la cape, repère de l'os « haut »


def courbe(pts, n_):
    pts = np.array(pts, float); P = np.vstack([2 * pts[0] - pts[1], pts, 2 * pts[-1] - pts[-2]]); out = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1:i + 3]
        for t in np.linspace(0, 1, n_, endpoint=False):
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [pts[-1]])


def sangle(pts, dehors, l=.021, e=.0035):
    C = courbe(pts, 14); D = courbe(dehors, 14); T_ = np.gradient(C, axis=0); T_ /= np.linalg.norm(T_, axis=1, keepdims=True)
    D -= T_ * (D * T_).sum(1, keepdims=True); D /= np.linalg.norm(D, axis=1, keepdims=True); S = np.cross(T_, D)
    prof = [(-1, 0), (-.96, .8), (-.82, 1), (-.74, .72), (0, 1), (.74, .72), (.82, 1), (.96, .8), (1, 0), (.9, -1), (0, -1), (-.9, -1)]
    P = np.stack([C + S * a * l + D * b * e for a, b in prof], 1)
    c = np.stack([BRUN * v for v in (.9, 1.5, 1.2, .5, 1.15, .5, 1.2, 1.5, .9, .5, .4, .5)])[None] * (1 + .25 * rng.standard_normal((len(C), 1, 1)))
    return grille(P, np.broadcast_to(c, P.shape), CUIR), C, D, T_


CANT = np.radians(float(os.environ.get("CANT", 30))); d = np.array([np.sin(CANT), -np.cos(CANT), -.045]); d /= np.linalg.norm(d)
BOUCHE = np.array([-.10, .30, -.305]); sur = lambda z, x=0.: BOUCHE + d * (z - .23) + np.array([np.cos(CANT), np.sin(CANT), 0]) * x
pieces = []
z_ = lambda p: np.array(p, float)
haut_, bas_ = sur(.40), sur(.86)
H = [([(.150, .335, .055), (.150, .372, -.04), (.140, .345, -.16), (.115, .27, -.262), (.075, .20, -.318), haut_ + [.036, .004, .002]], [(.1, .5, 1), (0, 1, 0), (.1, .9, -.6), (.1, .3, -1), (0, 0, -1), (0, 0, -1)]),
     ([(-.236, .06, -.05), (-.262, .045, -.135), (-.19, .055, -.262), (-.11, .09, -.315), haut_ + [-.036, -.02, .002]], [(-1, 0, .2), (-1, 0, -.5), (-.4, 0, -1), (0, 0, -1), (0, 0, -1)]),
     ([(.232, .02, -.05), (.268, -.03, -.14), (.262, -.08, -.262), bas_ + [.034, .03, .004]], [(1, 0, .2), (1, 0, -.5), (.3, 0, -1), (0, 0, -1)])]
for pts, deh in H:
    q, C, D, T_ = sangle(pts, deh); pieces.append(q)
    i = int(len(C) * .62); c = C[i] + D[i] * .006; pieces.append(anneau(c, D[i], .024, .0032, LAITON, OR)) # boucle
    for k in (i + 7, i + 11):
        if k < len(C):
            pieces.append(boule(C[k] + D[k] * .004, .0045, LAITON, OR))
g.mesh("Harnais", pose(pieces), skinned=False)
g.save("models/fourreaux.glb")
