"""Jambes articulées de Vaelen : sept plaques au genou, solerets à lames, cotte de mailles, courroies ; et l'atterrissage à trois appuis.
python3 tools/make_jambes.py SOURCE.glb   (SOURCE = sortie de make_vaelen.py puis ajoute_uv.py)  ->  models/vaelen.glb"""
import json, struct, sys
import numpy as np
from pathlib import Path
from scipy.spatial.transform import Rotation as R
from scipy.optimize import least_squares
from glb import Glb

b = open(sys.argv[1], "rb").read()
n = struct.unpack("<I", b[12:16])[0]
J = json.loads(b[20:20 + n]); O = 28 + n
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
CT = {5120: "i1", 5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}


def lire(i):
    a = J["accessors"][i]; v = J["bufferViews"][a["bufferView"]]; c = NC[a["type"]]; d = np.dtype(CT[a["componentType"]])
    q = np.ndarray((a["count"], c), d, b, O + v.get("byteOffset", 0) + a.get("byteOffset", 0), (v.get("byteStride", d.itemsize * c), d.itemsize)).copy()
    return q.astype(float) / np.iinfo(d).max if a.get("normalized") else q


par = {c: i for i, x in enumerate(J["nodes"]) for c in x.get("children", [])}
os_ = J["skins"][0]["joints"]
assert "genouG" not in [J["nodes"][k]["name"] for k in os_], "source déjà articulée"
pos, bones = {}, []
for k in os_:
    p = par.get(k)
    q = np.array(J["nodes"][k].get("translation", [0, 0, 0]), float) + (pos[p] if p in pos else 0)
    pos[k] = q
    bones.append((J["nodes"][k]["name"], J["nodes"][p]["name"] if p in pos else None, q))
LAMES = [("cuisse1", .125), ("cuisse2", .25), ("cuisse3", .375), ("genou", .5), ("greve1", .625), ("greve2", .75), ("greve3", .875)]
for c, e in (("D", -1), ("G", 1)):
    for nom, _ in LAMES:
        bones.append((nom + c, "jambe" + c, np.array([.1 * e, .5, 0])))
    bones.append(("orteils" + c, "pied" + c, np.array([.1 * e, .022, .125])))
    bones.append(("tassette" + c, "bassin", np.array([.13 * e, .985, .02])))
nom_os = [x[0] for x in bones]
ID = {x: i for i, x in enumerate(nom_os)}
g = Glb(); g.skeleton(bones)

# ------------------------------------------------ plaques
S = {}  # matière -> liste de (p, n, c, uv, j, w, f)
rng = np.random.default_rng(5)


def normales(p, f):
    fn = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]); q = np.zeros_like(p)
    for i in range(3):
        np.add.at(q, f[:, i], fn)
    return q / (np.linalg.norm(q, axis=1, keepdims=True) + 1e-12)


def grille(nu, nv, sens=1):
    i, j = np.meshgrid(np.arange(nu - 1), np.arange(nv - 1), indexing="ij"); k = (i * nv + j).ravel()
    f = np.concatenate([np.stack([k, k + nv, k + 1], 1), np.stack([k + 1, k + nv, k + nv + 1], 1)])
    return f if sens > 0 else f[:, ::-1]


def pose(m, p, f, col, w, dehors=None, usure=None):
    """w : {os: poids (nombre ou tableau)} ; dehors : direction extérieure par sommet, pour orienter les faces."""
    nr = normales(p, f)
    if dehors is not None and (nr * dehors).sum() < 0:
        f, nr = f[:, ::-1], -nr
    c = np.tile(np.array(col, float), (len(p), 1)) * (.82 + .36 * rng.random(len(p)))[:, None]
    if usure is not None:
        c = c * (1 + usure[:, None])
    k = np.abs(nr).argmax(1)[:, None]
    uv = np.where(k == 0, p[:, [2, 1]], np.where(k == 1, p[:, [0, 2]], p[:, [0, 1]])) * (9. if m == "maille" else 3.2)
    W = np.zeros((len(p), len(bones)))
    for o, v in w.items():
        W[:, ID[o]] = v
    j = np.argsort(-W, 1)[:, :4]
    ww = np.take_along_axis(W, j, 1); ww /= ww.sum(1, keepdims=True)
    S.setdefault(m, []).append((p, nr, c, uv, j, ww, f))


