"""Petit atelier de sculpture : volumes signés fondus entre eux, maillés par pièces articulées, écrits en GLB."""
import numpy as np
from skimage.measure import marching_cubes
from scipy.ndimage import gaussian_filter, map_coordinates
import fast_simplification
from glb import Glb

MATS = {"tissu": (.92, 0), "peau": (.62, 0), "laiton": (.42, .85), "os": (.7, 0), "fer": (.5, .8), "bois": (.85, 0), "lueur": (.4, 0), "cuir": (.6, 0), "acier": (.44, .62), "poil": (.95, 0), "chair": (.52, 0)}
rng = np.random.default_rng(11)
W = [(rng.normal(size=3) * f, rng.random() * 6.28, a) for f, a in [(9, 1), (13, .8), (21, .6), (34, .45), (47, .4), (70, .3)] for _ in range(3)]


def bruit(p):
    return sum(a * np.sin(p @ w + o) for w, o, a in W) / 4


def plis(p):
    """Plis d'étoffe : crêtes qui ondulent et se croisent, tantôt serrées, tantôt lisses. 0..1, 1 sur la crête."""
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    a = np.arctan2(x, z + .02)
    v = 1.4 * np.sin(9 * x + 4 * y) + 1.1 * np.sin(13 * z - 7 * y + 1) + .7 * np.sin(23 * x + 17 * z + 11 * y)
    r1 = (1 - np.abs(np.sin(29 * y + 2.2 * np.sin(a * 2 + 5 * y) + v))) ** 1.6
    r2 = (1 - np.abs(np.sin(17 * y - 5 * a + 1.3 * v + 2))) ** 2
    m = .5 + .5 * np.sin(8 * x - 6 * y + 7 * z + 1.7) * np.sin(11 * y + 5 * x)
    return r1 * m + r2 * (1 - m) * .9


def rgb(h):
    c = np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255
    return np.where(c < .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


def rot(v, a):
    """Tourne autour de X puis Y puis Z (radians)."""
    cx, sx, cy, sy, cz, sz = np.cos(a[0]), np.sin(a[0]), np.cos(a[1]), np.sin(a[1]), np.cos(a[2]), np.sin(a[2])
    X = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]); Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]); Z = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return Z @ Y @ X


