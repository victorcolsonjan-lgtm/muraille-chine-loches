"""Les six mercenaires de la planche, sur le squelette et les gestes captés de Vaelen.
python3 tools/make_mercs.py DOSSIER [nom...]  ->  models/mercs/*.glb   (DOSSIER : voir make_vaelen.py)
Pose de repos : bras le long du corps, D = x négatif, regard vers +Z."""
import sys, json, struct
import numpy as np
from pathlib import Path
from sculpt import Piece, MATS, bruit
from glb import Glb

V = np.array
SQ = (1, .68)
F = {}
GRIP = np.radians(38)
LAME = V([0, -np.sin(GRIP), np.cos(GRIP)])  # direction d'une arme au poing
TRAN = V([0, np.cos(GRIP), np.sin(GRIP)])


def fait(f):
    F[f.__name__] = f
    return f


def P(nom, poids, vox=.007, tris=6000):
    q = Piece(nom, vox=vox, tris=tris)
    q.poids = poids
    return q


def poing(c):
    return V([-.2295 if c == "D" else .2295, .985, .02])


class Lame:
    """Lame nette : section en losange à gouttière, sans passer par les volumes fondus."""
    cut = False

    def __init__(self, nom, poids, pts, larg, ep, col, sang=0.):
        self.nom, self.poids, self.a = nom, poids, (np.array(pts), np.array(larg), ep, col, sang)

    def maille(self, _g):
        from sculpt import rgb
        pts, larg, ep, col, sang = self.a
        R, C = [], []
        for i, (q, w) in enumerate(zip(pts, larg)):
            t = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
            n = np.cross(V([1., 0, 0]), t / np.linalg.norm(t))
            e = ep * min(1, w / larg[0] + .25)
            R.append([q + n * w, q + n * w * .35 + [e, 0, 0], q + [e * .55, 0, 0], q - n * w * .35 + [e, 0, 0], q - n * w, q - n * w * .35 - [e, 0, 0], q - [e * .55, 0, 0], q + n * w * .35 - [e, 0, 0]])
            C.append(np.where(np.random.default_rng(i).random((8, 1)) < sang * i / len(pts), rgb("6e1a14"), rgb(col)) * (.85 + .25 * np.random.default_rng(i + 90).random((8, 1))))
        P_, N, K, T = [], [], [], []
        for i in range(len(R) - 1):
            for j in range(8):
                k = (j + 1) % 8
                a, b, c, d = R[i][j], R[i][k], R[i + 1][k], R[i + 1][j]
                n = np.cross(c - a, d - b); n = n / (np.linalg.norm(n) + 1e-12)
                if n @ (a + b - pts[i] * 2) < 0: n = -n
                o = len(P_)
                P_ += [a, b, c, d]; N += [n] * 4; K += [C[i][j], C[i][k], C[i + 1][k], C[i + 1][j]]
                f = [[o, o + 1, o + 2], [o, o + 2, o + 3]]
                if np.cross(b - a, c - a) @ n < 0: f = [q[::-1] for q in f]
                T += f
        return V(P_), V(N), V(K), V(T), np.full(len(T), list(MATS).index("acier"))


def fil(o, L, larg, courbe=0., n=14, d=None, t=None):
    d, t = LAME if d is None else d, TRAN if t is None else t
    u = np.linspace(0, 1, n + 1)
    pts = [o + d * (.08 + (L - .08) * k) + t * courbe * np.sin(np.pi * .9 * k) ** 1.5 for k in u]
    w = larg * (1 + (.45 if courbe else 0) * np.sin(np.pi * u)) * (1 - .22 * u)
    w[-1] = .0012; w[-2] *= .62
    return pts, w


def poigne(b, c, col, g=1., mat="cuir"):
    """Poing refermé sur une poignée orientée selon LAME."""
    o, e = poing(c), -1 if c == "D" else 1
    b.cap((e * .2295, 1.06, .004), o + V([0, .035, -.008]), .029 * g, .036 * g, col, mat, .02)
    b.ell(o + V([e * .016, .012, 0]) - LAME * .004, V([.024, .040, .046]) * g, col, mat, .015)
    for i in range(4):
        q = o + LAME * (.034 - i * .0225)
        b.tor(q, .0245 * g, .0112 * g, col, mat, .004, a=(np.pi / 2 + GRIP, 0, 0))
        b.ell(q + V([e * .034 * g, .010, .004]), .0125 * g, col, mat, .006)
    return b.path([o + V([-e * .012, .03, .012]), o + LAME * .045 + V([-e * .030, .008, 0]), o + LAME * .058 + V([-e * .012, -.022, 0])], .0135 * g, .0105 * g, col, mat, .008)


def metal(b, col="7c7b78"):
    """Passe en acier tout ce qui porte cette teinte."""
    from sculpt import rgb
    b.q = [(f, lo, hi, c, "acier" if np.allclose(c, rgb(col)) else m, k, cut) for f, lo, hi, c, m, k, cut in b.q]
    return b


# ---------- pièces communes
PROF = [(.96, .150), (1.06, .140), (1.16, .148), (1.30, .180), (1.42, .194), (1.50, .165), (1.56, .085)]


def rayon(y, g=1.):
    return np.interp(y, [q[0] for q in PROF], [q[1] for q in PROF]) * g


def tronc(col, g=1., mat="tissu", tris=12000, vox=.006, epaules=True):
    b = P("tronc", "tronc", vox, tris)
    b.rev((0, 0, 0), [(y, r * g) for y, r in PROF], col, mat, .03, sq=SQ)
    for e in (-1, 1) if epaules else ():
        b.ell((e * .175 * g, 1.515, -.005), (.085, .055, .072), col, mat, .05).cap((e * .04, 1.60, -.015), (e * .15 * g, 1.535, -.01), .035, .040, col, mat, .05)
    return b.cap((0, 1.52, -.005), (0, 1.63, .005), .062, .054, col, mat, .04)


def sangle(b, a0, y0, a1, y1, col, g=1., l=.022, n=9, mat="cuir", ep=.42, sur=.004):
    """Lanière posée sur la poitrine, d'un angle et d'une hauteur à l'autre (0 = devant, positif = gauche)."""
    pts = []
    for t in np.linspace(0, 1, n):
        y, a = y0 + (y1 - y0) * t, np.radians(a0 + (a1 - a0) * t)
        r = rayon(y, g) + sur
        pts.append((V([np.sin(a) * r, y, np.cos(a) * r * SQ[1]]), a))
    for (p, a), (q, _) in zip(pts, pts[1:]):
        d = q - p
        b.box((p + q) / 2, (l, np.linalg.norm(d) * .56, l * ep), col, mat, .006, a=orienter(d, a))
    return [p for p, _ in pts]


def orienter(d, a):
    """Angles qui alignent Y sur d avec la face tournée vers l'angle a."""
    y = d / np.linalg.norm(d)
    z = V([np.sin(a), 0, np.cos(a)])
    z = z - y * (z @ y); z /= np.linalg.norm(z)
    x = np.cross(y, z)
    M = np.stack([x, y, z], 1)
    return (np.arctan2(M[2, 1], M[2, 2]), -np.arcsin(np.clip(M[2, 0], -1, 1)), np.arctan2(M[1, 0], M[0, 0]))


