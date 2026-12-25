"""Atelier Blender des matières : chaque motif est modélisé en vraie géométrie, raccordé bord à bord, puis cuit par Cycles.
Sorties : <nom>.webp (RVB sans lumière, A hauteur) et <nom>_n.webp pour les décors ; <nom>_c.webp et <nom>_n.webp pour les personnages.
Il faut Python 3.13 et  pip install bpy==5.3.1 numpy pillow .   Usage : python tools/blender_matieres.py dossier_sortie [nom ...]"""
import sys, os, math, tempfile
import numpy as np
import bpy
from PIL import Image

SORTIE = sys.argv[1]
os.makedirs(SORTIE, exist_ok=True)
TMP = tempfile.mkdtemp()


# ---------------- champs périodiques

def norme(a, lo=.5, hi=99.5):
    p, q = np.percentile(a, lo), np.percentile(a, hi)
    return np.clip((a - p) / (q - p), 0, 1)


def bruit(t, base, octaves, graine, pente=1.4, etire=(1, 1)):
    r = np.random.default_rng(graine)
    f = np.fft.fftfreq(t) * t
    k = np.hypot(f[:, None] * etire[0], f[None] * etire[1])
    s = np.fft.fft2(r.normal(size=(t, t))) * np.where((k >= base) & (k < base * 2 ** octaves), 1 / np.maximum(k, 1) ** pente, 0)
    return norme(np.real(np.fft.ifft2(s)))


def flou(a, s):
    f = np.fft.fftfreq(a.shape[0])[:, None] ** 2 + np.fft.fftfreq(a.shape[1])[None] ** 2
    return np.real(np.fft.ifft2(np.fft.fft2(a) * np.exp(-2 * np.pi ** 2 * s * s * f)))


def cellules(t, n, graine):
    p = np.random.default_rng(graine).random((n, 2)) * t
    y, x = np.mgrid[0:t, 0:t]
    a = np.full((t, t), 1e9)
    b = a.copy()
    for q in p:
        dx, dy = np.abs(x - q[0]), np.abs(y - q[1])
        d = np.hypot(np.minimum(dx, t - dx), np.minimum(dy, t - dy))
        b = np.where(d < a, a, np.minimum(b, d))
        a = np.minimum(a, d)
    return a, b


def lis(champ, x, y):
    """Lit un champ périodique en coordonnées 0..1 (y vers le haut)."""
    t = champ.shape[0]
    u, v = (x % 1) * t, (y % 1) * t
    i, j = u.astype(int), v.astype(int)
    fu, fv = u - i, v - j
    i, j, i1, j1 = i % t, j % t, (i + 1) % t, (j + 1) % t
    return (champ[j, i] * (1 - fu) + champ[j, i1] * fu) * (1 - fv) + (champ[j1, i] * (1 - fu) + champ[j1, i1] * fu) * fv


# ---------------- scène

class Tas:
    """Accumule des grilles de points ; tout ce qui dépasse d'un bord est recopié de l'autre côté."""

    def __init__(self):
        self.v, self.f, self.c, self.n = [], [], [], 0

    def grille(self, P, C, tour=False):
        """P (a, b, 3), C (a, b, 3) ou (3,). Coordonnées 0..1. tour : la grille se referme sur elle-même en b."""
        a, b = P.shape[:2]
        C = np.broadcast_to(np.asarray(C, float), P.shape)
        i, j = np.meshgrid(np.arange(a - 1), np.arange(b if tour else b - 1), indexing="ij")
        k = lambda i, j: (i * b + j % b).ravel()
        F = np.stack([k(i, j), k(i, j + 1), k(i + 1, j + 1), k(i + 1, j)], 1)
        P = P - np.floor(np.append(P.reshape(-1, 3)[:, :2].mean(0), 0)) # la pièce est ramenée dans le motif
        lo, hi = P.reshape(-1, 3).min(0), P.reshape(-1, 3).max(0)
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                if hi[0] + dx < -.12 or lo[0] + dx > 1.12 or hi[1] + dy < -.12 or lo[1] + dy > 1.12:
                    continue
                self.v.append(P.reshape(-1, 3) + (dx, dy, 0))
                self.c.append(C.reshape(-1, 3))
                self.f.append(F + self.n)
                self.n += a * b

    def fond(self, z, couleur, t=768):
        """Nappe continue sous (ou à la place de) tout le reste. z, couleur : champs périodiques."""
        g = np.linspace(-.12, 1.12, int(t * 1.24) + 1)
        y, x = np.meshgrid(g, g, indexing="ij")
        Z = lis(z, x, y) if isinstance(z, np.ndarray) else np.full_like(x, z)
        C = np.dstack([lis(couleur[..., q], x, y) for q in range(3)]) if isinstance(couleur, np.ndarray) and couleur.ndim == 3 else couleur
        P = np.dstack([x, y, Z])
        a, b = P.shape[:2]
        i, j = np.meshgrid(np.arange(a - 1), np.arange(b - 1), indexing="ij")
        k = (i * b + j).ravel()
        self.v.append(P.reshape(-1, 3)); self.c.append(np.broadcast_to(np.asarray(C, float), P.shape).reshape(-1, 3))
        self.f.append(np.stack([k, k + 1, k + b + 1, k + b], 1) + self.n)
        self.n += a * b