ACIER, CUIR, OMBRE = [.40, .395, .39], [.085, .045, .026], [.05, .045, .04]


def tube(pts, r, m, col, w, ferme=False, n=7, plat=1., ref=None):
    """Bourrelet le long d'une ligne ; plat < 1 : sangle."""
    pts = np.asarray(pts, float); N = len(pts)
    t = np.roll(pts, -1, 0) - np.roll(pts, 1, 0) if ferme else np.gradient(pts, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-9
    a = ref if ref is not None else pts - pts.mean(0)
    a = a - (a * t).sum(1, keepdims=True) * t; a /= np.linalg.norm(a, axis=1, keepdims=True) + 1e-9
    q = np.cross(t, a)
    s = np.linspace(0, 2 * np.pi, n + 1)
    d = np.cos(s)[None, :, None] * a[:, None] * plat + np.sin(s)[None, :, None] * q[:, None]
    p = (pts[:, None] + d * r).reshape(-1, 3)
    f = grille(N, n + 1)
    if ferme:
        k = np.arange(n); u = (N - 1) * (n + 1) + k
        f = np.concatenate([f, np.stack([u, k, u + 1], 1), np.stack([u + 1, k, k + 1], 1)])
    pose(m, p, f, col, {o: (np.repeat(v, n + 1) if np.ndim(v) else v) for o, v in w.items()}, d.reshape(-1, 3), np.full(len(p), .25) if m == "acier" else None)


def rivet(c, d, r, w, m="laiton", col=(.30, .23, .15)):
    d = np.array(d, float) / np.linalg.norm(d); a = np.cross(d, [.3, .9, .1]); a /= np.linalg.norm(a); q = np.cross(d, a)
    u, v = np.meshgrid(np.linspace(0, np.pi / 2, 4), np.linspace(0, 2 * np.pi, 9), indexing="ij")
    e = np.sin(u)[..., None] * (np.cos(v)[..., None] * a + np.sin(v)[..., None] * q) + np.cos(u)[..., None] * d * .7
    pose(m, (np.array(c) + e * r).reshape(-1, 3), grille(4, 9), col, w, e.reshape(-1, 3))


def coque(F, nu, nv, w, ep=.0035, bords="", rb=.0035, m="acier", col=ACIER, wv=None, centre=None):
    """Plaque d'épaisseur ep, surface F(u, v) dans [0,1]² ; bords : côtés roulés parmi u0 u1 v0 v1."""
    u, v = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv), indexing="ij")
    p = F(u, v); q = p.reshape(-1, 3); f = grille(nu, nv); nr = normales(q, f)
    c = q.mean(0) if centre is None else np.array(centre)
    if (nr * (q - c)).sum() < 0:
        nr = -nr
    if wv is not None:
        w = {o: x(u, v).ravel() for o, x in wv.items()}
    bord = np.exp(-np.minimum(np.minimum(u, 1 - u) * nu, np.minimum(v, 1 - v) * nv) / .8).ravel()
    pose(m, q, f, col, w, nr, .55 * bord if m == "acier" else None)
    pose(m, q - nr * ep, f, np.array(col) * .3, w, -nr)
    P = p.reshape(nu, nv, 3); N_ = nr.reshape(nu, nv, 3); I = np.arange(nu * nv).reshape(nu, nv)
    for nom, s in (("u0", (0, slice(None))), ("u1", (-1, slice(None))), ("v0", (slice(None), 0)), ("v1", (slice(None), -1))):
        ligne, nn = P[s], N_[s]; ww = {o: (np.ravel(x)[I[s]] if np.ndim(x) else x) for o, x in w.items()}
        if nom in bords:
            tube(ligne - nn * ep * .3, rb, m, np.array(col) * 1.15, ww, ref=nn)
        else:  # tranche
            z = np.concatenate([ligne, ligne - nn * ep]); k = np.arange(len(ligne) - 1); L = len(ligne)
            voisin = P[{"u0": (1, slice(None)), "u1": (-2, slice(None)), "v0": (slice(None), 1), "v1": (slice(None), -2)}[nom]]
            d = ligne - voisin
            pose(m, z, np.concatenate([np.stack([k, k + 1, k + L], 1), np.stack([k + 1, k + L + 1, k + L], 1)]), np.array(col) * 1.35, {o: (np.tile(x, 2) if np.ndim(x) else x) for o, x in ww.items()}, np.tile(d, (2, 1)))


