"""Gestes d'escalade de Vaelen : « grimpe » (boucle, 0,60 m par cycle) et « hisse » (rétablissement au sommet).
S'ajoute à models/vaelen.glb sans toucher au reste ; relancé, il remplace son propre ajout. À relancer après make_epees.py.
Le mur est à 0,45 m devant le corps (+Z)."""
import json, struct
import numpy as np
from pathlib import Path
from scipy.interpolate import PchipInterpolator, CubicSpline
from scipy.spatial.transform import Rotation as R

ICI = Path(__file__).parent; F = ICI.parent / "models" / "vaelen.glb"
b = F.read_bytes(); n = struct.unpack("<I", b[12:16])[0]
J = json.loads(b[20:20 + n]); B = bytearray(b[28 + n:28 + n + J["buffers"][0]["byteLength"]])
X = J["asset"].setdefault("extras", {}).get("grimpe")
if X:
    B = B[:X["bin"]]
    for k in ("accessors", "bufferViews", "animations"):
        J[k] = J[k][:X[k]]
while len(B) % 4:
    B.append(0)
J["asset"]["extras"]["grimpe"] = {"bin": len(B), **{k: len(J[k]) for k in ("accessors", "bufferViews", "animations")}}
# mêmes os et même cinématique inverse que les postures d'épée
s = (ICI / "make_epees.py").read_text()
exec(s[s.index("def ajoute("):s.index("# ------------------------------------------------ épée longue")])
exec(s[s.index("BASSIN = "):s.index("BASE = dict(")])
OS = ["bassin", "torse", "haut", "tete"] + [o + c for c in "DG" for o in ("jambe", "tibia", "pied", "bras", "avant", "main")]


def corps(k):
    out = {}; P = np.array([k["bx"], k["h"], k["bz"]]); Q = tour(k["by"], k["bp"], k["br"]); out["bassin"] = Q; err = []
    for c in "DG":
        x, y, z, leve = k["pied" + c]; lacet = -14. if c == "D" else 14.
        r, f, e = membre(P + Q.apply(HA[c]), np.array([x, y, z]), CU, TI, np.array([-.75 if c == "D" else .75, .35, .9]), 1)
        out["jambe" + c] = Q.inv() * r; out["tibia" + c] = R.from_euler("x", f); r2 = r * out["tibia" + c]
        out["pied" + c] = r2.inv() * tour(lacet, leve); err.append(e)
    a = tour(k["ty"] * .5, k["tp"] * .5, k["tr"] * .5); out["torse"] = a; out["haut"] = a
    QT = Q * a; U = P + Q.apply(TORSE) + QT.apply(HAUT); QU = QT * a
    out["tete"] = QU.inv() * tour(k["ry"], k["rp"])
    for c, sx in (("D", 1.), ("G", -1.)):
        d, e, _ = bras(c, U + QU.apply(EP[c]), QU, np.array(k["m" + c]), (sx, 0, .15), None, QU.apply([-.7 * sx, -.7, -.3])); out.update(d); err.append(e)
    return out, P, err


def clip(nom, cles, boucle=False):
    T = np.arange(0, cles[-1][0] + 1e-6, 1 / 30); kt = np.array([c[0] for c in cles]); val = {}
    for q in cles[0][1]:
        v = np.array([np.atleast_1d(c[1][q]) for c in cles], float)
        val[q] = (CubicSpline(kt, v, axis=0, bc_type="periodic") if boucle else PchipInterpolator(kt, v, axis=0))(T)
    rot = {o: [] for o in OS}; dep = []; pire = 0.
    for i in range(len(T)):
        r, P, e = corps({q: (v[i] if v.shape[1] > 1 else float(v[i, 0])) for q, v in val.items()}); pire = max(pire, *e); dep.append(P)
        for o in OS:
            w = r[o].as_quat(); rot[o].append(w * (np.sign(w @ rot[o][-1]) or 1) if rot[o] else w)
    if boucle: assert np.allclose(dep[0], dep[-1])
    print(nom, "%.2f s, allonge manquante %.1f cm" % (T[-1], pire * 100))
    t = ajoute(T.astype("float32")[:, None], "SCALAR", mm=True); ids = {x["name"]: i for i, x in enumerate(J["nodes"])}
    an = {"name": nom, "samplers": [], "channels": []}
    for o, v, ch, g in [(o, rot[o], "rotation", "VEC4") for o in OS] + [("bassin", dep, "translation", "VEC3")]:
        an["samplers"].append({"input": t, "output": ajoute(np.array(v).astype("float32"), g), "interpolation": "LINEAR"})
        an["channels"].append({"sampler": len(an["samplers"]) - 1, "target": {"node": ids[o], "path": ch}})
    J["animations"].append(an)


MUR = .40
B0 = dict(bx=0., h=.90, bz=-.02, by=0., bp=4., br=0., ty=0., tp=-2., tr=0., ry=0., rp=-24.)


def tient(p):
    """Membre d'appui pendant la moitié du cycle (il descend avec le mur), puis repris plus haut. Rend (hauteur 0..1, décollement)."""
    p %= 1.
    if p < .62:
        return 1. - p / .62, 0.
    u = (p - .62) / .38
    return .5 - .5 * np.cos(np.pi * u), np.sin(np.pi * u)


cles = []
for i in range(13):
    p = i / 12; q = dict(B0); s_ = np.sin(2 * np.pi * (p - .06))
    for c, dec, sx in (("D", 0., -1.), ("G", .5, 1.)):
        y, l = tient(p + dec); q["m" + c] = (sx * .25, 1.50 + .37 * y, MUR - .09 * l)
        y, l = tient(p + dec + .5); q["pied" + c] = (sx * .17, .14 + .37 * y, MUR - .15 - .12 * l, -8. + 16. * l)
    q.update(bx=.035 * s_, br=4. * s_, tr=-7. * s_, ty=9. * s_, ry=-7. * s_, h=.90 + .02 * np.cos(4 * np.pi * p))
    cles.append((p * 1.2, q))
cles[-1] = (1.2, cles[0][1])  # la boucle se referme
clip("grimpe", cles, True)
D = cles[0][1]
clip("hisse", [(0., D),
    (.16, {**D, "h": .98, "bz": .04, "tp": 24., "rp": 6., "br": 0., "tr": 0., "ty": 0., "bx": 0., "mD": (-.24, 1.18, .42), "mG": (.24, 1.18, .42), "piedD": (-.16, .42, .22, 4.), "piedG": (.15, .16, .10, 26.)}),
    (.32, {**D, "h": .78, "bz": .02, "tp": 44., "rp": 12., "br": 0., "tr": 0., "ty": -8., "bx": 0., "mD": (-.25, .74, .42), "mG": (.26, .70, .42), "piedD": (-.16, .12, .22, 0.), "piedG": (.15, .22, -.26, 42.)}),
    (.60, {**D, "h": .95, "bz": 0., "bp": 0., "tp": 6., "rp": 2., "br": 0., "tr": 0., "ty": 0., "bx": 0., "ry": 0., "mD": (-.36, .92, .10), "mG": (.36, .92, .10), "piedD": (-.13, .10, .06, 0.), "piedG": (.13, .10, -.06, 0.)})])
while len(B) % 4:
    B.append(0)
J["buffers"][0]["byteLength"] = len(B)
s = json.dumps(J, separators=(",", ":")).encode(); s += b" " * (-len(s) % 4)
F.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(s) + len(B)) + struct.pack("<II", len(s), 0x4E4F534A) + s + struct.pack("<II", len(B), 0x004E4942) + bytes(B))