def neuve():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.use_denoising = False
    s.cycles.pixel_filter_type = "BLACKMAN_HARRIS"
    s.cycles.filter_width = 1.2
    s.view_settings.view_transform = "Raw"
    s.render.image_settings.file_format = "OPEN_EXR"
    s.render.image_settings.color_depth = "32"
    s.render.use_persistent_data = True
    cam = bpy.data.cameras.new("dessus")
    cam.type = "ORTHO"
    cam.ortho_scale = 1.0
    o = bpy.data.objects.new("dessus", cam)
    o.location = (.5, .5, 3)
    s.collection.objects.link(o)
    s.camera = o
    return s


def cuire(tas, taille, portee=.05, lisse=True):
    """Rend l'objet vu du dessus : couleur, hauteur, normale, occlusion. Tableaux (t, t, ...), y vers le haut."""
    s = neuve()
    V, F, C = np.concatenate(tas.v), np.concatenate(tas.f), np.concatenate(tas.c)
    me = bpy.data.meshes.new("motif")
    me.vertices.add(len(V)); me.vertices.foreach_set("co", V.astype("f4").ravel())
    me.loops.add(F.size); me.loops.foreach_set("vertex_index", F.astype("i4").ravel())
    me.polygons.add(len(F)); me.polygons.foreach_set("loop_start", np.arange(0, F.size, 4, "i4"))
    me.polygons.foreach_set("use_smooth", np.full(len(F), lisse))
    k = me.color_attributes.new("teinte", "FLOAT_COLOR", "POINT")
    k.data.foreach_set("color", np.c_[C, np.ones(len(C))].astype("f4").ravel())
    me.update(calc_edges=True)
    o = bpy.data.objects.new("motif", me)
    s.collection.objects.link(o)
    m = bpy.data.materials.new("sortie"); m.use_nodes = True
    N, L = m.node_tree.nodes, m.node_tree.links
    N.clear()
    em, out = N.new("ShaderNodeEmission"), N.new("ShaderNodeOutputMaterial")
    L.new(em.outputs[0], out.inputs[0])
    geo, col, ao = N.new("ShaderNodeNewGeometry"), N.new("ShaderNodeVertexColor"), N.new("ShaderNodeAmbientOcclusion")
    col.layer_name = "teinte"
    ao.inputs["Distance"].default_value = portee
    ao.samples = 12
    me.materials.append(m)
    s.render.resolution_x = s.render.resolution_y = taille
    r = {}
    for nom, prise, passes in (("c", col.outputs["Color"], 8), ("p", geo.outputs["Position"], 8), ("n", geo.outputs["Normal"], 8), ("ao", ao.outputs["AO"], 16)):
        L.new(prise, em.inputs[0])
        s.cycles.samples = passes
        s.render.filepath = os.path.join(TMP, nom + ".exr")
        bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(s.render.filepath)
        im.colorspace_settings.name = "Non-Color"
        a = np.empty(taille * taille * 4, "f4"); im.pixels.foreach_get(a)
        r[nom] = a.reshape(taille, taille, 4)[..., :3].astype(float)
        bpy.data.images.remove(im)
    return r["c"], r["p"][..., 2], r["n"], r["ao"][..., 0]


def ecrire(nom, a):
    Image.fromarray((np.clip(a[::-1], 0, 1) * 255 + .5).astype("u1")).save(os.path.join(SORTIE, nom + ".webp"), quality=93, method=6, exact=True)


def sortir(nom, tas, taille, portee, force, moyenne, corps=False, ombre=.55, lisse=True):
    """force : relief. moyenne : clarté moyenne de l'image, pour garder la teinte donnée par chaque pièce."""
    c, z, n, ao = cuire(tas, taille, portee, lisse)
    c = c * (1 - ombre + ombre * ao[..., None] ** 1.3)
    c *= moyenne / c.mean()
    n = n / np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-6)
    n[..., :2] *= force
    n[..., 2] = np.maximum(n[..., 2], .05)
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    if corps:
        ecrire(nom + "_c", c)
    else:
        ecrire(nom, np.dstack([c, np.clip(.25 * ao + .75 * norme(z, .5, 99.7), 0, 1)]))
    ecrire(nom + "_n", n * .5 + .5)
    print(nom, "points", tas.n, "clarté %.3f" % c.mean(), flush=True)


# ---------------- pièces

def plaque(x0, x1, y0, y1, nx, ny):
    u, v = np.meshgrid(np.linspace(0, 1, nx), np.linspace(0, 1, ny))
    return u, v, x0 + u * (x1 - x0), y0 + v * (y1 - y0)


def bords(u, v, w, h):
    """Distance au bord le plus proche, en unités du motif."""
    return np.minimum(np.minimum(u, 1 - u) * w, np.minimum(v, 1 - v) * h)