interp = lambda x, *k: np.interp(x, [a[0] for a in k], [a[1] for a in k])
doux = lambda a, z, x: np.clip((x - a) / (z - a), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (z - a), 0, 1))


def anneau(e, y, rx, rz, a0, a1, dz=0., crete=0.):
    """Contour horizontal autour de l'axe de la jambe ; angle 0 = devant, positif = dehors."""
    def F(u, v):
        a = np.radians(a0 + (a1 - a0) * v); Y = y(u, a)
        k = 1 + crete * np.exp(-(a / .16) ** 2)
        return np.stack([e * (.1 + rx(Y) * np.sin(a)), Y, dz + rz(Y) * np.cos(a) * k], -1)
    return F


def sangle(e, y, rx, rz, o, a0, a1, dz=0., boucle=None):
    a = np.radians(np.linspace(a0, a1, 26))
    p = np.stack([e * (.1 + (rx(y) + .004) * np.sin(a)), np.full_like(a, y), dz + (rz(y) + .004) * np.cos(a)], 1)
    d = np.stack([e * np.sin(a), 0 * a, np.cos(a)], 1)
    tube(p, .0095, "cuir", CUIR, {o: 1}, plat=.33, ref=d, n=8)
    a = np.radians(boucle)
    c = np.array([e * (.1 + (rx(y) + .008) * np.sin(a)), y, dz + (rz(y) + .008) * np.cos(a)]); d = np.array([e * np.sin(a), 0, np.cos(a)]); t = np.cross([0, 1, 0], d)
    s = np.radians(np.arange(45, 405, 45 / 2)); q = np.clip(1.35 * np.cos(s), -1, 1)[:, None] * t * .011 + np.clip(1.35 * np.sin(s), -1, 1)[:, None] * np.array([0, .014, 0])
    tube(c + q, .0021, "laiton", [.30, .23, .15], {o: 1}, ferme=True, n=6)
    tube([c - t * .011, c + t * .012], .0016, "laiton", [.30, .23, .15], {o: 1}, n=5, ref=np.tile(d, (2, 1)))