def boucle(b, p, s=.03, col="8a7a58", a=0.):
    p = V(p)
    return b.box(p, (s, s, .008), col, "acier", .003, a=(0, a, 0)).box(p + [np.sin(a) * .006, 0, np.cos(a) * .006], (s * .55, s * .55, .008), "2a1e14", "cuir", .002, a=(0, a, 0))


def ceinture(b, y, h, col, g=1., boucl=True, dr=.006, tilt=0.):
    r = rayon(max(y, .97), g) + dr
    b.rev((0, y, 0), [(-h, r), (h, r * .995)], col, "cuir", .004, sq=SQ, a=(0, 0, tilt))
    return boucle(b, (0, y, r * SQ[1] + .004), h * 1.05) if boucl else b


def jupe(col, y0, r1, g=1., jag=.05, folds=9, fente=0., mat="tissu", seed=0, amp=.07, tris=7000, y1=1.0, shell=.014, sq=(1, .74)):
    b = P("jupe", "jupe", .0065, tris)
    r0 = rayon(1.0, g) + .012
    b.rev((0, 0, 0), [(y0, r1), ((y0 + y1) / 2, r0 * .55 + r1 * .45), (y1, r0)], col, mat, .01, folds=folds, amp=amp, jag=jag, shell=shell, sq=sq, seed=seed)
    if fente:
        b.cap((0, y0 - .1, .3), (0, y1 - .10, .3), fente, fente * .15, col, mat, .01, True, s=(1, 1, 4))
    return b


def jambe(c, pant, botte, g=1., revers=.42, frange=0, genou=None, tris=6500):
    e = -1 if c == "D" else 1
    x = e * .1
    b = P("jambe" + c, "jambe" + c, .0065, tris)
    b.cap((x, .93, 0), (x * 1.02, .52, .005), .092 * g, .066 * g, pant, "tissu", .03).cap((x, .52, .005), (x, .20, -.012), .066 * g, .047 * g, pant, "tissu", .03)
    for i in range(5):  # plis
        b.tor((x, .62 - i * .035, .002), .068 * g + .001, .0045, pant, "tissu", .012, a=(.25 * (-1) ** i, 0, .22 * (-1) ** i))
    b.cap((x, revers, -.004), (x, .16, -.014), .070 * g, .052 * g, botte, "cuir", .015).cap((x, .16, -.012), (x, .075, -.005), .052 * g, .050 * g, botte, "cuir", .02)
    b.cap((x, .05, -.035), (x + e * .008, .045, .12), .046, .040, botte, "cuir", .03, s=(1.05, .95, 1)).cap((x + e * .008, .042, .12), (x + e * .01, .038, .165), .040, .032, botte, "cuir", .02, s=(1.1, .8, 1))
    b.box((x + e * .005, .010, .05), (.045, .010, .135), "1c140e", "cuir", .008, rd=.009)
    b.rev((x, revers, -.004), [(-.075, .083 * g), (0, .077 * g), (.012, .066 * g)], botte, "cuir", .006, folds=5, amp=.05, jag=.045, seed=3 + e)
    for y in (.13, .19):
        b.tor((x, y, -.012), .055 * g, .0065, "3a2616", "cuir", .004, a=(.12, 0, 0))
    for i in range(frange):
        a = i / frange * 2 * np.pi
        d = V([np.sin(a), 0, np.cos(a)])
        r = (.077 + .012 * (i % 3)) * g
        b.cap(V([x, revers + .035, 0]) + d * r * .85, V([x, revers - .04 - .03 * ((i * 7) % 5) / 4, 0]) + d * r * 1.25, .015, .003, "5c5044" if i % 2 else "3e342a", "poil", .008)
    if genou:
        b.ell((x, .53, .060 * g), (.056, .066, .032), genou[0], genou[1], .004).tor((x, .53, .074 * g), .044, .005, "2c2018", "cuir", .003, a=(np.pi / 2, 0, 0)).ell((x, .53, .088 * g), .013, "8a7a5c", "acier", .004)
        b.tor((x, .53, 0), .073 * g, .010, "2c2018", "cuir", .006, a=(.1, 0, 0))
    return b


def bras(c, manche, brassard, gant, g=1., nu=False, avant_nu=False, lac=5, ouverte=None, tris=8500):
    e = -1 if c == "D" else 1
    x = e * .2295
    b = P("bras" + c, "bras" + c, .006, tris)
    m = "chair" if nu else "tissu"
    b.cap((x * .95, 1.535, -.005), (x, 1.33, -.005), .056 * g, .049 * g, manche, m, .03).ell((x * .955, 1.515, -.005), V([.062, .062, .064]) * g, manche, m, .03)
    b.ell((x * 1.01, 1.44, .016), V([.052, .080, .050]) * g, manche, m, .03)
    b.cap((x, 1.33, -.005), (x, 1.07, .004), .050 * g, .035 * g, manche, m, .02).ell((x * 1.01, 1.25, .004), V([.050, .075, .047]) * g, manche, m, .03)
    if not nu:
        for i in range(5):
            b.tor((x, 1.40 - i * .032, -.003), .049 * g, .004, manche, m, .010, a=(.2 * (-1) ** i, 0, .25 * (-1) ** i))
    b.rev((x, 0, .002), [(1.075, .046 * g), (1.15, .053 * g), (1.255, .061 * g)], brassard, "cuir", .004, sq=(1, .95))
    for i in range(lac):
        b.tor((x, 1.09 + i * .15 / max(lac - 1, 1), .002), (.047 + .013 * i / max(lac - 1, 1)) * g + .002, .0058, "2e1f14", "cuir", .003, a=(.05, 0, .08 * (-1) ** i))
        b.ell((x + e * (.050 + .012 * i / max(lac - 1, 1)) * g, 1.10 + i * .15 / max(lac - 1, 1), .012), .008, "8f8064", "acier", .003)
    m = "chair" if avant_nu else "cuir"
    if ouverte is None:
        return poigne(b, c, gant, min(g, 1.15), m)
    return b.main((x, 1.06, .004), (0, -1, .10), gant, 1.12 * min(g, 1.1), mat=m, up=(-e, 0, 0), open_=ouverte)