def ardoise():
    """Ardoises clouées, une à une : bas ébréché, feuilletage, coins cassés."""
    g, T, rangs = np.random.default_rng(1), Tas(), 7
    feuille, grain, tache = bruit(512, 5, 6, 2, 1.3, (1.6, 1)), bruit(512, 30, 4, 3, 1.0), bruit(512, 2, 5, 4)
    pas = 1 / rangs
    for r in range(rangs):
        n = 6
        w = g.uniform(.8, 1.22, n); w = np.concatenate([[0], np.cumsum(w / w.sum())]) + r * .37 + g.uniform(-.02, .02)
        for i in range(n):
            x0, x1 = w[i] + .0022, w[i + 1] - .0022
            y1 = -r * pas + 1 + pas * 1.05
            y0 = -r * pas + 1 - pas * 1.02 + g.uniform(-.008, .006)
            u, v, X, Y = plaque(x0, x1, y0, y1, 40, 56)
            ox, oy = g.random(2)
            a, b = lis(feuille, X * 1.0 + ox, Y + oy), lis(grain, X * 2 + ox, Y * 2 + oy)
            coin = np.minimum(u, 1 - u)
            casse = g.uniform(.004, .02, 2)
            Y = Y + (1 - v) ** 6 * ((lis(feuille, X * 3 + oy, np.full_like(Y, ox)) - .5) * .026 + np.where(u < .5, casse[0], casse[1]) * np.clip(1 - coin / .16, 0, 1) ** 1.4)
            etage = np.floor(a * 5) / 5 * .5 + a * .5
            Z = .012 + (1 - v) * .017 + (etage - .5) * .0062 + (b - .5) * .0014 + g.uniform(-.0015, .0025) + (u - .5) * g.uniform(-.005, .005)
            arete = np.clip(np.minimum(np.minimum(u, 1 - u) * (x1 - x0), v * (y1 - y0)) / .0035, 0, 1)
            Z = Z - (1 - arete) ** 2 * .009
            ton = (g.uniform(.46, .84) + .16 * (a - .5) + .10 * (b - .5) + .14 * (lis(tache, X, Y) - .5)) * (.86 + .14 * arete)
            te = g.uniform(-1, 1)
            T.grille(np.dstack([X, Y, Z]), ton[..., None] * np.array([1 + .025 * te, 1, 1 - .03 * te]))
    T.fond(0.0, (.12, .12, .12), 60)
    sortir("ardoise", T, 1024, .035, 1.5, .62)


def tuile():
    """Tuiles canal : couvrantes bombées sur courantes creuses, cuites inégalement, moussues au recouvrement."""
    g, T, col, rangs = np.random.default_rng(11), Tas(), 7, 5
    grain, tache = bruit(512, 24, 5, 12, 1.1), bruit(512, 3, 6, 13)
    for r in range(rangs):
        for i in range(col):
            for bombe in (0, 1):
                w = 1 / col
                xc = (i + .5 * bombe) * w + g.uniform(-.004, .004)
                y0, y1 = 1 - (r + 1.05) / rangs + g.uniform(-.008, .008), 1 - (r - .22) / rangs
                k, v = np.meshgrid(np.linspace(-1, 1, 34), np.linspace(0, 1, 60))
                an = k * math.pi * .5
                R = w * (.335 if bombe else .33) * (1.06 - .15 * v)
                X = xc + np.sin(an) * R + (v - .5) * g.uniform(-.008, .008)
                Y = y0 + v * (y1 - y0) + (1 - v) ** 8 * (lis(tache, k * .2 + i * .13, np.full_like(v, r * .21 + bombe * .4)) - .5) * .014
                n1 = lis(grain, X * 2 + r * .3, Y * 2 + i * .17)
                Z = (.030 + np.cos(an) * R * .92 if bombe else .046 - np.cos(an) * R * .62) + (1 - v) * .016 + (n1 - .5) * .0022
                Z = Z - np.clip(1 - v / .025, 0, 1) ** 2 * .006
                cuite = g.uniform(.52, .92)
                te = g.uniform(-1, 1)
                ton = cuite * (.88 + .20 * n1) * (.80 + .34 * lis(tache, X, Y))
                T.grille(np.dstack([X, Y, Z]), ton[..., None] * np.array([1 + .04 * te, 1 - .015 * te, 1 - .06 * te]))
    T.fond(.0, (.10, .09, .08), 60)
    sortir("tuile", T, 1024, .05, 1.0, .62)


def chaume():
    """Trente mille brins couchés dans le sens de la pente, en trois lits coupés au couteau."""
    g, T, lits = np.random.default_rng(21), Tas(), 3
    for r in range(lits):
        n = 10000
        x, long, ep = g.random(n), g.uniform(.20, .46, n), g.uniform(.0011, .0024, n)
        bas = 1 - (r + 1) / lits + g.normal(0, .010, n) + .012 * np.sin(x * 2 * np.pi * 3 + r * 2)
        dev = g.normal(0, .035, n)
        cour = g.normal(0, .012, n)
        prof = g.random(n)
        s = np.linspace(0, 1, 7)
        S = s[None, :, None]
        X = (x[:, None, None] + dev[:, None, None] * S * long[:, None, None] * 2 + cour[:, None, None] * S * (1 - S) * 4)
        lar = np.array([-1, -.5, .5, 1])[None, None]
        X = X + lar * ep[:, None, None]
        Y = np.broadcast_to(bas[:, None, None] + S * long[:, None, None], X.shape)
        Z = .012 + .050 * (1 - S) * (.55 + .45 * prof[:, None, None]) + .018 * prof[:, None, None] + np.array([0, .87, .87, 0])[None, None] * ep[:, None, None] * 1.2
        clair = (g.uniform(.38, 1.0, n) * (.45 + .55 * prof))[:, None, None] * (1.0 + .16 * (1 - S) ** 6)
        te = g.normal(0, 1, n)[:, None, None, None] * np.array([.05, 0, -.09])
        C = np.broadcast_to(clair, X.shape)[..., None] * (1 + te)
        P = np.stack([X, Y, np.broadcast_to(Z, X.shape)], -1)
        # d'un bloc : même topologie pour tous les brins
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                q = P + np.array([dx, dy, 0])
                ok = (q[..., 0].max((1, 2)) > -.06) & (q[..., 0].min((1, 2)) < 1.06) & (q[..., 1].max((1, 2)) > -.06) & (q[..., 1].min((1, 2)) < 1.06)
                q, c = q[ok], C[ok]
                m = len(q)
                if not m:
                    continue
                i, j = np.meshgrid(np.arange(6), np.arange(3), indexing="ij")
                b = (i * 4 + j).ravel()
                F = np.stack([b, b + 1, b + 5, b + 4], 1)
                T.v.append(q.reshape(-1, 3)); T.c.append(c.reshape(-1, 3))
                T.f.append((F[None] + np.arange(m)[:, None, None] * 28).reshape(-1, 4) + T.n)
                T.n += m * 28
    T.fond(.0, (.10, .08, .06), 60)
    sortir("chaume", T, 1024, .03, .8, .60)