for c, e in (("D", -1), ("G", 1)):
    K = np.array([.1 * e, .5, 0]); cu, ti, pi, ge, ort = "jambe" + c, "tibia" + c, "pied" + c, "genou" + c, "orteils" + c
    # --- chausse de mailles : une manche continue, qui s'étire au genou
    rin = lambda y: interp(y, (.06, .040), (.14, .046), (.30, .070), (.40, .068), (.5, .068), (.60, .074), (.82, .088))

    def F(u, v):
        y = .80 + (.10 - .80) * u; a = v * 2 * np.pi; r = rin(y) * (1 + .012 * np.sin(y * 260) * (np.cos(a) < .2))
        return np.stack([e * .1 + r * .95 * np.sin(a), y, r * np.cos(a) - .004], -1)
    H = lambda u: .80 + (.10 - .80) * u
    coque(F, 64, 26, None, .002, m="maille", col=[.30, .30, .30], wv={cu: lambda u, v: doux(.5, .57, H(u)), ge: lambda u, v: np.where(H(u) >= .5, 1 - doux(.5, .57, H(u)), doux(.43, .5, H(u))), ti: lambda u, v: np.where(H(u) >= .5, 0, 1 - doux(.43, .5, H(u)))}, centre=[.1 * e, .45, 0])
    # --- cuissot
    rx = lambda y: interp(y, (.52, .076), (.60, .083), (.70, .091), (.80, .094)); rz = lambda y: interp(y, (.52, .080), (.60, .088), (.70, .097), (.80, .104))
    coque(anneau(e, lambda u, a: .795 + (.528 + .055 * (1 - np.cos(a)) - .795) * u, rx, rz, -118, 128, .002, .035), 24, 40, {cu: 1}, .004, "u0v0v1", .0042)
    coque(anneau(e, lambda u, a: .775 - .045 * u - .012 * np.cos(a * 3) * u, lambda y: rx(y) + .0045, lambda y: rz(y) + .0045, -100, 110, .002, .03), 6, 36, {cu: 1}, .004, "u1", .0028)
    for a in (-88, -44, 44, 98):
        t = np.radians(a); rivet([e * (.1 + (rx(.752) + .0085) * np.sin(t)), .754, .002 + (rz(.752) + .0085) * np.cos(t)], [e * np.sin(t), 0, np.cos(t)], .0052, {cu: 1})
    for y, bk in ((.700, 142), (.618, 142)):
        sangle(e, y, lambda q: rx(q) - .006, lambda q: rz(q) - .008, cu, 104, 252, .002, bk)
    # --- genou : une cubitière et trois lames de part et d'autre, toutes sur le même axe
    def bande(R0, t0, t1, bosse=0., plein=0.):
        def F(u, v):
            ph = np.radians(-84 + 168 * v); m = (t0 + t1) / 2; k = plein + (1 - plein) * np.cos(ph) ** .55
            th = np.radians(m + (t1 - t0) * (u - .5) * k)
            r = R0 * (1 + bosse * np.exp(-(ph / .13) ** 2) + bosse * .8 * np.exp(-((th) / .4) ** 2) * np.cos(ph) ** 2)
            return np.stack([K[0] + e * R0 * .91 * np.sin(ph), K[1] + r * np.cos(ph) * np.sin(th), r * np.cos(ph) * np.cos(th)], -1)
        return F
    for o, R0, t0, t1 in (("cuisse3", .0935, 8, 47), ("cuisse2", .0900, 10, 54), ("cuisse1", .0868, 12, 61), ("greve1", .0935, -47, -8), ("greve2", .0900, -54, -10), ("greve3", .0868, -61, -12)):
        w = {o + c: 1}; haut = t1 > 0
        coque(bande(R0, t0, t1, .018), 9, 36, w, .0028, "u1" if haut else "u0", .0022, centre=K)
        # joint qui rougit au frottement, juste sous l'arête
        v = np.linspace(.12, .88, 30); u = np.full_like(v, .80 if haut else .20)
        tube(bande(R0 + .0012, t0, t1, .018)(u, v), .0017, "friction", [1, .36, .07], w, n=5, ref=bande(R0, t0, t1)(u, v) - K)
        for s in (-1, 1):
            t = np.radians((t0 + t1) / 2 + (13 if haut else -13)); ph = np.radians(s * 62)
            d = np.array([e * np.sin(ph), np.cos(ph) * np.sin(t), np.cos(ph) * np.cos(t)]); rivet(K + d * [R0 * .93, R0 * 1.01, R0 * 1.01], d, .0038, w)
    coque(bande(.0972, -39, 39, .07, .25), 22, 44, {ge: 1}, .004, "u0u1", .0036, centre=K)
    # garde latérale en éventail, à cannelures
    def F(u, v):
        a = np.radians(-150 + 300 * v); r = u * (.042 + .013 * np.cos(a) + .006 * np.abs(np.cos(3.5 * a)))
        z = -.012 - r * np.cos(a); y = r * np.sin(a) * 1.12
        return np.stack([e * (.1 + .0885 + .005 * u ** 2 + .0035 * np.cos(7 * a) * u - .004 * (u < .05)), .5 + y, z], -1)
    coque(F, 9, 48, {ge: 1}, .0035, "u1", .0030, centre=K)
    rivet(K + [e * .090, 0, -.012], [e, 0, 0], .011, {ge: 1}); rivet(K - [e * .087, 0, 0], [-e, 0, 0], .009, {ge: 1})
    # --- grève : jambière enveloppante, crête au tibia, mollet galbé
    gx = lambda y: interp(y, (.12, .056), (.17, .054), (.24, .061), (.34, .075), (.42, .077), (.48, .075)); gz = lambda y: interp(y, (.12, .060), (.17, .057), (.24, .066), (.34, .078), (.42, .079), (.48, .079))
    coque(anneau(e, lambda u, a: (.472 - .055 * (1 - np.cos(a))) + (.128 + .018 * np.cos(a) - (.472 - .055 * (1 - np.cos(a)))) * u, gx, gz, -180, 180, -.004, .05), 30, 52, {ti: 1}, .004, "u0u1", .0040)
    for s in (-1, 1):  # charnières des deux coquilles
        a = np.radians(98 * s); y = np.linspace(.16, .39, 20); tube(np.stack([e * (.1 + (gx(y) + .001) * np.sin(a)), y, -.004 + (gz(y) + .001) * np.cos(a)], 1), .0024, "acier", [.22, .22, .22], {ti: 1}, n=6, ref=np.tile([e * s, 0, 0], (20, 1)))
    for y in (.375, .185):
        sangle(e, y, lambda q: gx(q) + .001, lambda q: gz(q) + .001, ti, 60, 262, -.004, 78)
    # --- cou-de-pied : trois lames qui se partagent la flexion de la cheville
    for i in range(3):
        k = (i + 1) / 4; y0 = .150 - .024 * i
        def F(u, v, y0=y0, i=i):
            a = np.radians(-112 + 224 * v); y = y0 - .030 * u - .004 * np.cos(a); av = np.cos(a)
            return np.stack([e * (.1 + (.0545 + .0012 * i + .002 * u) * np.sin(a)), y, np.where(av > 0, (.060 + .010 * i + .010 * u) * av, .062 * av)], -1)
        coque(F, 5, 34, {ti: 1 - k, pi: k}, .0028, "u1", .0022, centre=[.1 * e, .1, 0])
    # --- soleret : talon, lames, pointe
    larg = lambda z: interp(z, (-.082, .034), (-.05, .046), (0, .050), (.06, .053), (.11, .055), (.15, .049), (.185, .034), (.212, .012), (.222, .003))
    haut_ = lambda z: interp(z, (-.082, .088), (0, .098), (.04, .090), (.08, .070), (.12, .055), (.16, .043), (.20, .028), (.222, .014))
    def voute(z0, z1, gros=0., biais=.012):
        def F(u, v):
            a = np.radians(-90 + 180 * v); z = z0 + (z1 - z0) * u - biais * (1 - np.cos(a)); k = 1 + gros + .02 * u * (gros > 0)
            return np.stack([e * (.1 + larg(z) * k * np.sign(np.sin(a)) * np.abs(np.sin(a)) ** .8), .006 + haut_(z) * k * np.abs(np.cos(a)) ** .72 * (1 + .05 * np.exp(-(a / .15) ** 2)), z], -1)
        return F
    coque(voute(-.004, .046, .0, .0), 7, 30, {pi: 1}, .003, "u1", .0024, centre=[.1 * e, .0, .02])
    def F(u, v):  # talon
        a = np.radians(90 + 180 * v); y = .006 + u * .100; s = 1 - .10 * u
        return np.stack([e * (.1 + .050 * s * np.sin(a)), y, .002 + .082 * (1 - .22 * np.sin(u * 3.1)) * np.cos(a)], -1)
    coque(F, 9, 24, {pi: 1}, .0035, "u1", .003, centre=[.1 * e, .05, 0])
    nb = 7
    for i in range(nb):  # la lame de derrière recouvre celle de devant
        z0 = .036 + i * .0155; k = float(np.clip((i - .5) / (nb - 1), 0, 1))
        coque(voute(z0, z0 + .026, .055 - .006 * i), 5, 30, {pi: 1 - k, ort: k}, .0024, "u1", .0021, centre=[.1 * e, .0, z0])
        for s in (-1, 1):
            q = voute(z0, z0 + .026, .055 - .006 * i)(np.array(.45), np.array(.5 + s * .37)); rivet(q + [e * s * .001, 0, 0], [e * s, .35, 0], .0030, {pi: 1 - k, ort: k})
        if i > 2:
            v = np.linspace(.2, .8, 18); tube(voute(z0, z0 + .026, .063 - .006 * i)(np.full(18, .8), v), .0014, "friction", [1, .36, .07], {pi: 1 - k, ort: k}, n=5, ref=np.tile([0, 1., 0], (18, 1)))
    coque(voute(.140, .222, .0, .004), 16, 30, {ort: 1}, .0035, "u0", .0026, centre=[.1 * e, .0, .17])
    # semelle de cuir ferrée, pliée aux orteils
    z = np.linspace(-.080, .214, 36); u, v = np.meshgrid(z, np.linspace(-1, 1, 7), indexing="ij"); k = doux(.105, .140, u).ravel()
    for y, d in ((.012, 1), (.0, -1)):
        q = np.stack([e * (.1 + larg(u) * .97 * v), np.full_like(u, y), u], -1).reshape(-1, 3); pose("cuir", q, grille(36, 7), CUIR, {pi: 1 - k, ort: k}, np.tile([0, d, 0], (len(q), 1)))
    for s in (-1, 1):
        q = np.stack([e * (.1 + larg(z) * .97 * s), np.full_like(z, .006), z], 1); tube(q, .0062, "cuir", CUIR, {pi: 1 - doux(.105, .140, z), ort: doux(.105, .140, z)}, n=6, ref=np.tile([s * e, 0, 0], (36, 1)))