class Piece:
    plis = .0075  # hauteur des plis d'étoffe, en mètres

    def __init__(self, nom, pivot=(0, 0, 0), vox=.012, tris=9000):
        self.nom, self.pivot, self.vox, self.tris, self.q = nom, np.array(pivot, float), vox, tris, []

    def _add(self, f, lo, hi, col, mat, k, cut):
        self.q.append((f, np.array(lo, float), np.array(hi, float), rgb(col), mat, k, cut))
        return self

    def cap(self, a, b, r0, r1, col, mat="peau", k=.02, cut=False, s=(1, 1, 1)):
        a, b, s = np.array(a, float), np.array(b, float), np.array(s, float)
        ax = (b - a) / s
        L = max(ax @ ax, 1e-9)

        def f(p):
            v = (p - a) / s
            t = np.clip(v @ ax / L, 0, 1)
            return (np.linalg.norm(v - t[..., None] * ax, axis=-1) - (r0 + (r1 - r0) * t)) * s.min()
        m = max(r0, r1) * s
        return self._add(f, np.minimum(a, b) - m, np.maximum(a, b) + m, col, mat, k, cut)

    def path(self, pts, r0, r1, col, mat="peau", k=.012):
        n = len(pts) - 1
        for i in range(n):
            self.cap(pts[i], pts[i + 1], r0 + (r1 - r0) * i / n, r0 + (r1 - r0) * (i + 1) / n, col, mat, k)
        return self

    def ell(self, c, r, col, mat="peau", k=.02, cut=False, a=(0, 0, 0)):
        c, r = np.array(c, float), np.array(r, float) * np.ones(3)
        M = rot(None, a)

        def f(p):
            v = (p - c) @ M
            k0 = np.sqrt(((v / r) ** 2).sum(-1) + 1e-12)
            return k0 * (k0 - 1) / np.sqrt(((v / r ** 2) ** 2).sum(-1) + 1e-12)
        return self._add(f, c - r.max(), c + r.max(), col, mat, k, cut)

    def box(self, c, h, col, mat="fer", k=.004, cut=False, a=(0, 0, 0), rd=.006):
        c, h = np.array(c, float), np.array(h, float)
        M = rot(None, a)

        def f(p):
            q = np.abs((p - c) @ M) - h + rd
            return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - rd
        m = np.linalg.norm(h)
        return self._add(f, c - m, c + m, col, mat, k, cut)

    def tor(self, c, R, r, col, mat="laiton", k=.004, a=(0, 0, 0), arc=None):
        c = np.array(c, float)
        M = rot(None, a)

        def f(p):
            v = (p - c) @ M
            return np.hypot(np.hypot(v[..., 0], v[..., 2]) - R, v[..., 1]) - r
        return self._add(f, c - R - r, c + R + r, col, mat, k, False)

    def rev(self, c, prof, col, mat="tissu", k=.02, folds=0, amp=0., jag=0., shell=0., sq=(1, 1), a=(0, 0, 0), twist=0., cut=False, seed=0):
        """Solide de révolution : prof = [(y, rayon)...] croissant en y ; plis, bas déchiqueté, coque."""
        c = np.array(c, float)
        ys, rs = np.array([q[0] for q in prof], float), np.array([q[1] for q in prof], float)
        M = rot(None, a)
        g = np.random.default_rng(seed)
        ph = g.random(4) * 6.28

        def f(p):
            v = (p - c) @ M
            x, y, z = v[..., 0] / sq[0], v[..., 1], v[..., 2] / sq[1]
            r, t = np.hypot(x, z), np.arctan2(x, z)
            R = np.interp(y, ys, rs)
            if folds:
                low = np.clip((ys[-1] - y) / (ys[-1] - ys[0]), 0, 1)
                w = np.sin(folds * t + twist * y + ph[0]) + .5 * np.sin((folds * 2 + 1) * t - twist * y + ph[1])
                R = R * (1 + amp * low ** .7 * w)
            y0 = ys[0]
            if jag:
                y0 = y0 + jag * (.5 + .5 * np.sin(5 * t + ph[2]) * np.sin(11 * t + ph[3]) + .35 * np.abs(np.sin(8.5 * t + ph[0])))
            d = np.maximum(np.maximum((r - R) * .8 * min(sq), y0 - y), y - ys[-1])
            return np.maximum(d, (R - shell - r) * .8 * min(sq)) if shell else d
        m = max(rs) * (1 + 2 * amp) * max(sq)
        L = np.array([m, 0, m])
        e = np.linalg.norm([m, abs(ys).max()]) if any(a) else None
        lo, hi = (c - e, c + e) if e else (c - L + [0, ys[0], 0], c + L + [0, ys[-1], 0])
        return self._add(f, lo, hi, col, mat, k, cut)

    # ---------- motifs
    def main(self, w, d, col, s=1., griffe=0., mat="peau", up=(0, 1, 0), open_=.35):
        """Main au poignet w, vers d."""
        w, d, up = np.array(w, float), np.array(d, float), np.array(up, float)
        d /= np.linalg.norm(d); x = np.cross(up, d); x /= np.linalg.norm(x) + 1e-9; n = np.cross(d, x)
        s = s * 1.0
        self.cap(w, w + d * .075 * s, .026 * s, .036 * s, col, mat, .02)
        for i in range(4):
            o = (i - 1.5)
            b = w + d * .085 * s + x * o * .02 * s
            m = b + (d + x * o * .12 * open_ * 2 - n * .25 * open_) * .045 * s
            e = m + (d * .8 - n * .9 * open_ + x * o * .1) * (.042 - .004 * abs(o)) * s
            self.path([b, m, e], .0115 * s, .0085 * s, col, mat, .006)
            self.cap(e, e + (d * .7 - n * .9) * (.012 + griffe) * s, .008 * s, .002, col, mat, .004)
        t = w + d * .03 * s + x * .03 * s
        self.path([t, t + (d * .5 + x * .8) * .045 * s, t + (d * 1.2 + x * .9 - n * .3) * .06 * s], .013 * s, .009 * s, col, mat, .008)
        return self

    def bras(self, e, c, w, r, col, mat="peau", main=True, d=None, griffe=0., s=1.):
        self.cap(e, c, r, r * .8, col, mat, .02).cap(c, w, r * .85, r * .55, col, mat, .02).ell(c, r * .95, col, mat, .015)
        if main:
            self.main(w, d if d is not None else np.array(w, float) - np.array(c, float), col, s, griffe, mat)
        return self

    def jambe(self, h, g, c, col, r=.07, mat="peau"):
        self.cap(h, g, r, r * .62, col, mat, .03).ell(g, r * .7, col, mat, .02).cap(g, c, r * .66, r * .4, col, mat, .02)
        c = np.array(c, float)
        self.cap(c, c + [0, -.03, .03], r * .45, r * .45, col, mat, .02).cap(c + [0, -.045, .02], c + [0, -.055, .15], r * .42, r * .32, col, mat, .02, s=(1.3, 1, 1))
        for i in range(4):
            self.cap(c + [(i - 1.5) * .022, -.06, .15], c + [(i - 1.5) * .026, -.066, .19], .011, .009, col, mat, .008)
        return self

    def cotes(self, y, col, w=.13, n=5, mat="os", z=0.):
        for i in range(n):
            yy = y - i * .045
            ww = w * (1 - .05 * abs(i - 1.5))
            for e in (-1, 1):
                self.path([(0, yy + .02, .085 + z), (e * ww * .6, yy, .09 + z), (e * ww, yy + .015, .02 + z), (e * ww * .7, yy + .05, -.07 + z)], .011, .010, col, mat, .006)
        return self.path([(0, y + .04, .09 + z), (0, y - n * .045 + .05, .085 + z)], .014, .010, col, mat, .008)

    def visage(self, c, s, col, bouche=.3, mat="peau", yeux=None, long_=1., a=(0, 0, 0), nez=1.):
        c = np.array(c, float); M = rot(None, a)
        P = lambda x, y, z: c + M @ (np.array([x, y * long_, z]) * s)
        self.ell(P(0, .015, -.01), np.array([.078, .105 * long_, .095]) * s, col, mat, .02, a=a)
        self.ell(P(0, -.07, .035), np.array([.048, .045, .045]) * s, col, mat, .03 * s, a=a)
        for e in (-1, 1):
            self.ell(P(e * .045, -.022, .055), .024 * s, col, mat, .025 * s)
            self.cap(P(e * .012, .034, .092), P(e * .052, .036, .074), .010 * s, .008 * s, col, mat, .012 * s)
            self.ell(P(e * .031, .008, .092), np.array([.018, .0125, .02]) * s, "1a1210", mat, .010 * s, True, a=a)
            self.ell(P(e * .031, .008, .073), .0125 * s, yeux or "d8d2c0", "lueur" if yeux else mat, .002)
            self.ell(P(e * .078, -.005, 0), np.array([.012, .026, .016]) * s, col, mat, .01 * s)
        if nez:
            self.cap(P(0, .025, .09), P(0, -.022, .114), .007 * s, .0125 * s, col, mat, .012 * s)
        if bouche > 0:
            self.ell(P(0, -.062 - .02 * bouche, .085), np.array([.018 + .008 * bouche, .006 + .03 * bouche, .03]) * s, "120806", mat, .006 * s, True, a=a)
            self.tor(P(0, -.062 - .02 * bouche, .078), (.018 + .008 * bouche) * s, .005 * s, col, mat, .008 * s, a=(np.pi / 2 + a[0], a[1], a[2]))
        return self

    def crane(self, c, s, col, feu=None, mat="os"):
        c = np.array(c, float); P = lambda x, y, z: c + np.array([x, y, z]) * s
        self.ell(P(0, .03, -.015), np.array([.078, .085, .098]) * s, col, mat, .01).ell(P(0, -.03, .045), np.array([.05, .045, .045]) * s, col, mat, .03 * s)
        self.path([P(-.052, -.03, 0), P(-.042, -.088, .05), P(0, -.1, .078), P(.042, -.088, .05), P(.052, -.03, 0)], .013 * s, .013 * s, col, mat, .008)
        for e in (-1, 1):
            self.cap(P(e * .035, -.012, .075), P(e * .065, -.02, .03), .012 * s, .010 * s, col, mat, .01)
            self.ell(P(e * .031, .008, .085), np.array([.0215, .021, .035]) * s, "0a0605", mat, .006, True)
            if feu:
                self.ell(P(e * .031, .008, .062), .013 * s, feu, "lueur", .001)
        self.ell(P(0, -.022, .095), np.array([.009, .016, .02]) * s, "0a0605", mat, .004, True)
        for i in range(7):
            x = (i - 3) * .0105
            self.cap(P(x, -.052, .088 - abs(x) * .5), P(x, -.066, .088 - abs(x) * .5), .005 * s, .0045 * s, "cfc4a4", mat, .002)
            self.cap(P(x, -.074, .084 - abs(x) * .5), P(x, -.088, .080 - abs(x) * .5), .005 * s, .0045 * s, "b8ad8c", mat, .002)
        return self

    def lanterne(self, p, s=1., feu="ffae3c", col="7a5a2c", chaine=.12):
        """p : point de suspension."""
        p = np.array(p, float); o = p - [0, chaine * s, 0]
        self.chaine(p, o, .012 * s, col)
        self.rev(o, [(-.075 * s, .075 * s), (-.05 * s, .07 * s), (0, .012 * s)], col, "laiton", .003).tor(o + [0, .008 * s, 0], .014 * s, .004 * s, col, a=(np.pi / 2, 0, 0))
        self.box(o - [0, .25 * s, 0], (.062 * s, .012 * s, .062 * s), col, "laiton", .003).box(o - [0, .272 * s, 0], (.048 * s, .012 * s, .048 * s), col, "laiton", .003)
        for i in range(4):
            a = np.pi / 4 + i * np.pi / 2
            d = np.array([np.cos(a), 0, np.sin(a)]) * .072 * s
            self.cap(o + d - [0, .07 * s, 0], o + d - [0, .245 * s, 0], .0065 * s, .0065 * s, col, "laiton", .003).ell(o + d - [0, .25 * s, 0], .012 * s, col, "laiton", .003)
        self.ell(o - [0, .165 * s, 0], np.array([.030, .062, .030]) * s, feu, "lueur", .001)
        return self

    def chaine(self, a, b, r, col="4a4238", sag=0., mat="fer"):
        a, b = np.array(a, float), np.array(b, float)
        n = max(1, int(np.linalg.norm(b - a) / (r * 2.1)))
        for i in range(n + 1):
            t = i / max(n, 1)
            self.tor(a + (b - a) * t - [0, sag * 4 * t * (1 - t), 0], r, r * .32, col, mat, .001, a=(np.pi / 2, (i % 2) * np.pi / 2, 0))
        return self

    def flamme(self, p, s, col="ffb040"):
        p = np.array(p, float)
        return self.ell(p + [0, .05 * s, 0], np.array([.035, .06, .035]) * s, col, "lueur", .02).cap(p + [0, .07 * s, 0], p + [.012 * s, .17 * s, 0], .028 * s, .003, col, "lueur", .02)

    # ---------- maillage
    def champ(self, lo, shape):
        d = np.full(shape, 1e3, np.float32)
        for f, a, b, _, _, k, cut in self.q:
            m = k * 2 + self.vox * 3
            i0 = np.clip(((a - m - lo) / self.vox).astype(int), 0, np.array(shape))
            i1 = np.clip(((b + m - lo) / self.vox).astype(int) + 2, 0, np.array(shape))
            if (i1 <= i0).any():
                continue
            sl = tuple(slice(x, y) for x, y in zip(i0, i1))
            g = np.stack(np.meshgrid(*[lo[i] + np.arange(i0[i], i1[i]) * self.vox for i in range(3)], indexing="ij"), -1)
            e = f(g).astype(np.float32)
            o = d[sl]
            if cut:
                h = np.clip(.5 - .5 * (o + e) / k, 0, 1)
                d[sl] = np.where(o > 9, o, o * (1 - h) - e * h + k * h * (1 - h))
            else:
                h = np.clip(.5 + .5 * (e - o) / k, 0, 1)
                d[sl] = np.where(o > 9, e, o * h + e * (1 - h) - k * h * (1 - h))
        return d

    def maille(self, grain=.004):
        lo = np.min([q[1] for q in self.q if not q[6]], 0) - .05
        hi = np.max([q[2] for q in self.q if not q[6]], 0) + .05
        shape = tuple(((hi - lo) / self.vox).astype(int) + 1)
        d = self.champ(lo, shape)
        occ = gaussian_filter((d < 0).astype(np.float32), .035 / self.vox)
        g = np.stack(np.meshgrid(*[lo[i] + np.arange(shape[i]) * self.vox for i in range(3)], indexing="ij"), -1).astype(np.float32)
        near = np.abs(d) < .06
        n = np.zeros(shape, np.float32)
        n[near] = bruit(g[near])
        p, f, _, _ = marching_cubes(d + n * grain, 0)
        f = f[:, ::-1]
        if len(f) > self.tris:
            p, f = fast_simplification.simplify(p.astype(np.float32), f.astype(np.int64), target_reduction=1 - self.tris / len(f))
        ao = map_coordinates(occ, p.T, order=1)
        p = p * self.vox + lo
        best = np.full(len(p), 1e9); col = np.zeros((len(p), 3)); mat = np.zeros(len(p), int); names = list(MATS)
        for fn, a, b, c, m, k, cut in self.q:
            ok = ((p > a - .04) & (p < b + .04)).all(1)
            if not ok.any():
                continue
            e = np.full(len(p), 1e9); e[ok] = np.abs(fn(p[ok])) + (.002 if cut else 0)
            w = e < best
            best = np.where(w, e, best); col[w] = c; mat[w] = names.index(m)
        def normales(p):
            nr = np.zeros_like(p); t = p[f]; fn = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
            for i in range(3):
                np.add.at(nr, f[:, i], fn)
            return nr / (np.linalg.norm(nr, axis=1, keepdims=True) + 1e-12), t, fn
        # relief propre à chaque matière : plis de l'étoffe et du cuir, coups dans l'acier
        etoffe = np.isin(mat, [names.index("tissu"), names.index("cuir")]) * np.where(mat == names.index("cuir"), .45, 1.)
        fer = np.isin(mat, [names.index("acier"), names.index("fer")])
        pl = plis(p + self.pivot)
        nr, t, fn = normales(p)
        sens = -1 if (fn * (t.mean(1) - p.mean(0))).sum() < 0 else 1
        coups = np.clip(bruit(p * 1.9 + 3) - .45, 0, 1)
        p = p + sens * nr * ((pl - .4) * self.plis * etoffe - .006 * coups * fer)[:, None]
        t = p[f]; nr = np.zeros_like(p); fn = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
        for i in range(3):
            np.add.at(nr, f[:, i], fn)
        nr /= np.linalg.norm(nr, axis=1, keepdims=True) + 1e-12
        if (fn * (t.mean(1) - p.mean(0))).sum() < 0:
            nr, f = -nr, f[:, ::-1]
        lum = np.clip(1.32 - 1.25 * ao, .22, 1.1) * (1 + .22 * bruit(p * 2.3)) * (1 + .10 * bruit(p * 7)) * (1 + etoffe * (.5 * pl - .22))
        glow = mat == names.index("lueur")
        col = np.where(glow[:, None], col, col * lum[:, None])
        fm = np.where((mat[f] == names.index("lueur")).sum(1) >= 2, names.index("lueur"), np.median(mat[f], 1).astype(int))
        return p, nr, col, f, fm


def ecrire(nom, pieces, grain=.004):
    g = Glb()
    g.j["nodes"] = [{"name": "Racine", "children": []}]
    ids, tot = {}, 0
    for q in pieces:
        p, n, c, f, fm = q.maille(grain)
        prims = []
        for m in np.unique(fm):
            u, inv = np.unique(f[fm == m], return_inverse=True)
            k = list(MATS)[m]
            if k not in ids:
                ids[k] = g.material(k, *MATS[k])
            prims.append(dict(p=p[u] - q.pivot, n=n[u], c=c[u], f=inv.reshape(-1, 3), m=ids[k]))
        g.mesh(q.nom, prims, skinned=False)
        g.j["nodes"][-1]["translation"] = q.pivot.tolist()
        tot += len(f)
    g.save(f"models/etres/{nom}.glb")
    print(nom, tot, "triangles", flush=True)