def tete(peau, barbe=None, cheveux=None, masque=None, tris=17000, longue=0.):
    """Visage d'homme : crâne, tempes, arcades, paupières, globe et iris, nez à narines, pommettes, lèvres, mâchoire, barbe en mèches."""
    h = P("tete", "tete", .0029, tris)
    c = V([0, 1.70, .012])
    k = lambda *a: c + V(a)
    rouge = "a97c66" if not masque else peau
    # masses
    h.ell(k(0, .030, -.020), (.0735, .090, .092), peau, "chair", .02).ell(k(0, .040, .030), (.058, .052, .045), peau, "chair", .02)
    h.ell(k(0, -.040, .024), (.054, .062, .054), peau, "chair", .025).ell(k(0, -.092, .054), (.021, .017, .019), peau, "chair", .016)
    h.cap(k(0, -.12, -.01), k(0, -.05, -.015), .050, .052, peau, "chair", .03)
    for e in (-1, 1):
        h.cap(k(e * .058, -.035, -.006), k(e * .050, -.074, .012), .017, .016, peau, "chair", .018).cap(k(e * .050, -.074, .012), k(e * .014, -.095, .050), .015, .013, peau, "chair", .016)
        h.ell(k(e * .045, -.016, .044), (.020, .015, .019), peau, "chair", .024).ell(k(e * .036, -.026, .058), (.015, .013, .010), rouge, "chair", .020)
        h.ell(k(e * .050, -.048, .058), (.010, .015, .010), peau, "chair", .016, True)  # creux de la joue
        h.cap(k(e * .010, .025, .081), k(e * .046, .029, .062), .0105, .0085, peau, "chair", .010)  # arcade
        h.ell(k(e * .032, .004, .084), (.0165, .0100, .012), peau, "chair", .009, True)  # orbite
        h.ell(k(e * .032, .004, .0655), .0128, "8f877b", "chair", .0004).ell(k(e * .0315, .0035, .0755), (.0062, .0062, .0040), "35505c", "chair", .0003).ell(k(e * .0315, .0035, .0782), (.0030, .0030, .0020), "050505", "chair", .0002)
        haut = [(.0175, .0010, .0745), (.023, .0066, .0792), (.032, .0082, .0802), (.041, .0062, .0757), (.0475, .0015, .0675)]
        bas = [(.0175, .0010, .0745), (.024, -.0034, .0777), (.032, -.0048, .0782), (.041, -.0032, .0737), (.0475, .0015, .0675)]
        h.path([k(e * x, y, z) for x, y, z in haut], .0036, .0032, peau, "chair", .0025).path([k(e * x, y, z) for x, y, z in bas], .0022, .0022, peau, "chair", .0025)
        h.path([k(e * x, y - .0022, z + .0012) for x, y, z in haut[1:]], .0011, .0010, "20120c", "poil", .0004)  # cils
        for i in range(9):  # sourcil, poil par poil
            t = i / 8
            q = k(e * (.013 + .038 * t), .0285 + .0065 * np.sin(t * 2.2), .0915 - .022 * t ** 1.6)
            h.cap(q, q + [e * .0085, .0030 - .004 * t, -.002], .0036, .0018, cheveux or "3a2c20", "poil", .0008)
        h.ell(k(e * .0105, -.024, .0905), (.0078, .0068, .0095), peau, "chair", .004).ell(k(e * .0062, -.0305, .0945), (.0034, .0030, .0052), "2a120e", "chair", .0015, True)  # narine
        h.cap(k(e * .017, -.023, .084), k(e * .029, -.050, .073), .0022, .0016, peau, "chair", .004, True)  # sillon
        h.ell(k(e * .0755, -.002, -.008), (.008, .027, .016), peau, "chair", .006).ell(k(e * .083, .001, -.004), (.004, .017, .009), rouge, "chair", .004, True).ell(k(e * .0765, -.024, -.002), (.006, .008, .007), peau, "chair", .004)
        h.cap(k(e * .046, -.085, -.030), k(e * .014, -.150, .030), .0105, .009, peau, "chair", .014)  # muscle du cou
    h.path([k(0, .020, .0835), k(0, .004, .0915), k(0, -.012, .0990)], .0072, .0080, peau, "chair", .007).ell(k(0, -.0195, .1010), (.0098, .0088, .0095), rouge, "chair", .005)
    if not masque:
        h.path([k(-.024, -.0525, .0745), k(-.010, -.0480, .0850), k(0, -.0495, .0865), k(.010, -.0480, .0850), k(.024, -.0525, .0745)], .0036, .0036, "8d6151", "chair", .003)
        h.path([k(-.021, -.0555, .0750), k(0, -.0595, .0855), k(.021, -.0555, .0750)], .0042, .0042, "966757", "chair", .003)
        h.path([k(-.024, -.0530, .0790), k(0, -.0532, .0900), k(.024, -.0530, .0790)], .0010, .0010, "240e0c", "chair", .0012)
    if barbe:
        g = np.random.default_rng(9)
        for i in range(190):
            a = g.uniform(-1.5, 1.5); t = g.random() ** .8
            y = -.040 - .052 * t - .010 * np.cos(a)
            r = V([np.sin(a) * (.0615 - .020 * t), y, .018 + np.cos(a) * (.0600 - .004 * t)])
            L = (.013 + .015 * t + longue * t * max(0, np.cos(a * .9)) * 1.25) * g.uniform(.75, 1.2)
            o = V([np.sin(a) * .15 - r[0] * 2.2 * t, -1, .28 * np.cos(a)]); o /= np.linalg.norm(o)
            if abs(a) < .50 and -.062 < y < -.040:
                continue
            q = c + r
            h.path([q, q + o * L * .55 + [0, 0, .002], q + o * L], .0052, .0016, barbe, "poil", .0022)
        for e in (-1, 1):
            for i in range(9):
                t = i / 8
                q = k(e * (.003 + .022 * t), -.0385 - .006 * t, .0915 - .013 * t)
                h.cap(q, q + [e * .010, -.0125 - .006 * t, -.004], .0040, .0016, barbe, "poil", .0016)
    return h


def capuche(col, tris=8000, ouvert=.075, col2=None):
    h = P("capuche", "capuche", .0055, tris)
    h.ell((0, 1.735, -.018), (.118, .142, .128), col, "tissu", .02).cap((0, 1.80, -.03), (0, 1.865, -.055), .075, .022, col, "tissu", .05).cap((0, 1.62, -.02), (0, 1.56, -.01), .115, .135, col, "tissu", .05, s=(1, 1, .85))
    h.ell((0, 1.672, .075), (ouvert, .098, .115), col, "tissu", .012, True).ell((0, 1.72, -.005), (.092, .112, .098), "14100c", "tissu", .008, True)
    h.path([(-ouvert * .99, 1.61, .055), (-ouvert * 1.05, 1.69, .068), (-ouvert * .72, 1.755, .074), (0, 1.785, .078), (ouvert * .72, 1.755, .074), (ouvert * 1.05, 1.69, .068), (ouvert * .99, 1.61, .055)], .010, .010, col, "tissu", .012)
    return h


def foulard(b, col, y=1.60, r=.105, n=3):
    for i in range(n):
        b.tor((0, y - i * .024, .008 + i * .006), r + i * .018, .023, col, "tissu", .012, a=(.16 - .1 * i, 0, .12 * (-1) ** i))
    return b


def pelerine(col, y0, r1, jag, tris=9000, seed=0, folds=11, amp=.08, y1=1.60):
    b = P("pelerine", "pelerine", .0065, tris)
    return b.rev((0, 0, -.005), [(y0, r1), (1.46, .268), (1.535, .220), (y1, .11)], col, "tissu", .01, folds=folds, amp=amp, jag=jag, shell=.016, sq=(1, .70), seed=seed)


def cape(col, y0, tris=9000, seed=0, jag=.32, l=.27):
    b = P("cape", "cape", .008, tris)
    b.rev((0, 0, -.03), [(y0, l * 1.12), (1.0, l), (1.38, .235), (1.53, .16)], col, "tissu", .01, folds=8, amp=.09, jag=jag, shell=.014, sq=(1, .72), seed=seed)
    return b.box((0, 1.0, .20), (.6, .9, .235), col, "tissu", .01, True)


def sacoche(b, p, s, col="4e3420", a=0.):
    p, s = V(p, float), V(s, float)
    n = V([np.sin(a), 0, np.cos(a)])
    b.box(p, s, col, "cuir", .008, a=(0, a, 0), rd=.014).box(p + [0, s[1] * .45, 0] + n * s[2] * .35, (s[0] * 1.06, s[1] * .55, s[2] * .8), "5e4028", "cuir", .004, a=(.08, a, 0), rd=.01)
    return b.ell(p + n * s[2] * 1.2 + [0, -.002, 0], .008, "9a8a66", "acier", .003)