# ------------------------------------------------ ancien corps, sans ses jambes
NOMS = [J["materials"][q]["name"] for q in range(len(J["materials"]))]
VERS = {"acier": "vaelen0", "maille": "maille", "cuir": "vaelen2", "laiton": "vaelen6", "friction": "friction"}
mats = {}
for k, m in enumerate(J["materials"]):
    r = m["pbrMetallicRoughness"]; mats[m["name"]] = g.material(m["name"], r["roughnessFactor"], r["metallicFactor"])
mats["maille"] = g.material("maille", .5, .8); mats["friction"] = g.material("friction", .5, 0)
prims = {}
anc = [x["name"] for x in (J["nodes"][k] for k in os_)]
jam = [anc.index(o + c) for o in ("tibia", "pied") for c in "DG"]; cuis = [anc.index("jambe" + c) for c in "DG"]
for m in J["meshes"][0]["primitives"]:
    A = m["attributes"]; q = {k: lire(A[v]) for k, v in dict(p="POSITION", n="NORMAL", c="COLOR_0", uv="TEXCOORD_0", j="JOINTS_0", w="WEIGHTS_0").items()}; f = lire(m["indices"]).astype(int).reshape(-1, 3); q["j"] = q["j"].astype(int)
    P = q["p"]; nom = NOMS[m["material"]]
    wj = lambda l: (q["w"] * np.isin(q["j"], l)).sum(1)
    ax = np.hypot((np.abs(P[:, 0]) - .1), P[:, 2])
    # tout ce qui était jambe : sous le genou, ou plaqué contre la cuisse
    ote = (wj(jam) > .3) | ((wj(cuis + jam) > .5) & ((P[:, 1] < .585) | ((ax < .118) & (P[:, 1] < .80)))) & (nom != "vaelen1")
    f = f[~ote[f].any(1)]
    # tassettes : plaques larges sur le côté des hanches, menées par leur propre charnière
    if nom in ("vaelen0", "vaelen2", "vaelen6"):
        t = (P[:, 1] < .985) & (P[:, 1] > .60) & (np.abs(P[:, 0]) > .075) & (wj(cuis) > .02)
        if t.any():
            q["j"][t] = 0; q["w"][t] = 0; q["j"][t, 0] = np.where(P[t, 0] > 0, ID["tassetteG"], ID["tassetteD"]); q["w"][t, 0] = 1
        print(nom, "tassettes", t.sum(), "ôtés", ote.sum())
    if nom == "vaelen1":
        q["uv"] = q["uv"] * 9 / 3.2; nom = "maille" if True else nom
    u, inv = np.unique(f, return_inverse=True)
    if len(u):
        prims.setdefault(nom, []).append([q[k][u] for k in ("p", "n", "c", "uv", "j", "w")] + [inv.reshape(-1, 3)])
        prims[nom][-1][2] = prims[nom][-1][2][:, :3]