def crepi():
    """Enduit à la chaux taloché : passes de truelle, paille prise dans la masse, faïençage, éclats qui montrent le lattis."""
    g, T, t = np.random.default_rng(31), Tas(), 1024
    y, x = np.mgrid[0:t, 0:t] / t
    onde, grain, gros = bruit(t, 2, 4, 32, 1.7), bruit(t, 50, 4, 33, .8), bruit(t, 4, 6, 34, 1.5)
    # coups de truelle : arcs qui se recouvrent, chacun avec son bourrelet
    passe = np.zeros((t, t))
    for _ in range(150):
        cx, cy, an, R, L = *g.random(2), g.uniform(-.5, .5) + (math.pi if g.random() < .5 else 0), g.uniform(.035, .07), g.uniform(.10, .22)
        dx, dy = (x - cx + .5) % 1 - .5, (y - cy + .5) % 1 - .5
        a, b = dx * math.cos(an) + dy * math.sin(an), -dx * math.sin(an) + dy * math.cos(an)
        b = b + a * a * 1.6
        d = np.maximum(np.abs(a) / L, np.abs(b) / R)
        passe = np.where(d < 1, passe * .35 + (b / R) * .5 * (1 - d ** 6), passe) + np.where((d >= 1) & (d < 1.12), .22 * (1 - (d - 1) / .12), 0)
    a, b = cellules(t, 60, 35)
    fil = np.clip(1 - np.abs(b - a + (bruit(t, 16, 4, 36) - .5) * 9) / 2.2, 0, 1) * np.clip((bruit(t, 2, 4, 37) - .50) * 5, 0, 1)
    trou = norme(bruit(t, 2, 6, 38, 2.0)) + .10 * (gros - .5)
    seuil = np.percentile(trou, 99.6)
    eclat = np.clip((trou - seuil) / .012, 0, 1)
    Z = .040 + (onde - .5) * .012 + flou(passe, 1.2) * .0055 + (grain - .5) * .0016 + (gros - .5) * .004 - fil * .0035
    Z = Z * (1 - eclat) + (.006 + .003 * grain) * eclat
    ton = .74 + .16 * (gros - .5) + .10 * (onde - .5) + .05 * (grain - .5) + .035 * passe - .26 * fil
    ton = ton * (1 - eclat) + .50 * eclat
    C = ton[..., None] * (1 + (gros[..., None] - .5) * np.array([.05, 0, -.09]))
    T.fond(Z, C, 1024)
    # lattis sous les éclats
    fibre = bruit(512, 4, 6, 39, 1.2, (1, 14))
    for k in range(16):
        u, v, X, Y = plaque(-.12, 1.12, (k + .18) / 16, (k + .80) / 16, 500, 8)
        q = lis(fibre, Y * 3 + k * .1, X)
        T.v.append(np.dstack([X, Y + (lis(onde, X, np.full_like(X, k / 16)) - .5) * .012, .017 + .004 * np.sin(v * math.pi) + q * .002]).reshape(-1, 3))
        T.c.append(((.30 + .22 * q)[..., None] * np.array([1.12, .97, .78])).reshape(-1, 3))
        i, j = np.meshgrid(np.arange(7), np.arange(499), indexing="ij")
        b = (i * 500 + j).ravel()
        T.f.append(np.stack([b, b + 1, b + 501, b + 500], 1) + T.n)
        T.n += 4000
    # paille prise dans la chaux
    for _ in range(420):
        px, py, an, L, e = *g.random(2), g.uniform(0, math.pi), g.uniform(.006, .020), g.uniform(.0006, .0011)
        s, w = np.meshgrid(np.linspace(-1, 1, 6), np.array([-1, 0, 1]))
        X, Y = px + s * L * math.cos(an) - w * e * math.sin(an), py + s * L * math.sin(an) + w * e * math.cos(an)
        if float(lis(eclat, np.array([px]), np.array([py]))[0]) > .1:
            continue
        T.grille(np.dstack([X, Y, lis(Z, X, Y) + .0008 + (1 - w * w) * e - s * s * .0012]), np.array([.80, .68, .44]) * g.uniform(.7, 1.05))
    sortir("crepi", T, 1024, .03, 1.5, .70)