def epee(c, L, larg, garde=.09, col="9a9a98", poignee="3a2416", sang=False, courbe=0., pommeau=.02, nom="arme", bout=.004):
    o = poing(c)
    b = P(nom, "main" + c, .0045, 4200)
    b.cap(o - LAME * .13, o + LAME * .075, .0135, .0145, poignee, "cuir", .004).ell(o - LAME * .145, pommeau, "6a5a40", "acier", .004)
    for i in range(6):
        q = o - LAME * (.11 - i * .032)
        b.tor(q, .0145, .003, "1e140c", "cuir", .002, a=(np.pi / 2 + GRIP, 0, 0))
    if garde:
        b.path([o + LAME * .085 + TRAN * garde + LAME * .02, o + LAME * .08, o + LAME * .085 - TRAN * garde + LAME * .02], .010, .010, "6a5a40", "acier", .004)
        for e in (-1, 1):
            b.ell(o + LAME * .105 + TRAN * garde * e, .014, "6a5a40", "acier", .003)
    b.fil = Lame(nom + "_fil", "main" + c, *fil(o, L, larg, courbe), max(.0045, larg * .16), col, .55 if sang else 0.)
    return b


# ---------- les six
NOIR, CU, CUF, FER, TER = "3a3834", "5c3c24", "3a2516", "8a8a88", "4a4438"


@fait
def ecorcheur():
    t = tronc("4a4236", .97)
    for a in (-30, -10, 10, 30):  # coutures du gambeson
        sangle(t, a, 1.12, a * 1.1, 1.50, "3a332a", .97, .004, 7, "tissu", 1.2, 0)
    for s in (-1, 1):
        p = sangle(t, s * 34, 1.51, -s * 42, 1.17, CU, .97, .021)
        for q in p[4:8]:
            t.box(q + [0, 0, .012], (.016, .022, .010), "6a4629", "cuir", .004)
        boucle(t, p[1] + [0, .01, .012], .024, a=s * .5)
    ceinture(t, 1.03, .024, CU, .97)
    ceinture(t, .985, .017, CUF, .99, False, .012, .10)
    j = jupe("4a4236", .70, .215, .97, .05, 7, .07, seed=2)
    sacoche(j, (-.165, .93, .05), (.042, .05, .024), a=-1.1); sacoche(j, (.17, .94, .03), (.036, .045, .022), a=1.2)
    h = tete("a57a5f", None, "2a2018", True)
    c = V([0, 1.70, .012])
    h.ell(c + [0, -.050, .036], (.066, .062, .062), "2e2c2a", "cuir", .006).cap(c + [0, -.012, .092], c + [0, -.075, .094], .013, .020, "3a3734", "cuir", .012)
    for e in (-1, 1):
        for i in range(3):
            h.cap(c + [e * .022, -.045 - i * .014, .096 - i * .004], c + [e * .042, -.045 - i * .013, .078 - i * .004], .002, .002, "0c0a08", "cuir", .002, True)
    pe = foulard(pelerine("45423c", 1.36, .305, .05, seed=4), "4a4740")
    a = [bras(q, "443c31", "3e362c", "2c241c", .95, lac=4) for q in "DG"]
    for q, e in zip(a, (-1, 1)):
        q.rev((e * .2295, 0, .004), [(1.10, .052), (1.18, .058), (1.24, .064)], "5a5650", "acier", .003, sq=(1, .9))
        q.box((e * .2295, 1.42, 0), (.066, .045, .062), "3a2a1c", "cuir", .006, rd=.02)
    a[1].cap((.262, 1.20, .036), (.262, 1.02, .05), .009, .009, "3a2516", "cuir", .004)
    d = epee("G", .36, .017, 0, pommeau=.014, nom="dague")
    return [t, j, h, capuche("45423c"), pe, *a, jambe("D", "3c352b", "33261a", .95), jambe("G", "3c352b", "33261a", .95), cape("2e2c29", .42, seed=3), epee("D", .52, .026, .06), d], .97