for m, l in S.items():
    prims.setdefault(VERS[m], []).extend([list(x) for x in l])
out = []
for nom, l in prims.items():
    d, F = 0, []
    for x in l:
        F.append(x[6] + d); d += len(x[0])
    p, nr, c, uv, j, w = [np.concatenate([x[i] for x in l]) for i in range(6)]
    out.append(dict(p=p, n=nr, c=c, uv=uv, j=j, w=w, f=np.concatenate(F), m=mats[nom]))
g.mesh("Vaelen", out)
ep = []
for m in J["meshes"][1]["primitives"]:
    A = m["attributes"]; ep.append(dict(p=lire(A["POSITION"]), n=lire(A["NORMAL"]), c=lire(A["COLOR_0"])[:, :3], uv=lire(A["TEXCOORD_0"]), f=lire(m["indices"]).astype(int).reshape(-1, 3), m=mats[NOMS[m["material"]]]))
g.mesh("Epee", ep, skinned=False)
for a in J["animations"]:
    q, d, t = {}, {}, None
    for h in a["channels"]:
        s = a["samplers"][h["sampler"]]; t = lire(s["input"])[:, 0]
        (q if h["target"]["path"] == "rotation" else d)[J["nodes"][h["target"]["node"]]["name"]] = lire(s["output"])
    g.animation(a["name"], t, q, d)