def veines(t, graine, noeuds):
    """Fil du bois, le long de y : cernes serrés, déviés autour des nœuds."""
    g = np.random.default_rng(graine)
    y, x = np.mgrid[0:t, 0:t] / t
    dev = (bruit(t, 1, 4, graine + 1, 1.7, (5, 1)) - .5) * .10
    oeil = np.zeros((t, t))
    for _ in range(noeuds):
        cx, cy, r = *g.random(2), g.uniform(.008, .017)
        dx, dy = (x - cx + .5) % 1 - .5, ((y - cy + .5) % 1 - .5) * .42
        d = np.hypot(dx, dy)
        dev = dev + np.sign(dx) * r * np.exp(-(d / (r * 1.7)) ** 2) * .9
        oeil = np.maximum(oeil, np.exp(-(d / (r * .62)) ** 4))
    serre = lis(bruit(t, 1, 4, graine + 3, 1.5, (12, 1)), x + dev, y) # cernes tantôt larges, tantôt serrés
    cerne = np.sin((x + dev) * 2 * np.pi * 26 + 46 * serre) * .5 + .5
    fibre = bruit(t, 8, 7, graine + 2, 1.0, (24, 1))
    return cerne ** 1.6, fibre, oeil


def planche_(nom, larges, graine, vieux, clous, metres_moy):
    """Planches ou bois équarri. Le fil court le long de y."""
    g, T, t = np.random.default_rng(graine), Tas(), 1024
    cerne, fibre, oeil = veines(t, graine, 9)
    gerce = np.clip((bruit(t, 5, 5, graine + 5, 1.0, (18, 1)) - .83) * 9, 0, 1)
    gros = bruit(t, 2, 5, graine + 6, 1.6)
    w = g.uniform(.82, 1.2, larges) if larges > 1 else np.ones(1)
    w = np.concatenate([[0], np.cumsum(w / w.sum())])
    for i in range(larges):
        joint = .0035 if larges > 1 else 0
        nx = int(1000 * (w[i + 1] - w[i])) + 2
        yy = np.linspace(-.12, 1.12, 1100)
        u, Y = np.meshgrid(np.linspace(0, 1, nx), yy)
        X = w[i] + joint + u * (w[i + 1] - w[i] - 2 * joint)
        d = np.minimum(u, 1 - u) * (w[i + 1] - w[i])
        X = X + np.where(d < .006, (lis(gros, Y * 0 + i * .21, Y * 2) - .5) * .006 * np.sign(.5 - u), 0) if larges > 1 else X
        dec = g.integers(0, t, 2) if larges > 1 else (0, 0)
        lit = lambda c: lis(np.roll(c, dec, (0, 1)), X, Y)
        a, f, o, k = lit(cerne), lit(fibre), lit(oeil), lit(gerce)
        rond = np.clip(d / .010, 0, 1) if larges > 1 else 1.0
        Z = .030 + a * .0015 * vieux + (f - .5) * .0042 * vieux - k * .012 + o * .0020 - (1 - rond) ** 2 * .012 if larges > 1 else .030 + a * .0015 * vieux + (f - .5) * .0045 * vieux - k * .012 + o * .002
        if larges > 1:
            Z = Z + (u - .5) ** 2 * g.uniform(-.018, .018) + g.uniform(-.002, .003)
        ton = (.62 + .20 * (a - .5) + .30 * (f - .5) + .16 * (lit(gros) - .5) - .30 * k) * (1 - .52 * o) * (g.uniform(.80, 1.14) if larges > 1 else 1)
        te = g.uniform(-1, 1)
        C = ton[..., None] * (1 + (.5 - a)[..., None] * np.array([.10, 0, -.12])) * np.array([1 + .03 * te, 1, 1 - .05 * te])
        q = np.dstack([X, Y, Z])
        for dx in (-1, 0, 1):
            ok = (X[0] + dx > -.1) & (X[0] + dx < 1.1) # seulement la marge utile
            if ok.sum() < 2:
                continue
            piece = (q + (dx, 0, 0))[:, ok]
            T.v.append(piece.reshape(-1, 3)); T.c.append(C[:, ok].reshape(-1, 3))
            A, B = piece.shape[:2]
            ii, jj = np.meshgrid(np.arange(A - 1), np.arange(B - 1), indexing="ij")
            b = (ii * B + jj).ravel()
            T.f.append(np.stack([b, b + 1, b + B + 1, b + B], 1) + T.n)
            T.n += A * B
        for cy in clous:
            for cu in (.22, .78): # clous forgés, une larme de rouille dessous
                cx = w[i] + cu * (w[i + 1] - w[i])
                an, r = np.meshgrid(np.linspace(0, 2 * np.pi, 16, endpoint=False), np.linspace(0, 1, 7))
                R = .0062 * (1 + .12 * np.sin(an * 4 + i))
                T.grille(np.dstack([cx + np.cos(an) * R * r, cy + np.sin(an) * R * r, .037 + .004 * np.sqrt(np.maximum(1 - r * r, 0))]).transpose(0, 1, 2), np.array([.22, .19, .18]), tour=True)
    T.fond(0.0, (.05, .045, .04), 60)
    sortir(nom, T, 1024, .022, 1.35, metres_moy)