@fait
def avantgarde():
    t = tronc("7c7b78", 1.16, "acier", 14000)
    t.ell((0, 1.36, .04), (.188, .165, .125), "84837f", "acier", .03).cap((0, 1.50, .152), (0, 1.12, .160), .008, .008, "9a9996", "acier", .015)
    g = np.random.default_rng(5)
    for i in range(13):  # rayures rouillées
        a, y = g.uniform(-45, 45), g.uniform(1.18, 1.46)
        sangle(t, a, y, a + g.uniform(-22, 22), y + g.uniform(-.07, .07), "6e4026", 1.17, .003, 4, "acier", 1.2, -.002)
    t.rev((0, 0, 0), [(1.50, .205), (1.55, .165), (1.60, .115)], "8a8986", "acier", .004, sq=SQ, shell=.02)
    p = sangle(t, -36, 1.52, -52, 1.20, CU, 1.17, .02); boucle(t, p[2] + [0, 0, .012], .028, a=-.5)
    ceinture(t, 1.045, .030, CU, 1.18); t.box((.012, .90, .165), (.018, .13, .008), CU, "cuir", .004)
    j = jupe("4c4c4a", .64, .245, 1.18, .07, 10, 0., "acier", 5, .06, 10000)
    for e in (-1, 1):  # tassettes
        for i in range(4):
            j.rev((e * .105, .80 + i * .052, .0), [(-.036, .152 - i * .006), (.03, .140 - i * .006)], "7c7b78", "acier", .004, sq=(1, 1.08), shell=.018)
    j.box((0, .8, .2), (.066, .3, .17), "4c4c4a", "acier", .006, True).rev((0, 0, 0), [(.62, .205), (.8, .185), (1.0, .165)], "45453f", "acier", .006, folds=22, amp=.028, jag=.08, shell=.02, sq=(1, .74), seed=4)
    j.lanterne((.235, .96, -.10), .62, col="6a4a28")
    h = tete("b08468", "4a3522", "3a2a1c", longue=.012)
    c = V([0, 1.70, .012])
    hm = P("heaume", "tete", .0045, 8000)
    hm.ell(c + [0, .045, -.012], (.102, .118, .118), "8a8986", "acier", .02).cap(c + [0, .14, -.012], c + [0, .195, -.012], .03, .004, "8a8986", "acier", .04)
    hm.ell(c + [0, -.03, -.005], (.106, .10, .112), "8a8986", "acier", .03).ell(c + [0, .02, -.005], (.090, .105, .102), "14110e", "acier", .004, True)
    hm.box(c + [0, -.075, .09], (.046, .075, .09), "8a8986", "acier", .012, True, rd=.03).box(c + [0, .004, .10], (.066, .017, .07), "8a8986", "acier", .008, True)
    hm.tor(c + [0, .032, -.012], .104, .009, "a09a88", "acier", .004).path([c + [0, .195, -.012], c + [0, .14, .068], c + [0, .06, .105], c + [0, -.012, .112]], .008, .009, "a09a88", "acier", .005)
    for e in (-1, 1):
        hm.path([c + [e * .012, .024, .108], c + [e * .05, .028, .088], c + [e * .068, .006, .07]], .007, .006, "a09a88", "acier", .004)
    pa = P("fourrure", "haut", .007, 11000)
    foulard(pa, "3a372f", 1.60, .10, 2)
    for i in range(230):  # peau de loup sur l'épaule gauche
        u, w = g.uniform(-.7, 1.9), g.uniform(0, 1)
        o = V([.09 + .20 * w, 1.60 - .10 * w ** 1.6, 0]) + V([0, 0, .10 * np.cos(u * 1.2)])
        d = V([.5 + w * .5, -.8 - w * .5, .5 * np.cos(u * 1.2) + g.uniform(-.2, .2)])
        pa.cap(o, o + d * g.uniform(.055, .10), .026, .003, ["6e604e", "8c7c66", "54483a", "a3927a"][i % 4], "poil", .010)
    a = [bras(q, "4a3626", "7c7b78", "4a3a2c", 1.18, lac=0) for q in "DG"]
    for q, e in zip(a, (-1, 1)):
        x = e * .2295
        q.rev((x, 0, 0), [(1.08, .062), (1.17, .068), (1.27, .078)], "84837f", "acier", .003).tor((x, 1.10, 0), .064, .006, "a09a88", "acier", .003).tor((x, 1.255, 0), .077, .007, "a09a88", "acier", .003)
        q.ell((x + e * .02, 1.325, -.015), (.068, .062, .068), "84837f", "acier", .006)
        q.box((x, 1.02, .012), (.030, .055, .040), "84837f", "acier", .008, rd=.018)
    a[0].ell((-.250, 1.535, 0), (.110, .085, .108), "84837f", "acier", .01).tor((-.235, 1.575, 0), .086, .009, "a09a88", "acier", .006, a=(0, 0, .55))
    a[0].box((-.165, 1.625, .0), (.011, .062, .080), "84837f", "acier", .006, a=(0, 0, .25), rd=.01).ell((-.265, 1.53, .102), .018, "7a5a38", "acier", .004)
    for i in range(4):
        a[0].rev((-.238, 1.465 - i * .042, 0), [(-.03, .088 - i * .004), (.025, .078 - i * .004)], "7c7b78", "acier", .003, sq=(1, .95), shell=.018)
    L = [jambe(q, "3a332a", "7c7b78", 1.12) for q in "DG"]
    for q, e in zip(L, (-1, 1)):
        x = e * .1
        q.rev((x, 0, -.004), [(.13, .062), (.28, .082), (.46, .086)], "7c7b78", "acier", .004).cap((x, .44, .080), (x, .15, .055), .006, .006, "a09a88", "acier", .010)
        q.ell((x, .53, .045), (.080, .080, .055), "8a8986", "acier", .006).box((x + e * .085, .54, .02), (.006, .05, .04), "8a8986", "acier", .006, a=(0, 0, -e * .3), rd=.004).tor((x, .47, .0), .088, .007, "a09a88", "acier", .003)
        q.rev((x, 0, 0), [(.60, .098), (.74, .110)], "7c7b78", "acier", .004)
        for i in range(4):
            q.cap((x + e * .007 - .04, .05, .03 + i * .032), (x + e * .007 + .04, .05, .03 + i * .032), .022, .022, "7c7b78", "acier", .004)
    s = P("bouclier", "avantG", .007, 6000)
    o = V([.335, 1.16, .02])
    s.ell(o, (.045, .30, .30), "5e5a54", "acier", .01).box(o - [.06, 0, 0], (.05, .4, .4), "5e5a54", "acier", .006, True)
    for r, w, k in ((.285, .014, "8a8070"), (.17, .009, "8a8070"), (.075, .010, "9a9080")):
        s.tor(o + [.006 + (.285 - r) * .11, 0, 0], r, w, k, "acier", .004, a=(0, 0, np.pi / 2))
    s.ell(o + [.04, 0, 0], .05, "8a8070", "acier", .01).cap(o + [.06, 0, 0], o + [.16, 0, 0], .022, .002, "a09a88", "acier", .008)
    for i in range(8):
        a_ = i * np.pi / 4
        q = o + V([.022, np.cos(a_) * .225, np.sin(a_) * .225])
        s.cap(q, q + [.065, 0, 0], .015, .002, "a09a88", "acier", .006).cap(o + [.036, 0, 0], q, .007, .007, "6a5c48", "acier", .005)
    e_ = epee("D", 1.18, .046, .12, "a2a2a0", pommeau=.026)
    return [t, j, h, hm, pa, *a, *[metal(q) for q in L], s, e_], 1.07


