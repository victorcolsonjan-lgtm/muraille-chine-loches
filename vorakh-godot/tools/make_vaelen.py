"""Vaelen (1,80 m sans les cornes) depuis le modèle du jeu Three.js : peau, squelette, marche captée, pose en selle.
node tools/make_vaelen.mjs DOSSIER && python3 tools/make_vaelen.py DOSSIER  ->  models/vaelen.glb"""
import json, struct, sys
import numpy as np
from pathlib import Path
from scipy.spatial.transform import Rotation as R, Slerp
from glb import Glb

D = Path(sys.argv[1])


def lire(n):
    b = (D / (n + ".bin")).read_bytes()
    L = struct.unpack("<I", b[:4])[0]
    return json.loads(b[4:4 + L]), b, 4 + L


H, b, O = lire("vaelen_m")
pos = {}
bones = []
for n, p, x, y, z in H["os"]:
    pos[n] = np.array([x, y, z], float) + (pos[p] if p else 0)
    bones.append((n, p, pos[n]))
g = Glb()
g.skeleton(bones)
# couleur (sRVB linéaire), rugosité, métal
PAL = {0: ([.42, .415, .41], .38, .92), 1: ([.23, .22, .215], .5, .8), 2: ([.066, .036, .022], .66, 0), 3: ([.040, .034, .030], .92, 0), 4: ([.050, .038, .030], .5, .05), 5: ([1, .32, .05], .3, 0), 6: ([.50, .47, .43], .3, .95), 7: ([.085, .012, .010], .9, 0), 8: ([.55, .50, .43], .32, .95)}
mats = {k: g.material("vaelen%d" % k, r, m) for k, (c, r, m) in PAL.items()}
for k, G in enumerate(H["G"]):
    n = G["n"]
    lo, hi = np.array(G["lo"]), np.array(G["hi"])
    arr = lambda t, o, c: np.frombuffer(b, t, n * c, O + o).reshape(n, c)
    p = lo + arr("<u2", G["p"], 3) / 65535 * (hi - lo)
    nr = arr("i1", G["nr"], 4)[:, :3] / 127.0
    nr = nr / (np.linalg.norm(nr, axis=1, keepdims=True) + 1e-9)
    co, si, sw = arr("u1", G["d"], 4), arr("u1", G["si"], 4), arr("u1", G["sw"], 4) / 255.0
    f = np.frombuffer(b, "<u2" if n < 65536 else "<u4", G["f"], O + G["i"]).reshape(-1, 3)
    ao, cr, ma = co[:, 0] / 255, co[:, 1] / 255 - .5, co[:, 2].astype(int)
    fm = np.sort(ma[f], 1)[:, 1]
    prims = []
    for m in np.unique(fm):
        fs = f[fm == m]
        u, inv = np.unique(fs, return_inverse=True)
        c, r, me = PAL.get(int(m), PAL[3])
        t = np.random.default_rng(3).random(len(u))
        ar = np.clip((cr[u] - .04) / .3, 0, 1)[:, None]
        col = np.array(c)[None] * (.30 + .70 * ao[u][:, None]) * (1 + np.clip(cr[u], -.35, 0)[:, None] * 1.6) * (.9 + .2 * t[:, None])
        col = col + ar * (.22 if me > .5 else .03)
        w = sw[u] / np.maximum(sw[u].sum(1, keepdims=True), 1e-6)
        j = si[u]
        q = p[u]
        prims.append(dict(p=q, n=nr[u], c=col, j=j, w=w, f=inv.reshape(-1, 3), m=mats.get(int(m), mats[3])))
    g.mesh("Vaelen" if k == 0 else "Epee", prims, skinned=k == 0)
A, ab, AO = lire("gestes")
OS = A["os"]
Y = np.array([0, 1, 0])


def clip(nom, src):
    q = A["g"][src]
    n = q["n"]
    rot = np.frombuffer(ab, "<i2", n * 56, AO + q["q"]).reshape(n, 14, 4) / 32767.0
    dep = np.frombuffer(ab, "<i2", n * 3, AO + q["p"]).reshape(n, 3) / 16000.0
    rot = np.concatenate([rot, rot[:1]])
    dep = np.concatenate([dep, dep[:1]])
    for i in range(1, n + 1):  # même hémisphère
        s = np.sign(np.sum(rot[i] * rot[i - 1], 1, keepdims=True))
        rot[i] *= np.where(s == 0, 1, s)
    rot /= np.linalg.norm(rot, axis=2, keepdims=True)
    g.animation(nom, np.linspace(0, q["T"], n + 1), {o: rot[:, i] for i, o in enumerate(OS)}, {"bassin": np.stack([dep[:, 0], dep[:, 1], 0 * dep[:, 0]], 1)})


clip("repos", "attente"); clip("marche", "marche"); clip("course", "course")
clipq = lambda x, y=0, z=0: R.from_euler("YXZ", [y, x, z]).as_quat()
# en selle : bassin à sa place d'origine, cuisses ouvertes autour du cheval, mains vers la crinière
t = np.linspace(0, .46, 13)
K = {}
for i, o in enumerate(OS):
    K[o] = []
for s in t / .46 * 2 * np.pi:
    v = np.sin(s)
    r = {"bassin": clipq(-.05 - .05 * v), "torse": clipq(.12 + .05 * v), "haut": clipq(.10 + .03 * v), "tete": clipq(-.10 - .05 * v), "piedD": clipq(.10, 0, .30), "piedG": clipq(.10, 0, -.30)}
    for c, e in (("D", -1), ("G", 1)):
        r["jambe" + c] = clipq(-.95 + .04 * v, e * .42, e * .62)
        r["tibia" + c] = clipq(1.20, 0, -e * .22)
        r["bras" + c] = clipq(-.62 + .06 * v, 0, e * .16)
        r["avant" + c] = clipq(-.95 - .08 * v, -e * .30, 0)
    for o in OS:
        K[o].append(r[o])
g.animation("selle", t, {o: np.array(q) for o, q in K.items()}, {"bassin": np.tile([0, 1., 0], (13, 1))})
out = Path(__file__).parent.parent / "models" / "vaelen.glb"
g.save(out)
print(out, round(out.stat().st_size / 1e6, 1), "Mo")