def planche(): planche_("planche", 6, 41, 1.0, (.10, .60), .60)
def poutre(): planche_("poutre", 1, 51, 1.25, (), .62)


def taille():
    """Pierre de taille : blocs réglés à la main, arêtes émoussées, layage de l'outil, éclats, joints creux."""
    g, T, rangs = np.random.default_rng(61), Tas(), 7
    grain, gros, piq = bruit(1024, 14, 6, 62, 1.35), bruit(1024, 3, 6, 63, 1.6), np.clip((bruit(1024, 22, 3, 64, .8) - .84) * 7, 0, 1)
    outil = bruit(1024, 20, 4, 65, .8, (1, .16))
    pas = 1 / rangs
    for r in range(rangs):
        n = int(g.integers(3, 6))
        w = g.uniform(.7, 1.4, n); w = np.concatenate([[0], np.cumsum(w / w.sum())]) + g.random()
        for i in range(n):
            x0, x1, y0, y1 = w[i] + .0042, w[i + 1] - .0042, r * pas + .0042, (r + 1) * pas - .0042
            u, v, X, Y = plaque(x0, x1, y0, y1, int((x1 - x0) * 620) + 4, 90)
            ox, oy = g.random(2)
            m, f, q, o = lis(gros, X + ox, Y + oy), lis(grain, X + ox, Y + oy), lis(piq, X + oy, Y + ox), lis(outil, X + ox, Y + oy)
            d = bords(u, v, x1 - x0, y1 - y0)
            coins = np.hypot(np.minimum(u, 1 - u) * (x1 - x0), np.minimum(v, 1 - v) * (y1 - y0))
            mous = .010 + .022 * np.clip(m - .5, 0, 1)
            rond = 1 - np.clip(1 - d / mous, 0, 1) ** 2.2
            rond = rond * np.clip(.35 + coins / .022, 0, 1)
            Z = .006 + rond * (.036 + g.uniform(-.006, .008)) + (m - .5) * .013 + (f - .5) * .0036 + (o - .5) * .0042 * (g.random() < .6) - q * .006 + (u - .5) * g.uniform(-.008, .008) + (v - .5) * g.uniform(-.006, .006)
            ton = g.uniform(.56, .86) + .20 * (m - .5) + .12 * (f - .5) - .12 * q
            te = g.uniform(-1, 1)
            X = X + (m - .5) * .010 + (lis(gros, X * 2 + oy, Y * 2) - .5) * .006 # le tailleur n'a pas de règle
            Y = Y + (lis(gros, X + oy, Y + ox) - .5) * .012
            T.grille(np.dstack([X, Y, Z]), (ton * (.80 + .20 * rond))[..., None] * np.array([1 + .05 * te, 1, 1 - .06 * te]))
    j = bruit(512, 20, 5, 66, .9)
    T.fond(.010 + .008 * j, np.dstack([.42 + .18 * j] * 3) * np.array([1.03, 1, .93]), 512)
    sortir("taille", T, 1024, .035, 1.15, .52)


def tresse(T, n, demi, ep, seg, teinte, g, forme=.9):
    """Armure toile : n fils dans chaque sens, vraiment passés dessus dessous."""
    s = np.linspace(-.06, 1.06, seg)
    an = np.linspace(0, 2 * np.pi, 7)[:-1]
    for sens in (0, 1):
        for i in range(-1, n + 1):
            c = (i + .5) / n
            gr = np.random.default_rng(1000 * sens + i % n)
            phase = np.pi * ((i % 2) + sens)
            z = np.sin(s * np.pi * n + phase) * ep
            lat = c + demi * .10 * np.sin(s * 2 * np.pi * gr.integers(2, 7) + gr.uniform(0, 6))
            r = demi * (1 + .14 * np.sin(s * 2 * np.pi * gr.integers(9, 20) + gr.uniform(0, 6)))
            A = lat[:, None] + np.cos(an)[None] * r[:, None]
            Z = z[:, None] + np.sin(an)[None] * r[:, None] * forme
            S = np.broadcast_to(s[:, None], A.shape)
            C = np.broadcast_to((teinte(gr) * (.94 + .12 * np.sin(s * 2 * np.pi * gr.integers(3, 9))))[:, None, None], A.shape + (3,))
            P = np.stack([A, S, Z], -1) if sens else np.stack([S, A, Z], -1)
            k = P.shape
            b0 = np.arange(k[0] - 1)[:, None] * 6 + np.arange(6)[None]
            b1 = np.arange(k[0] - 1)[:, None] * 6 + (np.arange(6)[None] + 1) % 6
            T.v.append(P.reshape(-1, 3)); T.c.append(C.reshape(-1, 3))
            T.f.append(np.stack([b0, b1, b1 + 6, b0 + 6], -1).reshape(-1, 4) + T.n)
            T.n += k[0] * 6


def drape(T, champ, force):
    for i, v in enumerate(T.v):
        v[:, 2] += (lis(champ, v[:, 0], v[:, 1]) - .5) * force


def toile():
    """Grosse toile des tentures, bâches et voiles."""
    g, T = np.random.default_rng(71), Tas()
    tresse(T, 56, .0080, .0042, 500, lambda r: r.uniform(.62, .88), g)
    use = bruit(512, 3, 6, 72, 1.4)
    for v, c in zip(T.v, range(len(T.c))):
        T.c[c] = T.c[c] * (.80 + .40 * lis(use, v[:, 0], v[:, 1]))[:, None]
    drape(T, bruit(512, 1, 4, 73, 1.8), .035)
    T.fond(-.03, (.10, .10, .10), 40)
    sortir("toile", T, 512, .02, .8, .66)