# ------------------------------------------------ atterrissage à trois appuis : cinématique inverse
rep = {x[0]: x[2] - (dict((y[0], y[2]) for y in bones)[x[1]] if x[1] else 0) for x in bones}
pere = {x[0]: x[1] for x in bones}
CORPS = [o for o in anc if o != "arme"]
LIB = {"bassin": 3, "torse": 3, "haut": 3, "tete": 2, "jambeG": 3, "tibiaG": 1, "piedG": 2, "jambeD": 3, "tibiaD": 1, "piedD": 2, "brasD": 3, "avantD": 2, "mainD": 2, "brasG": 3, "avantG": 1}
ordre = list(LIB)
eul = lambda x, y=0., z=0.: R.from_euler("YXZ", [y, x, z])


def depli(x):
    r, i = {}, 2
    for o in ordre:
        r[o] = tuple(x[i:i + LIB[o]]) + (0.,) * (3 - LIB[o]); i += LIB[o]
    return x[0], x[1], r


def fk(h, z, r):
    P, Q = {}, {}
    for o in CORPS:
        q = eul(*r.get(o, (0, 0, 0)))
        P[o] = np.array([0, h, z]) if o == "bassin" else P[pere[o]] + Q[pere[o]].apply(rep[o]); Q[o] = q if o == "bassin" else Q[pere[o]] * q
    return P, Q