@fait
def arbaletrier():
    t = tronc("40382e", 1.0)
    for s, y in ((1, 1.50), (-1, 1.52), (-1, 1.44)):
        p = sangle(t, s * 32, y, -s * 44, y - .32, CU, 1., .020)
        boucle(t, p[2] + [0, 0, .010], .022, a=s * .4)
        for q in p[4:8]:
            t.box(q + [0, 0, .012], (.013, .024, .010), "6a4629", "cuir", .004)
    ceinture(t, 1.03, .025, CU)
    j = jupe("4a3a2a", .68, .222, 1., .07, 8, .06, "cuir", 6)
    sacoche(j, (-.12, .93, .10), (.040, .045, .022), a=-.6)
    j.box((-.205, .86, -.02), (.032, .11, .045), CUF, "cuir", .006, a=(0, 0, -.12), rd=.02)
    for i in range(6):  # carreaux
        q = V([-.215 + .014 * (i % 3), .96, -.045 + .022 * (i // 3) + .01 * (i % 2)])
        j.cap(q, q + [-.012, .10, 0], .004, .004, "8a7050", "bois", .002).box(q + [-.012, .10, 0], (.010, .022, .0025), "2a2a2c", "poil", .002, a=(0, i, 0), rd=.001)
    h = tete("b58a6c", "6a5038", "4a3826", longue=-.012)
    pl = P("plumes", "haut", .0065, 14000)
    foulard(pl, "3e3c38", 1.60, .105)
    g = np.random.default_rng(8)
    for r in range(4):  # quatre rangs de plumes de corbeau
        n = 24 + r * 5
        for i in range(n):
            a = (i + .5 * (r % 2)) / n * 2 * np.pi
            if abs(np.cos(a)) > .93 and np.cos(a) > 0:
                continue
            d = V([np.sin(a), 0, np.cos(a) * .72])
            R0, y = .16 + r * .035, 1.565 - r * .034
            o = d * R0 + [0, y, -.005]
            q = d * (R0 + .085 + .03 * g.random()) + [0, y - .085 - .05 * g.random(), -.005]
            pl.cap(o, (o + q) / 2, .010, .019, ["23252a", "2e3138", "1a1b1f"][i % 3], "poil", .003, s=(1, .5, 1)).cap((o + q) / 2, q, .019, .002, ["23252a", "2e3138", "1a1b1f"][i % 3], "poil", .003, s=(1, .5, 1))
    a = [bras(q, "443626", "4a3220", "3a2a1c", 1., lac=6) for q in "DG"]
    x = P("arbalete", "mainD", .0052, 9000)
    o = poing("D") + LAME * .10
    x.box(o + LAME * .10, (.020, .024, .28), "6a4526", "bois", .006, a=(GRIP, 0, 0), rd=.01).box(o - LAME * .27 - TRAN * .02, (.018, .045, .10), "6a4526", "bois", .02, a=(GRIP, 0, 0), rd=.014)
    x.box(o + LAME * .16 + TRAN * .028, (.010, .008, .24), "7a7a78", "acier", .003, a=(GRIP, 0, 0)).cap(o + LAME * .02 + TRAN * .044, o + LAME * .44 + TRAN * .044, .005, .004, "a08a60", "bois", .002).cap(o + LAME * .44 + TRAN * .044, o + LAME * .50 + TRAN * .044, .011, .001, "9a9a98", "acier", .002)
    A = o + LAME * .36 + TRAN * .012
    for e in (-1, 1):
        x.path([A, A + V([e * .13, 0, 0]) - LAME * .02, A + V([e * .25, 0, 0]) - LAME * .08, A + V([e * .33, 0, 0]) - LAME * .17], .017, .009, "5a5650", "acier", .006)
        x.cap(A + V([e * .33, 0, 0]) - LAME * .17, o + LAME * .05 + TRAN * .04, .0032, .0032, "b8a888", "tissu", .002)
        x.cap(o + LAME * .38, o + LAME * .50 + V([e * .05, 0, 0]), .006, .006, "6a6a68", "acier", .003)
    x.cap(o + LAME * .50 - V([.05, 0, 0]), o + LAME * .50 + V([.05, 0, 0]), .006, .006, "6a6a68", "acier", .003).path([o - TRAN * .02 - LAME * .02, o - TRAN * .05 - LAME * .05, o - TRAN * .05 - LAME * .10], .005, .005, "6a6a68", "acier", .003)
    return [t, j, h, capuche("3c3a37"), pl, *a, *[jambe(q, "3a332a", "3a2a1c", 1., genou=("5a4a38", "cuir")) for q in "DG"], cape("26262a", .30, seed=7, l=.29), x], 1.0


@fait
def massacreur():
    peau = "b98a70"
    t = tronc(peau, 1.12, "chair", 26000, .005)
    for e in (-1, 1):
        t.ell((e * .088, 1.440, .094), (.088, .052, .044), peau, "chair", .030, a=(.25, 0, e * -.18)).ell((e * .165, 1.30, -.02), (.055, .13, .09), peau, "chair", .04)
        for i in range(3):
            t.ell((e * .035, 1.325 - i * .056, .119 - i * .004), (.033, .025, .017), peau, "chair", .009)
        t.cap((e * .015, 1.530, .072), (e * .15, 1.535, .050), .011, .010, peau, "chair", .015)
    g = np.random.default_rng(9)
    for i in range(16):  # cicatrices
        a, y = g.uniform(-60, 60), g.uniform(1.14, 1.50)
        sangle(t, a, y, a + g.uniform(-14, 14), y + g.uniform(-.06, .06), "8a2a22", 1.12, .0032, 4, "chair", 1.6, .002)
    p = sangle(t, -30, 1.56, 58, 1.17, CUF, 1.13, .030, 11, ep=.32); q = sangle(t, 32, 1.57, -58, 1.20, CUF, 1.13, .026, 11, ep=.32)
    for w in (p[3], q[2], p[8]):
        boucle(t, w + [0, 0, .010], .028, "7a6a4c")
    t.box((0, 1.355, .162), (.036, .036, .010), "7a6a4c", "acier", .004, a=(0, 0, .78))
    ceinture(t, 1.055, .055, CUF, 1.10, False, .008); ceinture(t, 1.09, .010, CU, 1.10, False, .016); ceinture(t, 1.02, .010, CU, 1.10, False, .016)
    t.box((0, 1.055, .128), (.052, .052, .012), "6a5c44", "acier", .004, a=(0, 0, .785)).ell((0, 1.055, .142), (.018, .030, .010), "8a7a5a", "acier", .004)
    j = jupe("4a3c30", .60, .235, 1.14, .16, 7, 0., "tissu", 9, .10, 9000)
    j.rev((0, 0, .02), [(.42, .10), (.7, .12), (1.0, .14)], "443628", "cuir", .01, folds=4, amp=.10, jag=.14, sq=(.8, 1.0), seed=2, shell=.02)
    for e in (-1, 1):
        j.path([(e * .06, 1.0, .135), (e * .15, .90, .12), (e * .20, .93, .02)], .016, .016, CU, "cuir", .006)
    j.chaine((.225, 1.0, .02), (.235, .42, .03), .020, "5a5650", mat="acier")
    h = tete(peau, "3c2a1c", "3a2a1c", longue=.045)
    c = V([0, 1.70, .012])
    h.ell(c + [0, .062, -.030], (.052, .064, .085), "3a2a1c", "poil", .006)
    for i in range(5):  # tresses plaquées
        x = (i - 2) * .020
        for k in range(12):
            f = -.75 + k * .24
            h.ell(c + [x * (1 - .25 * (k > 8)), .032 + (.098 - abs(x) * .35) * np.cos(f), -.022 - .098 * np.sin(f)], (.0115, .0115, .0135), "4c3826", "poil", .004)
    h.cap(c + [.022, .05, .078], c + [.040, -.035, .068], .0022, .0018, "8a2a22", "chair", .002)
    ep = P("epaule", "epaule", .007, 6000)
    ep.ell((-.240, 1.535, 0), (.120, .080, .115), CUF, "cuir", .01).box((-.185, 1.60, 0), (.085, .012, .085), "46301e", "cuir", .012, a=(0, 0, .45), rd=.01).tor((-.215, 1.585, 0), .088, .009, "6a5a40", "cuir", .005, a=(0, 0, .5))
    for i in range(2):
        ep.rev((-.245, 1.465 - i * .05, 0), [(-.035, .098 - i * .006), (.03, .085 - i * .006)], "46301e", "cuir", .004, sq=(1, .98), shell=.018)
    for i in range(5):
        a_ = -1. + i * .5
        o = V([-.27, 1.600, np.sin(a_) * .08])
        ep.cap(o, o + [-.035, .065, np.sin(a_) * .03], .013, .001, "8a8a88", "acier", .005)
    a = [bras(q, peau, CUF, "8c4a38", 1.28, True, True, 6) for q in "DG"]
    for i in range(6):
        y = 1.35 + i * .035
        a[1].cap((.262 + .02 * (i % 2), y, .055), (.300, y + .05, .02), .0032, .002, "8a2a22", "chair", .002)
    def hache(c):
        o = poing(c)
        b = P("hache" + c, "main" + c, .005, 6500)
        b.cap(o - LAME * .22, o + LAME * .40, .017, .017, "4a3626", "bois", .004)
        for i in range(12):
            b.tor(o - LAME * (.20 - i * .035), .019, .0045, "5a5650" if i % 3 == 0 else "2c1e14", "acier" if i % 3 == 0 else "cuir", .002, a=(np.pi / 2 + GRIP, 0, 0))
        H_ = o + LAME * .34
        b.ell(H_, (.030, .040, .045), "5a5650", "acier", .008)
        b.ell(H_ - TRAN * .10, (.013, .115, .145), "7e7c78", "acier", .012, a=(GRIP, 0, 0)).ell(H_ - TRAN * .06 - LAME * .125, (.08, .085, .085), "7e7c78", "acier", .006, True).ell(H_ - TRAN * .05 + LAME * .13, (.08, .075, .075), "7e7c78", "acier", .006, True)
        b.ell(H_ - TRAN * .195, (.0115, .026, .130), "6a1a14", "acier", .010, a=(GRIP, 0, 0))
        b.cap(H_ + TRAN * .03, H_ + TRAN * .10, .016, .002, "8a8a88", "acier", .006)
        if c == "G":
            b.chaine(o - LAME * .22, o - LAME * .22 + V([0, -.62, .03]), .021, "6a665e", mat="acier")
        return b
    return [t, j, h, ep, *a, *[jambe(q, "3a332a", "4a3422", 1.12, .40, 34, ("5a2a1c", "cuir"), 9000) for q in "DG"], hache("D"), hache("G")], 1.08


@fait
def duelliste():
    t = tronc("5a5a44", .90, "tissu", 12000, epaules=False)
    co = "4a2c26"  # manteau prune
    m = P("manteau", "manteau", .0065, 14000)
    m.rev((0, 0, 0), [(.34, .30), (.60, .245), (.96, .162), (1.10, .150), (1.30, .184), (1.42, .200), (1.505, .172), (1.575, .10)], co, "cuir", .02, folds=7, amp=.07, jag=.05, shell=.018, sq=(1, .72), seed=5)
    for e in (-1, 1):
        m.ell((e * .170, 1.515, -.005), (.085, .056, .074), co, "cuir", .05).cap((e * .05, 1.585, -.01), (e * .15, 1.535, -.01), .036, .040, co, "cuir", .05)
    m.cap((0, 1.62, .22), (0, 1.06, .19), .085, .055, co, "cuir", .008, True, s=(1, 1, 1.4)).cap((0, 1.06, .20), (0, .30, .36), .06, .20, co, "cuir", .01, True, s=(1, 1, 1.5))
    for e in (-1, 1):  # revers, liserés, boutons
        m.path([(e * .075, 1.60, .070), (e * .098, 1.48, .128), (e * .062, 1.30, .134), (e * .058, 1.08, .112)], .011, .009, "7a5a38", "cuir", .006)
        m.box((e * .108, 1.475, .122), (.036, .070, .009), "5c3a30", "cuir", .008, a=(-.12, e * .42, e * .25), rd=.006)
        m.box((e * .085, 1.625, .035), (.040, .034, .010), "5c3a30", "cuir", .010, a=(-.45, e * .7, e * .3), rd=.006)
        for i in range(4):
            m.ell((e * .088, 1.34 - i * .065, .128 - i * .005), .0095, "b09050", "acier", .002)
    t.cap((0, 1.57, .080), (0, 1.36, .135), .030, .050, "a89e88", "tissu", .015, s=(1, 1, .5))
    for i in range(7):  # jabot
        t.ell(((-1) ** i * .012, 1.555 - i * .030, .100 + i * .006), (.032 + .003 * i, .014, .018), "b4aa94", "tissu", .008)
    ceinture(t, 1.03, .022, CU, .97)
    for e in (-1, 1):  # pointes du gilet
        t.cap((e * .05, 1.02, .105), (e * .062, .905, .125), .046, .006, "8a7048", "cuir", .01, s=(1, 1, .3))
    h = tete("8a8478", None, "2c2018", True)
    c = V([0, 1.70, .012])
    h.ell(c + [0, -.012, .026], (.071, .102, .074), "84827a", "os", .008)
    for e in (-1, 1):
        h.ell(c + [e * .030, .004, .094], (.0195, .0135, .024), "0a0806", "os", .004, True).ell(c + [e * .029, .006, .070], .0075, "ffb060", "lueur", .001)
        h.cap(c + [e * .010, .028, .098], c + [e * .050, .030, .078], .006, .004, "928f84", "os", .006).ell(c + [e * .042, -.030, .072], (.020, .015, .018), "8e8b80", "os", .015)
        for i in range(3):
            h.cap(c + [e * (.02 + i * .013), -.032, .098 - i * .008], c + [e * (.028 + i * .014), -.075, .080 - i * .010], .0018, .0012, "3a3428", "os", .002, True)
        for i in range(7):  # mèches
            q = c + [e * (.064 + .004 * (i % 2)), -.01, .02 - i * .020]
            h.cap(q, q + [e * (.012 + .006 * (i % 3)), -.12 - .02 * (i % 3), .004], .014, .002, "3a2a1e", "poil", .008)
    h.cap(c + [0, .015, .100], c + [0, -.022, .114], .0065, .010, "928f84", "os", .008).path([c + [-.028, -.054, .090], c + [0, -.062, .099], c + [.028, -.054, .090]], .0022, .0022, "100c0a", "os", .002)
    ch = P("chapeau", "tete", .0055, 9000)
    o = c + [0, .062, -.012]
    ch.rev(o, [(-.005, .098), (.035, .092), (.085, .084), (.105, .078), (.112, .055)], "4a3a2a", "cuir", .01).tor(o + [0, .020, 0], .096, .010, "2a1c12", "cuir", .003)
    for i in range(72):  # bord relevé
        a_ = i / 72 * 2 * np.pi
        up = .055 * abs(np.sin(a_)) ** 3 - .012 * np.cos(a_)
        d = V([np.sin(a_), 0, np.cos(a_)])
        ch.path([o + d * .085, o + d * .140 + [0, up * .25, 0], o + d * .185 + [0, up * 1.4, 0]], .0125, .008, "4a3a2a", "cuir", .008)
    for i in range(16):  # plume
        s_ = i / 15
        q = o + V([.090 + .075 * s_, .03 + .17 * np.sin(s_ * 2.2), -.02 - .10 * s_])
        ch.ell(q, .0045, "e8e0cc", "poil", .003)
        for e in (-1, 1):
            ch.cap(q, q + V([.028 * e, -.024 - .01 * s_, -.016]) * (1.2 - .5 * s_), .0065, .0015, "e2dac6" if i % 2 else "c8bfa8", "poil", .004)
    a = [bras("D", co, "3e2820", "25211e", .92, lac=2), bras("G", co, "3e2820", "25211e", .92, lac=2, ouverte=.5)]
    for q, e in zip(a, (-1, 1)):
        q.rev((e * .2295, 0, .002), [(1.10, .056), (1.19, .078), (1.215, .080)], "5c3a30", "cuir", .004, shell=.014).tor((e * .2295, 1.215, .002), .080, .005, "7a5a38", "cuir", .003)
    r = epee("D", 1.10, .017, 0, "b0b0ae", pommeau=.018)
    o = poing("D")
    r.ell(o + LAME * .075, (.055, .055, .055), "7a6a48", "acier", .003).ell(o + LAME * .045, (.052, .052, .052), "7a6a48", "acier", .002, True).path([o + LAME * .08 - TRAN * .05, o - TRAN * .062, o - LAME * .13], .005, .005, "7a6a48", "acier", .003).cap(o + LAME * .08 - TRAN * .09, o + LAME * .08 + TRAN * .09, .006, .006, "7a6a48", "acier", .003)
    return [t, m, h, ch, *a, *[jambe(q, "3c362a", "3a281a", .92, .50) for q in "DG"], r], .99


@fait
def alchimiste():
    co = "4c4638"
    t = tronc(co, 1.03)
    p = sangle(t, -36, 1.50, 50, 1.14, CU, 1.03, .022, 11)
    for i, q in enumerate(p[1:9]):  # fioles et cartouches
        t.box(q + [0, 0, .016], (.018, .026, .015), "6e4a2a", "cuir", .005, a=(0, 0, .45), rd=.006).ell(q + [.008, .026, .018], .011, "9a5a2a" if i % 2 else "8a7a58", "acier", .004)
    ceinture(t, 1.035, .027, CU, 1.03); ceinture(t, .985, .016, CUF, 1.05, False, .014, -.10)
    j = jupe(co, .40, .29, 1.03, .10, 9, .09, "tissu", 11, .08, 11000)
    for x, y, z in ((.13, .56, .165), (.155, .48, .15), (.10, .46, .20), (.19, .62, .10)):  # brûlures
        j.ell((x, y, z), (.018, .024, .07), "1a120c", "tissu", .004, True)
    for s, x in ((-1, .16), (1, .155), (1, .215)):
        sacoche(j, (s * x, .93 - .01 * (x > .2), .075 if x < .2 else .0), (.046, .058, .030), a=s * (.9 if x < .2 else 1.4))
    for x, l in ((-.075, .10), (0.03, .07), (.085, .11)):
        j.box((x, .93 - l, .165 + l * .12), (.013, l, .006), CU, "cuir", .004, a=(-.12, 0, 0))
    h = tete("ad8062", None, "3a2c20", True)
    c = V([0, 1.70, .012])
    h.ell(c + [0, -.052, .030], (.071, .066, .068), "4e4a36", "tissu", .006)
    for i in range(7):
        x = (i - 3) * .018
        h.cap(c + [x, -.015, .090 - abs(x) * .55], c + [x * .8, -.105, .078 - abs(x) * .5], .0055, .005, "5c5840", "tissu", .006)
    h.ell(c + [0, .062, -.026], (.076, .072, .090), "3a2c20", "poil", .008)
    for i in range(9):
        x = (i - 4) * .016
        h.path([c + [x, .092 - abs(x) * .3, .050], c + [x * 1.05, .128 - abs(x) * .5, -.01], c + [x * .8, .09, -.095]], .009, .008, "463628", "poil", .006)
    pe = foulard(pelerine("4a4436", 1.33, .315, .07, seed=12, folds=13), "524c3c", 1.62, .115, 4)
    a = [bras("D", co, "3a2a1c", "2c221a", 1.02, lac=5), bras("G", co, "3a2a1c", "2c221a", 1.02, lac=5, ouverte=.45)]
    o = poing("G")
    f = P("braise", "mainG", .0055, 2500)
    f.flamme(o + V([-.02, -.075, .055]), .62, "ff8a28").ell(o + V([-.02, -.05, .055]), .030, "ffb040", "lueur", .01)
    return [t, j, h, pe, *a, *[jambe(q, "3a342a", "4a3622", 1.03, .44) for q in "DG"], epee("D", .74, .034, .055, "8a7a72", sang=True, courbe=-.05), f], 1.02


# ---------- peau et écriture
b_ = (Path(sys.argv[1]) / "vaelen_m.bin").read_bytes()
L_ = struct.unpack("<I", b_[:4])[0]
OS, pos = [], {}
for n, p, x, y, z in json.loads(b_[4:4 + L_])["os"]:
    pos[n] = V([x, y, z], float) + (pos[p] if p else 0)
    OS.append((n, p, pos[n]))
NOMS = [o[0] for o in OS]
pas = lambda v, c, l: np.clip((v - c) / (2 * l) + .5, 0, 1) ** 2 * (3 - 2 * np.clip((v - c) / (2 * l) + .5, 0, 1))


def poids(p, k):
    W = np.zeros((len(p), len(NOMS)))
    x, y = p[:, 0], p[:, 1]
    put = lambda o, w: W.__setitem__((slice(None), NOMS.index(o)), W[:, NOMS.index(o)] + w)
    c = k[-1]
    def tr(w):
        a, b = pas(y, 1.10, .06), pas(y, 1.31, .07)
        put("bassin", w * (1 - a)); put("torse", w * a * (1 - b)); put("haut", w * a * b)
    def pan(w, fort=.8):
        t = pas(-y, -.80, .19) * fort
        g = pas(x, 0, .06)
        put("bassin", w * (1 - t)); put("jambeG", w * t * g); put("jambeD", w * t * (1 - g))
    if k == "tronc": tr(1.)
    elif k == "jupe": pan(1.)
    elif k == "manteau":
        a = pas(y, .98, .03); tr(a); pan(1 - a, .7)
    elif k == "cape": tr(1.)
    elif k == "pelerine":
        s = pas(np.abs(x), .20, .07) * pas(-y, -1.56, .06) * .45
        put("haut", 1 - s); put("brasG", s * (x > 0)); put("brasD", s * (x <= 0))
    elif k == "epaule":
        put("haut", np.full(len(p), .45)); put("brasD", np.full(len(p), .55))
    elif k == "capuche":
        t = pas(y, 1.61, .045); put("tete", t); put("haut", 1 - t)
    elif k.startswith("jambe"):
        a, g, q = pas(y, .93, .05), pas(-y, -.5, .055), pas(-y, -.105, .03)
        put("bassin", a); put("jambe" + c, (1 - a) * (1 - g)); put("tibia" + c, (1 - a) * g * (1 - q)); put("pied" + c, (1 - a) * g * q)
    elif k.startswith("bras"):
        a = pas(y, 1.625, .05) * .75 + pas(-np.abs(x), -.165, .03) * .25
        g, q = pas(-y, -1.315, .05), pas(-y, -1.055, .018)
        put("haut", a); put("bras" + c, (1 - a) * (1 - g)); put("avant" + c, (1 - a) * g * (1 - q)); put("main" + c, (1 - a) * g * q)
    else: put(k, 1.)
    j = np.argsort(-W, 1)[:, :4]
    w = np.take_along_axis(W, j, 1)
    return j, w / w.sum(1, keepdims=True)


def ecrire(nom, pieces, ech):
    g = Glb(); g.skeleton(OS)
    ids, lots, tot = {}, {}, 0
    for q in [w for q in pieces for w in (q, getattr(q, "fil", None)) if w]:
        p, n, c, f, fm = q.maille(.0022)
        for m in np.unique(fm):
            u, inv = np.unique(f[fm == m], return_inverse=True)
            lots.setdefault(list(MATS)[m], []).append((p[u], n[u], c[u], inv.reshape(-1, 3), *poids(p[u], q.poids)))
            if q.poids in ("tete", "capuche"):
                lots[list(MATS)[m]][-1][0][:, 1] += .02
        tot += len(f)
    prims = []
    for k, L in lots.items():
        o = np.cumsum([0] + [len(l[0]) for l in L[:-1]])
        a = [np.concatenate([l[i] for l in L]) for i in (0, 1, 2, 4, 5)]
        t = np.abs(a[1]).argmax(1)  # texture projetée selon la face
        uv = np.where((t == 0)[:, None], a[0][:, [2, 1]], np.where((t == 1)[:, None], a[0][:, [0, 2]], a[0][:, [0, 1]])) * 3.2
        prims.append(dict(p=a[0], n=a[1], c=a[2], uv=uv, f=np.concatenate([l[3] + d for l, d in zip(L, o)]), j=a[3], w=a[4], m=g.material(k, *MATS[k])))
    g.mesh("Corps", prims)
    g.j["nodes"][0]["scale"] = [ech] * 3
    Path("models/mercs").mkdir(exist_ok=True)
    g.save(f"models/mercs/{nom}.glb")
    print(nom, tot, "triangles", flush=True)


for k in sys.argv[2:] or F:
    ecrire(k, *F[k]())