def tissu():
    """Laine des manteaux : tissage serré, faux plis, usure, une couture au point sellier."""
    g, T = np.random.default_rng(81), Tas()
    tresse(T, 84, .0056, .0027, 520, lambda r: r.uniform(.70, .88), g)
    pli, use, tache = 1 - np.abs(bruit(512, 2, 5, 82, 1.7) * 2 - 1), np.clip((bruit(512, 4, 6, 83) - .60) * 4, 0, 1), bruit(512, 2, 6, 84, 1.5)
    for i, v in enumerate(T.v):
        q = lambda c: lis(c, v[:, 0], v[:, 1])
        T.c[i] = T.c[i] * (.76 + .26 * q(tache) + .10 * q(pli) + .16 * q(use))[:, None] * (1 + (q(tache)[:, None] - .5) * np.array([.05, 0, -.05]))
        v[:, 2] -= .014 * np.exp(-(((v[:, 1] - .5) % 1 - .0) / .006) ** 2) + .014 * np.exp(-(((v[:, 1] - .5) % 1 - 1.0) / .006) ** 2)
    drape(T, pli, .030)
    for k in range(26): # points de couture
        s, a = np.meshgrid(np.linspace(-1, 1, 12), np.linspace(0, 2 * np.pi, 9)[:-1], indexing="ij")
        X, Y = (k + .5) / 26 + s * .0125, .5 + np.cos(a) * .0042 + s * .0015
        T.grille(np.dstack([X, Y, lis(pli, X, Y) * .030 - .015 + .003 + .0065 * (1 - s ** 4) + np.sin(a) * .0036]), np.array([.98, .93, .82]), tour=True)
    T.fond(-.05, (.12, .12, .12), 40)
    sortir("tissu", T, 1024, .016, .62, 0.784, True, .5)


def maille():
    """Cotte de mailles : chaque anneau est un tore, pris dans ses quatre voisins."""
    g, T, nx, ny = np.random.default_rng(91), Tas(), 14, 20
    rouille = bruit(512, 3, 6, 92)
    a, b = np.meshgrid(np.linspace(0, 2 * np.pi, 29)[:-1], np.linspace(0, 2 * np.pi, 11)[:-1], indexing="ij")
    a, b = np.concatenate([a, a[:1]]), np.concatenate([b, b[:1]])
    for r in range(ny):
        sens = 1 if r % 2 else -1
        for i in range(nx):
            cx, cy = (i + .5 * (r % 2)) / nx, (r + .5) / ny
            R, e = .0425 * g.uniform(.96, 1.04), .0088
            x, y, z = (R + e * np.cos(b)) * np.cos(a), (R + e * np.cos(b)) * np.sin(a) * .96, e * np.sin(b)
            t = .50 * sens + g.normal(0, .05)
            y, z = y * math.cos(t) - z * math.sin(t), y * math.sin(t) + z * math.cos(t)
            q = float(lis(rouille, np.array([cx]), np.array([cy]))[0])
            C = np.array([.80, .80, .82]) * g.uniform(.82, 1.05) * (1 - .35 * max(q - .55, 0)) * (1 + max(q - .70, 0) * np.array([.7, -.1, -.6]))
            T.grille(np.dstack([cx + x, cy + y, .05 + z]), C, tour=True)
    T.fond(-.01, (.10, .09, .085), 40)
    sortir("maille", T, 1024, .045, .95, 0.577, True, .75)


def cuir():
    """Cuir épais : grain en écailles, plis de flexion, griffures, bord usé."""
    T, t = Tas(), 1024
    a, b = cellules(t, 2600, 101)
    grain = norme(np.minimum(b - a, 11))
    pli = np.clip(1 - np.abs(bruit(t, 2, 3, 102, 1.8, (1, 2)) - .5) / .012, 0, 1) * np.clip((bruit(t, 2, 3, 107) - .45) * 4, 0, 1)
    onde, tache, use = bruit(t, 2, 4, 103, 1.8), bruit(t, 2, 6, 104, 1.5), np.clip((bruit(t, 5, 6, 105) - .64) * 4, 0, 1)
    g, griffe = np.random.default_rng(106), np.zeros((t, t))
    for _ in range(90):
        p, an, L = g.random(2) * t, g.uniform(0, math.pi), g.uniform(20, 150)
        s = np.arange(0, L, .5)
        griffe[(p[0] + np.sin(an) * s + 3 * np.sin(s / 40)).astype(int) % t, (p[1] + np.cos(an) * s).astype(int) % t] = g.uniform(.4, 1)
    griffe = norme(flou(griffe, 1.1), 0, 99.8)
    Z = grain ** .6 * .0030 * (1 - .6 * use) + (onde - .5) * .030 - pli * .0040 - griffe * .003
    ton = .60 + .15 * (tache - .5) + .12 * (grain - .5) + .20 * use - .22 * pli + .16 * griffe
    T.fond(Z, ton[..., None] * (1 + (tache[..., None] - .5) * np.array([.07, .01, -.06])), t)
    sortir("cuir", T, 1024, .010, 1.6, 0.677, True, .6)