def resout(vise, h0):
    """vise : (cheville G, cheville D, talon D levé, genou G plié, penché, main au sol ou None, regard)"""
    cg, cd, tal, plie, pen, main, regard = vise
    dep = {"jambeG": (-1.5, .1, .1), "tibiaG": (plie, 0, 0), "jambeD": (.8, 0, -.1), "tibiaD": (.3, 0, 0), "torse": (pen * .4, 0, 0), "haut": (pen * .4, 0, 0), "brasD": (-1.2, 0, -.1), "avantD": (-.3, 0, 0), "brasG": (.7, 0, .7), "avantG": (-.5, 0, 0)}
    x0 = np.concatenate([[h0, 0]] + [np.array(dep.get(o, (0, 0, 0)))[:LIB[o]] for o in ordre])

    def err(x):
        h, z, r = depli(x); P, Q = fk(h, z, r); k = []
        k += list((P["piedG"] - cg) * 30) + list((P["piedD"] - cd) * 30)
        k += list((Q["piedG"].apply([0, 1, 0]) - [0, 1, 0]) * 6) + [Q["piedG"].apply([0, 0, 1])[0] * 2 - .3]
        k += list((Q["piedD"].apply([0, 0, 1]) - [-.10, -np.sin(tal), np.cos(tal)]) * 6)
        k += [(r["tibiaG"][0] - plie) * 6, min(0, r["tibiaD"][0] - .12) * 30, max(0, r["avantG"][0] + .1) * 9, max(0, r["avantD"][0] + .08) * 9]
        k += [(Q["haut"].apply([0, 1, 0])[1] - np.cos(pen)) * 5, (Q["tete"].apply([0, 0, 1])[1] - regard) * 4]
        if main is not None:
            k += list((P["mainD"] - main) * 30) + list((Q["mainD"].apply([0, 0, 1]) - [.42, .0, .905]) * 9)  # lame à plat, en travers
        k += list((P["mainG"] - (P["brasG"] + [.40, .06, -.26])) * 3)
        k += list((x[2:] - x0[2:]) * .22)
        k += [max(0, .16 - P["jambeG"][1]) * 20]
        return k
    s = least_squares(err, x0); h, z, r = depli(s.x); P, _ = fk(h, z, r)
    print("bassin %.2f" % h, "genou G %d°" % np.degrees(r["tibiaG"][0]), "erreurs cm", *["%.1f" % (100 * np.linalg.norm(P[o] - q)) for o, q in (("piedG", cg), ("piedD", cd), ("mainD", main)) if q is not None])
    return h, z, r


bas = resout(((.15, .10, .24), (-.17, .175, -.66), .95, 2.25, 1.25, (-.26, .115, .50), -.55), .45)
sous = resout(((.15, .10, .24), (-.17, .165, -.64), 1.0, 2.44, 1.38, (-.26, .110, .50), -.70), .40)
leve = resout(((.13, .10, .16), (-.12, .13, -.36), .35, 1.05, .45, None, -.10), .78)
air = (.98, 0, {"jambeG": (-.75, 0, .08), "tibiaG": (.95, 0, 0), "piedG": (.25, 0, 0), "jambeD": (.15, 0, -.08), "tibiaD": (.55, 0, 0), "piedD": (.5, 0, 0), "torse": (.18, 0, 0), "haut": (.12, 0, 0), "brasD": (-.35, 0, -.75), "avantD": (-.5, 0, 0), "brasG": (.15, 0, .95), "avantG": (-.45, 0, 0)})
debout = (1., 0, {"brasD": (0, 0, -.12), "brasG": (0, 0, .12)})


def clip(nom, cles):
    T = np.arange(0, cles[-1][0] + 1e-6, 1 / 30); kt = np.array([k[0] for k in cles]); i = np.clip(np.searchsorted(kt, T, "right") - 1, 0, len(kt) - 2)
    u = (T - kt[i]) / (kt[i + 1] - kt[i]); u = u * u * (3 - 2 * u)
    rot = {}
    for o in CORPS:
        q = R.from_euler("YXZ", [(lambda r: (r[1], r[0], r[2]))(k[1][2].get(o, (0, 0, 0))) for k in cles]).as_quat()
        for m in range(1, len(q)):
            q[m] *= np.sign(q[m] @ q[m - 1]) or 1
        v = q[i] * (1 - u[:, None]) + q[i + 1] * u[:, None]; rot[o] = v / np.linalg.norm(v, axis=1, keepdims=True)
    h = np.array([[0, k[1][0], k[1][1]] for k in cles])
    g.animation(nom, T, rot, {"bassin": h[i] * (1 - u[:, None]) + h[i + 1] * u[:, None]})


clip("chute", [(0, air), (.5, (air[0] + .01, 0, {**air[2], "brasG": (.05, 0, 1.1), "brasD": (-.25, 0, -.9), "jambeG": (-.85, 0, .08)})), (1., air)])
clip("atterrit", [(0, air), (.07, leve), (.16, sous), (.42, bas), (.62, bas), (.95, leve), (1.25, debout)])
s = Path(__file__).parent.parent / "models" / "vaelen.glb"
g.save(s); print(s.name, round(s.stat().st_size / 1e6, 1), "Mo", sum(len(q["f"]) for q in out), "triangles")