def acier():
    """Plate forgée : coups de marteau, entailles à bourrelet, piqûres de rouille, crasse dans les creux."""
    g, T, t = np.random.default_rng(111), Tas(), 1024
    y, x = np.mgrid[0:t, 0:t] / t
    Z = np.zeros((t, t))
    for _ in range(170):
        cx, cy, R = *g.random(2), g.uniform(.030, .065)
        d = np.hypot((x - cx + .5) % 1 - .5, (y - cy + .5) % 1 - .5) / R
        Z = np.where(d < 1, np.minimum(Z, Z * .5 - (1 - d * d) * .0034 * g.uniform(.6, 1.2)), Z)
    Z = flou(Z, 2.5)
    fine, coupe = np.zeros((t, t)), np.zeros((t, t))
    for n, cible, L0, large in ((620, fine, 40, .5), (34, coupe, 90, 1.7)):
        for _ in range(n):
            p, an, L = g.random(2) * t, g.normal(.6, .55), g.exponential(L0) + 10
            s = np.arange(0, L, .4)
            i, j = (p[0] + np.sin(an) * s).astype(int) % t, (p[1] + np.cos(an) * s).astype(int) % t
            cible[i, j] = np.maximum(cible[i, j], g.uniform(.3, 1) * np.sin(np.pi * s / L) ** .5)
        cible[:] = norme(flou(cible, large), 0, 99.9)
    brosse = bruit(t, 40, 4, 112, .6, (1, .10))
    rou = np.clip((bruit(t, 4, 7, 113, 1.3) - .74) * 6, 0, 1)
    piq = np.clip((bruit(t, 60, 3, 114, .5) - .62) * 3, 0, 1) * rou
    crasse = np.clip((bruit(t, 3, 7, 115, 1.4) - .48) * 2.6, 0, 1)
    Z = Z - fine * .0009 - coupe * .0040 + flou(coupe, 5) * .0022 - piq * .0022 + rou * .0009 + (brosse - .5) * .0005
    creux = norme(-Z)
    ton = .78 + .10 * (brosse - .5) + .24 * fine + .34 * coupe - .20 * crasse * creux - .16 * creux
    C = ton[..., None] * np.array([1, 1, 1.01]) * (1 - rou[..., None]) + rou[..., None] * np.array([.46, .27, .16]) * (.7 + .6 * bruit(t, 30, 4, 116)[..., None])
    T.fond(Z, C, t)
    sortir("acier", T, 1024, .010, 2.0, 0.755, True, .35)
    r = np.clip(1.235 * (.46 + .10 * brosse + .28 * crasse * creux + .42 * rou - .10 * fine - .16 * coupe), 0, 1)
    ecrire("acier_r", np.dstack([r] * 3))


def peau():
    """Peau : pores, plis fins qui se croisent, marbrures du sang."""
    T, t = Tas(), 1024
    a, b = cellules(t, 5200, 121)
    pore = norme(np.minimum(b - a, 7))
    ride = np.clip(1 - np.abs(bruit(t, 7, 4, 122, 1.2, (1, 2.4)) - .5) / .05, 0, 1)
    marbre, sang, onde = bruit(t, 3, 6, 123, 1.4), bruit(t, 4, 4, 124, 1.5), bruit(t, 5, 4, 125, 1.6)
    Z = pore ** .7 * .0019 + (onde - .5) * .008 - ride * .0014
    ton = .72 + .10 * (marbre - .5) + .05 * (pore - .5) - .05 * ride
    T.fond(Z, ton[..., None] * (1 + (sang[..., None] - .4) * np.array([.05, -.05, -.05])), t)
    sortir("peau", T, 1024, .008, 1.5, 0.754, True, .45)


def os_():
    """Os et ivoire vieux : fissures longues, porosité, creux jaunis."""
    T, t = Tas(), 1024
    a, b = cellules(t, 34, 131)
    fend = np.clip(1 - np.abs(b - a + (bruit(t, 10, 5, 132) - .5) * 16) / 2.6, 0, 1) * np.clip((bruit(t, 2, 4, 133) - .42) * 5, 0, 1)
    fibre, pores = bruit(t, 8, 6, 134, 1., (1, .12)), np.clip((bruit(t, 50, 3, 135, .5) - .70) * 5, 0, 1) * np.clip((bruit(t, 3, 4, 136) - .5) * 4, 0, 1)
    gros = bruit(t, 2, 6, 137, 1.5)
    Z = (gros - .5) * .020 + (fibre - .5) * .0032 - fend * .010 - pores * .005
    ton = .70 + .20 * (gros - .5) + .12 * (fibre - .5) - .34 * fend - .26 * pores
    T.fond(Z, ton[..., None] * (1 + (.5 - gros[..., None]) * np.array([.05, 0, -.16])), t)
    sortir("os", T, 1024, .014, 1.5, 0.754, True, .6)


TOUT = {"ardoise": ardoise, "tuile": tuile, "chaume": chaume, "crepi": crepi, "planche": planche, "poutre": poutre, "taille": taille, "toile": toile,
        "tissu": tissu, "maille": maille, "cuir": cuir, "acier": acier, "peau": peau, "os": os_}
for nom in sys.argv[2:] or TOUT:
    TOUT[nom]()
