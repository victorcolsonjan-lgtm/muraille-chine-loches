"""Postures d'épée de Vaelen : une main (épée longue) et deux mains (espadon).
Lit models/vaelen.glb, y ajoute l'épée longue et les gestes, puis le réécrit. Peut être relancé : il remplace son propre ajout.
Chaque image est résolue par cinématique inverse : pieds plantés, lame droite dans le canal du poing, les deux mains sur la même poignée.
Repère : +Z devant, -X à droite, sol à 0."""
import json, struct, sys
import numpy as np
from pathlib import Path
from scipy.interpolate import PchipInterpolator
from scipy.spatial.transform import Rotation as R

F = Path(__file__).parent.parent / "models" / "vaelen.glb"
b = F.read_bytes(); n = struct.unpack("<I", b[12:16])[0]
J = json.loads(b[20:20 + n]); B = bytearray(b[28 + n:28 + n + J["buffers"][0]["byteLength"]])
X = J["asset"].get("extras")
if X:  # retire l'ajout précédent
    B = B[:X["bin"]]
    for k in ("accessors", "bufferViews", "meshes", "animations", "nodes"):
        J[k] = J[k][:X[k]]
    J["nodes"][0]["children"] = J["nodes"][0]["children"][:X["enfants"]]
while len(B) % 4:
    B.append(0)
J["asset"]["extras"] = {"bin": len(B), "enfants": len(J["nodes"][0]["children"]), **{k: len(J[k]) for k in ("accessors", "bufferViews", "meshes", "animations", "nodes")}}
CT = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}; NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def lire(i):
    a = J["accessors"][i]; v = J["bufferViews"][a["bufferView"]]; c = NC[a["type"]]
    return np.frombuffer(bytes(B), CT[a["componentType"]], a["count"] * c, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(a["count"], c)


def ajoute(a, genre, cible=None, mm=False, modele=None):
    a = np.ascontiguousarray(a)
    while len(B) % 4:
        B.append(0)
    v = {"buffer": 0, "byteOffset": len(B), "byteLength": a.nbytes}
    if cible:
        v["target"] = cible
    B.extend(a.tobytes()); J["bufferViews"].append(v)
    o = {"bufferView": len(J["bufferViews"]) - 1, "componentType": 5126, "count": len(a), "type": genre}
    if mm:
        o["min"] = np.atleast_1d(a.min(0)).tolist(); o["max"] = np.atleast_1d(a.max(0)).tolist()
    J["accessors"].append(o)
    return len(J["accessors"]) - 1


# ------------------------------------------------ épée longue, tirée de l'espadon : même forge, autres proportions
Z0 = [-.367, -.284, .068, .221, 1.489]
Z1 = [-.165, -.095, .068, .200, 1.010]
esp = next(m for m in J["meshes"] if m["name"] == "Epee")
prims = []
for p in esp["primitives"]:
    at = dict(p["attributes"]); q = lire(at["POSITION"]).copy(); nr = lire(at["NORMAL"]).copy()
    z = q[:, 2].copy(); pente = np.interp(z, Z0, [.85, .54, .85, .75, .64])
    q[:, 2] = np.interp(z, Z0, Z1)
    larg = np.where(z > .2, .84, np.where(z > .07, .66, 1.))
    q[:, 0] *= larg
    nr[:, 2] /= pente; nr[:, 0] /= larg; nr /= np.linalg.norm(nr, axis=1, keepdims=True) + 1e-9
    at["POSITION"] = ajoute(q.astype("float32"), "VEC3", 34962, True); at["NORMAL"] = ajoute(nr.astype("float32"), "VEC3", 34962)
    prims.append({**p, "attributes": at})
J["meshes"].append({"name": "EpeeLongue", "primitives": prims})
J["nodes"].append({"name": "EpeeLongue", "mesh": len(J["meshes"]) - 1}); J["nodes"][0]["children"].append(len(J["nodes"]) - 1)

# ------------------------------------------------ squelette
BASSIN = np.array([0, 1., 0]); TORSE = np.array([0, .08, 0]); HAUT = np.array([0, .25, 0])
EP = {"D": np.array([-.23, .285, -.005]), "G": np.array([.23, .285, -.005])}
HA = {"D": np.array([-.1, -.06, 0]), "G": np.array([.1, -.06, 0])}
BR, AV, CU, TI = .30, .265, .44, .40
CANAL = np.array([0, -.07, .02])  # centre de la poignée dans le repère de la main ; la lame suit +Z, la tranche -Y
GAUCHE = -.17  # place de la main gauche le long de l'espadon
N = lambda v: np.asarray(v, float) / (np.linalg.norm(v) + 1e-12)
mat = lambda x, y, z: R.from_matrix(np.stack([x, y, z], 1))
tour = lambda y, p=0., r=0.: R.from_euler("YXZ", [y, p, r], degrees=True)


def membre(S, C, l1, l2, pole, sens):
    """Deux os de S à C. Rend (rotation du premier, flexion, erreur). sens : +1 genou (plie vers l'arrière), -1 coude."""
    d = C - S; L = np.linalg.norm(d); e = max(0., L - (l1 + l2) * .9995); L = min(L, (l1 + l2) * .9995); u = N(d)
    a = np.arccos(np.clip((l1 * l1 + L * L - l2 * l2) / (2 * l1 * L), -1, 1))
    fl = np.pi - np.arccos(np.clip((l1 * l1 + l2 * l2 - L * L) / (2 * l1 * l2), -1, 1))
    p = N(pole - u * (pole @ u))
    haut = u * np.cos(a) + p * np.sin(a)  # direction du premier os
    x = N(np.cross(u, p)) * -sens  # charnière : une flexion positive autour de X ramène le second os
    x = N(x - haut * (x @ haut)); y = -haut
    return mat(x, y, np.cross(x, y)), fl * sens, e


def bras(c, S, Q, G, lame, tranche, pole):
    """Bras c depuis l'épaule S : poing refermé sur le point G, pouce le long de lame."""
    lame = N(lame); av = N(G - S)
    for _ in range(8):
        t = N(av - lame * (av @ lame)); poids = np.linalg.norm(tranche) if tranche is not None else 0.
        if poids > 0:  # lame à deux tranchants : celui que le poignet présente sans se tordre
            e_ = tranche * (1 if tranche @ t >= 0 else -1); t = N(t * (1 - min(1., poids)) + e_)
        t = N(t - lame * (t @ lame)); y = -t; x = np.cross(y, lame)
        H = mat(x, y, lame); W = G - H.apply(CANAL)
        r1, f, e = membre(S, W, BR, AV, pole, -1)
        r2 = r1 * R.from_euler("x", f); av = r2.apply([0, -1., 0])
    rel = r2.inv() * H  # la torsion passe dans l'avant-bras, le reste au poignet
    q = rel.as_quat(); tw = 2 * np.arctan2(q[1], q[3]); tw = (tw + np.pi) % (2 * np.pi) - np.pi
    vrille = R.from_euler("y", tw * .7)
    poignet = np.degrees((R.from_euler("y", tw).inv() * rel).magnitude())
    return {"bras" + c: Q.inv() * r1, "avant" + c: R.from_euler("x", f) * vrille, "main" + c: vrille.inv() * rel}, e, poignet


def pose(k):
    """k : valeurs interpolées d'une image. Rend rotations locales, bassin, mesures."""
    out = {}; P = np.array([k["bx"], k["h"], k["bz"]]); Q = tour(k["by"], k["bp"])
    out["bassin"] = Q
    err = []
    for c in "DG":
        x, y, z, lacet, leve = k["pied" + c]
        r, f, e = membre(P + Q.apply(HA[c]), np.array([x, y, z]), CU, TI, tour(lacet).apply([0, 0, 1.]) + [0, .15, 0], 1)
        out["jambe" + c] = Q.inv() * r; out["tibia" + c] = R.from_euler("x", f); r2 = r * out["tibia" + c]
        out["pied" + c] = r2.inv() * tour(lacet, leve); err.append(e)
    a = tour(k["ty"] * .5, k["tp"] * .5, k["tr"] * .5); out["torse"] = a; out["haut"] = a
    T = P + Q.apply(TORSE); QT = Q * a; U = T + QT.apply(HAUT); QU = QT * a
    regard = tour(k["ry"], k["rp"]); out["tete"] = QU.inv() * regard
    d, e, w = bras("D", U + QU.apply(EP["D"]), QU, k["g"], k["l"], k["e"], QU.apply(k["cd"]))
    out.update(d); err.append(e); wr = [w]
    if k["deux"] > .5:
        G = k["g"] + N(k["l"]) * GAUCHE
        d, e, w = bras("G", U + QU.apply(EP["G"]), QU, G, k["l"], None, QU.apply(k["cg"])); wr.append(w)
    else:
        d, e, _ = bras("G", U + QU.apply(EP["G"]), QU, U * [1, 0, 1] + k["m"], QU.apply(N([-.5, .5, .7])), None, QU.apply(k["cg"]))
    out.update(d); err.append(e)
    return out, P, err, wr


BASE = dict(bx=0., h=.93, bz=0., by=0., bp=0., ty=0., tp=6., tr=0., ry=0., rp=4., e=(0, 0, 0), cd=(-.75, -.75, -.35), cg=(.75, -.75, -.35), m=(.34, 1.16, .30), deux=0.)
D1 = (-.14, .10, .24, -6., 0.); G1 = (.16, .10, -.24, 42., 0.)  # une main : pied droit devant
D2 = (-.18, .10, -.26, -46., 0.); G2 = (.15, .10, .25, 6., 0.)  # deux mains : pied gauche devant


def k1(t, g, l, **q):
    return t, {**BASE, "piedD": D1, "piedG": G1, "by": 8., "ty": 14., "g": g, "l": N(l), **q}


def k2(t, g, l, **q):
    return t, {**BASE, "piedD": D2, "piedG": G2, "h": .91, "by": -14., "ty": -4., "tp": 8., "deux": 1., "g": g, "l": N(l), "cd": (-.8, -.7, -.1), "cg": (.8, -.7, .0), **q}


OS = ["bassin", "torse", "haut", "tete"] + [o + c for c in "DG" for o in ("jambe", "tibia", "pied", "bras", "avant", "main")]


def au_sol(r, P):
    """Point le plus bas du corps : tête casquée, épaules, coudes, bassin, genoux, pieds."""
    Q = r["bassin"]; bas = [P[1] - .17]; p = P + Q.apply(TORSE); q = Q * r["torse"]; p = p + q.apply(HAUT); q = q * r["haut"]
    t = p + q.apply([0, .36, .01]); bas.append((t + (q * r["tete"]).apply([0, .12, 0]))[1] - .17); bas.append((p + q.apply([0, .2, -.12]))[1] - .10)
    for c in "DG":
        e = p + q.apply(EP[c]); bas.append(e[1] - .13); bas.append((e + (q * r["bras" + c]).apply([0, -BR, 0]))[1] - .07)
        h = P + Q.apply(HA[c]); j = Q * r["jambe" + c]; h = h + j.apply([0, -CU, 0]); bas.append(h[1] - .08)
        j = j * r["tibia" + c]; h = h + j.apply([0, -TI, 0]); bas.append(h[1] - .10); bas.append((h + (j * r["pied" + c]).apply([0, -.08, .14]))[1] - .02)
    return min(bas)


def clip(nom, cles, frappe=None, tour_=None, pose_sol=None):
    """tour_(t) : rotation rigide de tout le corps autour du bassin. pose_sol(t) : part (0..1) de l'appui recalé au sol."""
    T = np.arange(0, cles[-1][0] + 1e-6, 1 / 60); kt = np.array([c[0] for c in cles])
    val = {}
    for q in cles[0][1]:
        v = np.array([np.atleast_1d(c[1][q]) for c in cles], float)
        val[q] = PchipInterpolator(kt, v, axis=0)(T)
    rot = {o: [] for o in OS}; dep = []; err = 0; poi = 0; oe = op = ''; pointe = []; tr = []
    for i in range(len(T)):
        k = {q: (v[i] if v.shape[1] > 1 else float(v[i, 0])) for q, v in val.items()}
        r, P, e_, w = pose(k); e = max(e_); but = np.array(k["g"], float)
        if tour_:
            G = tour_(T[i]); c0 = np.array([0, P[1], 0]); r["bassin"] = G * r["bassin"]; P = c0 + G.apply(P - c0); but = c0 + G.apply(but - c0)
        if pose_sol:
            dy = -au_sol(r, P) * pose_sol(T[i]); P = P + [0, dy, 0]; but = but + [0, dy, 0]
        if e > err: err = e; oe = "%.2f s %s" % (T[i], ("jambe D", "jambe G", "bras D", "bras G")[int(np.argmax(e_))])
        if max(w) > poi: poi = max(w); op = "%.2f s %s" % (T[i], "DG"[int(np.argmax(w))])
        for o in OS:
            rot[o].append(r[o].as_quat())
        dep.append(P)
        # contrôle : on remonte la chaîne depuis les rotations écrites
        Q = r["bassin"]; p = P + Q.apply(TORSE); Q = Q * r["torse"]; p = p + Q.apply(HAUT); Q = Q * r["haut"]
        S = p + Q.apply(EP["D"]); q = Q * r["brasD"]; S = S + q.apply([0, -BR, 0]); q = q * r["avantD"]; S = S + q.apply([0, -AV, 0]); q = q * r["mainD"]
        g = S + q.apply(CANAL); pointe.append(g + q.apply([0, 0, 1.4 if k["deux"] > .5 else .92])); tr.append(q.apply([0, -1., 0]))
        assert np.linalg.norm(g - but) < .002 + e, (nom, T[i], np.linalg.norm(g - but))
    pointe = np.array(pointe); bas = pointe[:, 1].min(); mot = "%-11s %.2f s  allonge manquante %.1f cm (%s)  poignet %d° (%s)  pointe au plus bas %.2f m" % (nom, T[-1], err * 100, oe, poi, op, bas)
    if frappe:
        i = int(frappe * 60); v = pointe[i + 1] - pointe[i - 1]; mot += "  vitesse %.0f m/s  tranche/coupe %d°" % (np.linalg.norm(v) * 30, np.degrees(np.arccos(min(1, abs(N(v) @ tr[i])))))
    print(mot)
    for o in OS:
        a = np.array(rot[o])
        for i in range(1, len(a)):
            a[i] *= np.sign(a[i] @ a[i - 1]) or 1
        rot[o] = a
    t = ajoute(T.astype("float32")[:, None], "SCALAR", mm=True); ids = {x["name"]: i for i, x in enumerate(J["nodes"])}
    an = {"name": nom, "samplers": [], "channels": []}
    for o, v, ch, g in [(o, rot[o], "rotation", "VEC4") for o in OS] + [("bassin", np.array(dep), "translation", "VEC3")]:
        an["samplers"].append({"input": t, "output": ajoute(v.astype("float32"), g), "interpolation": "LINEAR"})
        an["channels"].append({"sampler": len(an["samplers"]) - 1, "target": {"node": ids[o], "path": ch}})
    J["animations"].append(an)


def pas(p, dz=0., dy=0., leve=0.):
    return (p[0], p[1] + dy, p[2] + dz, p[3], leve)


# ------------------------------------------------ une main : épée longue, main gauche libre
g1 = ((-.27, 1.12, .40), (.10, .52, .85))
A = lambda t, **q: k1(t, **{'g': g1[0], 'l': g1[1], **q})
clip("garde1", [A(0), A(1., h=.918, tp=7.5, g=(-.27, 1.105, .40), m=(.34, 1.145, .31)), A(2.)])
clip("pare1", [k1(t, (-.20, 1.30 + d, .44), (.62, .74, .24), h=.89 + d, tp=9., m=(.26, 1.30, .36), bz=-.02) for t, d in ((0, 0), (.8, -.01), (1.6, 0))])
clip("taille", [A(0),
    k1(.17, (-.40, 1.50, .02), (-.38, .80, -.46), by=-8., ty=-34., bz=-.05, h=.94, tr=-3., m=(.22, 1.28, .42), piedD=pas(D1, .03, .05, -8)),
    k1(.34, (-.06, 1.24, .56), (.02, .12, .99), e=(.72, -.69, 0), by=10., ty=22., bz=.07, h=.90, tp=11., m=(.40, 1.12, .14), piedD=pas(D1, .10)),
    k1(.46, (.20, .98, .42), (.80, -.22, .55), by=16., ty=42., bz=.08, h=.89, tp=13., m=(.46, 1.05, -.04), piedD=pas(D1, .10)),
    k1(.60, (.20, .96, .40), (.82, -.20, .53), by=15., ty=40., bz=.07, h=.895, tp=12., m=(.46, 1.06, -.02), piedD=pas(D1, .10)),
    k1(.80, (-.10, 1.05, .45), (.40, .35, .85), by=10., ty=22., bz=.03, h=.92, piedD=pas(D1, .05, .03)), A(1.)], .34)
clip("revers", [A(0),
    k1(.18, (.16, 1.34, .34), (.70, .55, -.45), by=14., ty=46., bz=-.03, h=.92, m=(.40, 1.10, .02), cd=(-.5, -.5, .4), piedD=pas(D1, .03, .05, -8)),
    k1(.35, (-.12, 1.22, .56), (.0, .06, 1.), e=(-.88, -.47, 0), by=8., ty=10., bz=.07, h=.90, tp=10., m=(.38, 1.12, .20), piedD=pas(D1, .10)),
    k1(.48, (-.46, 1.12, .34), (-.86, -.05, .50), by=-4., ty=-22., bz=.07, h=.895, tp=9., m=(.26, 1.20, .38), piedD=pas(D1, .10)),
    k1(.62, (-.46, 1.11, .32), (-.86, -.03, .50), by=-4., ty=-20., bz=.06, h=.90, m=(.27, 1.19, .37), piedD=pas(D1, .10)),
    k1(.82, (-.36, 1.12, .40), (-.30, .32, .90), by=4., ty=4., bz=.03, h=.92, piedD=pas(D1, .05, .03)), A(1.)], .35)
estoc = lambda t0, t1, h: [A(0),
    k1(t0, (-.34, 1.08, .06), (.10, .14, .98), by=-14., ty=-28., bz=-.08, h=.90, m=(.20, 1.24, .46), piedD=pas(D1, .04, .06, -10)),
    k1(t1, (-.05, 1.08, .66), (.02, .10, 1.), by=16., ty=34., bz=.16, h=h, tp=12., m=(.44, 1.10, -.22), piedD=pas(D1, .26), piedG=pas(G1, 0, .03, 22)),
    k1(t1 + .14, (-.05, 1.08, .66), (.02, .10, 1.), by=16., ty=34., bz=.16, h=h, tp=12., m=(.44, 1.10, -.22), piedD=pas(D1, .26), piedG=pas(G1, 0, .03, 22)),
    k1(t1 + .36, (-.20, 1.18, .46), (.08, .30, .95), by=10., ty=18., bz=.06, h=.90, piedD=pas(D1, .12, .04)), A(t1 + .60)]
clip("estoc", estoc(.18, .36, .84)); clip("estoc_long", estoc(.42, .62, .78))

# ------------------------------------------------ deux mains : espadon, les deux gantelets sur la poignée
g2 = ((-.06, 1.15, .37), (.06, .80, .60))
C = lambda t, **q: k2(t, **{'g': g2[0], 'l': g2[1], **q})
clip("garde2", [C(0), C(1.1, h=.897, tp=9.5, g=(-.06, 1.132, .37)), C(2.2)])
clip("pare2", [k2(t, (-.02, 1.27 + d, .40), (-.52, .82, .22), h=.85 + d, tp=6., by=-6., ty=0., bz=-.03) for t, d in ((0, 0), (.9, -.012), (1.8, 0))])
clip("fauche", [C(0),
    k2(.34, (-.32, 1.22, .20), (-.86, .22, -.46), by=-28., ty=-46., bz=-.07, h=.91, tp=7., piedG=pas(G2, .03, .05, -8)),
    k2(.54, (-.02, 1.16, .52), (.0, .02, 1.), e=(1, -.04, 0), by=2., ty=6., bz=.08, h=.875, tp=12., piedG=pas(G2, .14)),
    k2(.70, (.26, 1.14, .34), (.93, .04, .36), by=22., ty=44., bz=.09, h=.87, tp=11., piedG=pas(G2, .14), piedD=pas(D2, 0, .03, 20)),
    k2(.90, (.26, 1.15, .32), (.94, .08, .33), by=22., ty=44., bz=.08, h=.875, tp=10., piedG=pas(G2, .14), piedD=pas(D2, 0, .03, 20)),
    k2(1.16, (.04, 1.17, .42), (.55, .58, .60), by=2., ty=16., bz=.03, h=.90, piedG=pas(G2, .07, .03)), C(1.42)], .54)
clip("fauche2", [C(0),
    k2(.15, (-.02, 1.28, .33), (.20, .97, -.12), by=-8., ty=-2., bz=-.02, piedG=pas(G2, .01, .02, -4)),
    k2(.32, (.08, 1.34, .27), (.50, .66, -.56), by=6., ty=6., bz=-.05, h=.91, tp=7., piedG=pas(G2, .03, .05, -8)),
    k2(.52, (-.02, 1.16, .48), (.0, .04, 1.), e=(-1, -.04, 0), by=2., ty=4., bz=.08, h=.875, tp=12., piedG=pas(G2, .14)),
    k2(.68, (-.34, 1.14, .32), (-.92, .04, .39), by=-18., ty=-36., bz=.09, h=.87, tp=11., piedG=pas(G2, .14)),
    k2(.86, (-.34, 1.15, .30), (-.93, .07, .36), by=-18., ty=-36., bz=.08, h=.875, tp=10., piedG=pas(G2, .14)),
    k2(1.12, (-.24, 1.17, .38), (-.42, .66, .62), by=-14., ty=-16., bz=.03, h=.90, piedG=pas(G2, .07, .03)), C(1.38)], .52)
clip("fendoir", [C(0),
    k2(.26, (-.14, 1.52, .34), (.02, .97, -.05), by=-14., ty=-8., bz=-.06, h=.93, tp=0.),
    k2(.46, (-.10, 1.80, .24), (.02, .60, -.80), by=-12., ty=-6., bz=-.09, h=.95, tp=-10., rp=0., cd=(-.8, .1, .3), cg=(.8, .1, .3), piedG=pas(G2, .05, .08, -12)),
    k2(.56, (-.07, 1.72, .40), (.0, .93, .36), by=-6., ty=-2., bz=.02, h=.92, tp=2., cd=(-.8, -.2, .2), cg=(.8, -.2, .2), piedG=pas(G2, .16, .05, -6)),
    k2(.66, (-.03, 1.24, .56), (.0, .34, .94), e=(0, -.94, .34), cd=(-.95, .25, .1), cg=(.95, .25, .1), by=0., ty=2., bz=.12, h=.86, tp=18., piedG=pas(G2, .22)),
    k2(.76, (.0, .84, .52), (.0, -.38, .92), e=(0, -.92, -.38), cd=(-.95, .25, .1), cg=(.95, .25, .1), by=2., ty=4., bz=.13, h=.75, tp=34., rp=10., piedG=pas(G2, .22), piedD=pas(D2, 0, .04, 24)),
    k2(1.04, (.0, .845, .515), (.0, -.375, .92), cd=(-.95, .25, .1), cg=(.95, .25, .1), by=2., ty=4., bz=.12, h=.755, tp=33., rp=10., piedG=pas(G2, .22), piedD=pas(D2, 0, .04, 24)),
    k2(1.32, (-.06, 1.08, .44), (.05, .30, .95), by=-6., ty=0., bz=.06, h=.87, tp=14., piedG=pas(G2, .10, .04)), C(1.62)], .66)
# ------------------------------------------------ esquives : le corps seul ; les bras gardent la posture en cours (SwordHold.carry)
lisse = lambda t, a, b: (lambda x: x * x * (3 - 2 * x))(min(1., max(0., (t - a) / (b - a))))


def cote(nom, s_):
    """Pas chassé, s_ = +1 vers la gauche (+X). Le pied du côté du mouvement part, l'autre rejoint."""
    m_, a_ = ("piedG", "piedD") if s_ > 0 else ("piedD", "piedG"); M = G1 if s_ > 0 else D1; Z = D1 if s_ > 0 else G1
    f = lambda p, dx, dy, lv=0.: (p[0] + s_ * dx, p[1] + dy, p[2], p[3], lv)
    clip(nom, [A(0), A(.07, h=.82, bx=-s_ * .05, tr=s_ * 6., tp=13., **{m_: f(M, .06, .05, -6)}),
        A(.16, h=.84, bx=s_ * .07, tr=s_ * 13., tp=12., **{m_: f(M, .22, .09, -4), a_: f(Z, -.12, .03, 24)}),
        A(.27, h=.80, bx=s_ * .06, tr=-s_ * 9., tp=14., **{m_: f(M, .14, 0), a_: f(Z, -.04, .07, 16)}),
        A(.38, h=.88, tr=-s_ * 3., tp=9.), A(.46)])


cote("esq_g", 1); cote("esq_d", -1)
clip("esq_ar", [A(0), A(.07, h=.80, bz=-.03, tp=20., piedD=pas(D1, 0, 0, 0), piedG=pas(G1, -.04, .03, 10)),
    A(.18, h=.86, bz=-.10, tp=-4., rp=10., piedD=pas(D1, .06, .12, -22), piedG=pas(G1, -.06, .08, 14)),
    A(.29, h=.79, bz=-.08, tp=20., rp=2., piedD=pas(D1, .02, .02, -8), piedG=pas(G1, -.06, 0, 0)), A(.41, h=.89, tp=10.), A(.50)])
clip("esq_av", [A(0), A(.06, h=.80, bz=-.02, tp=22.),
    A(.17, h=.78, bz=.12, by=16., ty=22., tp=34., rp=-2., piedD=pas(D1, .20, .10, -14), piedG=pas(G1, -.14, .06, 38)),
    A(.28, h=.78, bz=.12, by=12., ty=18., tp=26., piedD=pas(D1, .18), piedG=pas(G1, -.06, .07, 26)), A(.40, h=.88, bz=.03, tp=12.), A(.48)])
# esquive parfaite : le corps s'efface de profil sous la lame, puis se redresse chargé
clip("parfaite", [A(0), A(.08, h=.74, bx=.05, by=34., ty=30., tp=26., tr=10., rp=-4., g=(-.14, .98, .46), l=N((.28, .42, .86)), piedG=pas(G1, -.12, .05, 14)),
    A(.22, h=.68, bx=.06, by=44., ty=34., tp=34., tr=14., ry=-6., rp=-8., g=(-.10, .90, .50), l=N((.34, .36, .87)), piedG=pas(G1, -.16, 0, 8)),
    A(.38, h=.72, bx=.03, by=30., ty=28., tp=28., tr=6., rp=-4., g=(-.12, .94, .48), l=N((.30, .40, .87)), piedG=pas(G1, -.14, 0, 8)), A(.52, h=.88, by=12., ty=16., tp=12.), A(.60)])
# roulade avant : épée couchée en travers, elle tourne dans son axe et ne touche jamais le sol
BOULE = dict(h=.52, bp=24., tp=100., rp=96., by=0., ty=0., g=(-.38, .60, .34), l=N((-1, .03, .02)), m=(.20, .46, .02), piedD=(-.13, .24, .16, -4., 24.), piedG=(.13, .24, .16, 4., 24.), cd=(-.8, .1, -.5), cg=(.8, -.2, -.3))
AMORCE = dict(h=.70, bz=.10, bp=12., tp=60., rp=30., g=(-.40, .86, .38), l=N((-1, .10, .10)), m=(.24, .76, .34), piedD=pas(D1, .02), piedG=pas(G1, 0, .03, 26))
clip("roulade", [A(0), A(.10, **AMORCE), A(.20, **BOULE), A(.43, **BOULE),
    A(.55, h=.60, bz=.05, bp=14., tp=50., rp=18., g=(-.40, .80, .34), l=N((-.95, .25, .2)), m=(.26, .80, .36), piedD=pas(D1, .10), piedG=pas(G1, .06, .04, 30)), A(.72)],
    tour_=lambda t: R.from_euler("x", 360. * lisse(t, .07, .53) if t < .53 else 0., degrees=True),
    pose_sol=lambda t: lisse(t, .02, .16) * (1 - lisse(t, .50, .66)))
# demi-tour : il freine sur les talons, bascule et repart
clip("demitour", [A(0), A(.10, h=.78, bz=-.08, tp=-6., rp=8., piedD=pas(D1, .16, .02, -16), piedG=pas(G1, .20, .03, -6)),
    A(.24, h=.74, bz=.0, tp=26., by=20., piedD=pas(D1, -.10, .05, 10), piedG=pas(G1, 0, 0, 6)), A(.40, h=.86, bz=.10, tp=24., by=10., piedD=pas(D1, .12, .04, -6), piedG=pas(G1, -.06, .04, 30)), A(.50, h=.91, tp=12.)])

# ------------------------------------------------ attaques contextuelles, dans chaque posture
LEVE = dict(g=(-.10, 1.79, .24), l=N((.02, .60, -.80)), cd=(-.8, .1, .3), cg=(.8, .1, .3))
FEND = dict(g=(-.03, 1.24, .56), l=N((0, .34, .94)), cd=(-.95, .25, .1), cg=(.95, .25, .1))
BAS_ = dict(g=(0, .86, .52), l=N((0, -.36, .93)), cd=(-.95, .25, .1), cg=(.95, .25, .1))
for n_ in "12":
    K = A if n_ == "1" else C; v_, r_ = ("piedD", "piedG") if n_ == "1" else ("piedG", "piedD"); V, W = (D1, G1) if n_ == "1" else (G2, D2)
    av = lambda dz, dy=0., lv=0.: {v_: pas(V, dz, dy, lv)}
    ar = lambda dz, dy=0., lv=0.: {r_: pas(W, dz, dy, lv)}
    q_ = 1. if n_ == "1" else 1.12  # l'espadon est plus lent
    libre = lambda x, y, z: {"m": (x, y, z)}
    # chargé : armé très bas en arrière, tenu, il tremble sous l'effort
    CH = dict(g=(-.34, 1.10, .10), l=N((-.62, -.10, -.78)), by=-30., ty=-46., bz=-.12, h=.80, tp=14., **libre(.10, 1.24, .46), **av(.08), **ar(-.06))
    clip("charge" + n_, [K(0), K(.34, **CH)] + [K(.34 + .06 * i, **{**CH, "h": .80 + (.006 if i % 2 else -.004), "ty": -46. - i * .25, "g": (-.34, 1.10 + (.004 if i % 2 else -.004), .10)}) for i in range(1, 22)])
    clip("brise" + n_, [K(0, **CH), K(.11 * q_, g=(-.24, 1.60, .28), l=N((-.12, .90, -.42)), by=-12., ty=-18., bz=.0, h=.92, tp=2., cd=(-.8, -.1, .2), cg=(.8, -.1, .2), **av(.18, .10, -10)),
        K(.22 * q_, **FEND, e=(0, -.94, .34), by=2., ty=4., bz=.15, h=.84, tp=20., **av(.30)), K(.31 * q_, **BAS_, by=4., ty=6., bz=.16, h=.72, tp=36., rp=10., **av(.30), **ar(.04, .04, 26)),
        K(.66 * q_, **BAS_, by=4., ty=6., bz=.16, h=.725, tp=35., rp=10., **av(.30), **ar(.04, .04, 26)), K(.94 * q_, g=(-.10, 1.08, .44), l=N((.05, .32, .94)), bz=.07, h=.87, tp=14., **av(.13, .04)), K(1.20 * q_)], .22 * q_)
    # élan : il plonge en avant et tranche en remontant l'épaule
    clip("elan" + n_, [K(0), K(.18 * q_, g=(-.33, 1.23, .20), l=N((-.88, .22, -.40)), by=-28., ty=-46., bz=.04, h=.86, tp=18., **libre(.16, 1.24, .46), **av(.10, .14, -14), **ar(-.12, .05, 34)),
        K(.34 * q_, g=(-.04, 1.14, .54), l=N((0, .02, 1)), e=(1, -.04, 0), by=6., ty=10., bz=.18, h=.80, tp=22., **libre(.42, 1.06, .0), **av(.34), **ar(-.10, .06, 40)),
        K(.47 * q_, g=(.24, 1.08, .34), l=N((.90, .0, .42)), by=20., ty=40., bz=.18, h=.79, tp=20., **libre(.46, 1.02, -.10), **av(.34), **ar(-.02, .05, 34)),
        K(.66 * q_, g=(.22, 1.10, .34), l=N((.90, .08, .40)), by=18., ty=36., bz=.15, h=.82, tp=17., **av(.28), **ar(0, .03, 20)), K(.92 * q_, g=(.02, 1.14, .42), l=N((.45, .55, .70)), bz=.05, h=.89, **av(.10, .04)), K(1.12 * q_)], .34 * q_)
    # après une esquive : lame basse, coup remontant
    clip("suite" + n_, [K(0), K(.13 * q_, g=(-.36, .98, .14), l=N((-.62, -.42, -.52)), by=-18., ty=-30., bz=-.02, h=.80, tp=18., **libre(.18, 1.16, .44), **av(.06, .04, -8)),
        K(.26 * q_, g=(-.10, 1.10, .54), l=N((-.02, -.02, 1)), e=(.62, .78, 0), by=4., ty=8., bz=.12, h=.86, tp=14., **libre(.42, 1.08, .06), **av(.20)),
        K(.37 * q_, g=(.16, 1.42, .40), l=N((.58, .72, .34)), by=14., ty=34., bz=.11, h=.93, tp=4., **libre(.46, 1.02, -.08), **av(.20)),
        K(.54 * q_, g=(.16, 1.42, .39), l=N((.58, .74, .30)), by=14., ty=32., bz=.09, h=.93, tp=4., **libre(.46, 1.02, -.08), **av(.18)), K(.88 * q_)], .26 * q_)
    # contre : après l'esquive parfaite, volte-face d'épaule et taille à pleine hanche
    clip("contre" + n_, [K(0, h=.74, by=24., ty=24., tp=26.), K(.12 * q_, g=(-.33, 1.28, .20), l=N((-.84, .30, -.42)), by=-28., ty=-46., bz=.02, h=.80, tp=10., **libre(.14, 1.26, .46), **av(.10, .08, -10)),
        K(.24 * q_, g=(-.04, 1.18, .55), l=N((0, .02, 1)), e=(.92, -.38, 0), by=8., ty=14., bz=.20, h=.80, tp=18., **libre(.44, 1.06, -.04), **av(.32), **ar(0, .04, 26)),
        K(.35 * q_, g=(.24, .96, .34), l=N((.84, -.30, .45)), by=24., ty=48., bz=.21, h=.77, tp=22., **libre(.47, 1.0, -.16), **av(.32), **ar(0, .05, 32)),
        K(.66 * q_, g=(.23, .98, .34), l=N((.85, -.26, .44)), by=22., ty=44., bz=.19, h=.79, tp=20., **libre(.47, 1.0, -.14), **av(.30), **ar(0, .04, 26)), K(.96 * q_, g=(.0, 1.10, .42), l=N((.40, .45, .80)), bz=.07, h=.88, **av(.12, .04)), K(1.20 * q_)], .24 * q_)
    # circulaire : lame à l'horizontale, un tour complet sur le pied d'appui
    CY = dict(g=(-.16, 1.10, .50), l=N((-.42, -.02, .90)), by=-6., ty=2., bz=.02, h=.82, tp=13., **libre(.42, 1.12, .0))
    clip("cyclone" + n_, [K(0), K(.24 * q_, g=(-.34, 1.16, .16), l=N((-.88, .10, -.44)), by=-28., ty=-44., bz=-.05, h=.83, tp=12., **libre(.12, 1.22, .46), **av(.05, .02)),
        K(.36 * q_, **CY, **av(.04, .05, 8), **ar(.10, .02, 12)), K(.52 * q_, **CY, **av(.0, .02, 6), **ar(.12, .07, 14)), K(.70 * q_, **CY, **av(.06, .05, 4), **ar(.04)),
        K(.86 * q_, g=(.10, 1.10, .44), l=N((.60, .04, .80)), by=8., ty=24., bz=.05, h=.82, tp=15., **av(.12)), K(1.06 * q_, g=(.06, 1.12, .43), l=N((.50, .35, .80)), by=6., ty=18., bz=.04, h=.87, **av(.08, .02)), K(1.34 * q_)], .36 * q_,
        tour_=lambda t, q_=q_: R.from_euler("y", 360. * lisse(t, .22 * q_, .84 * q_) if t < .84 * q_ else 0., degrees=True))
    # aérien : il arme en vol et tombe avec la lame
    VOL = dict(h=.98, bz=0., tp=-8., rp=16., **LEVE, m=(.36, 1.40, .30), piedD=(-.13, .30, -.10, -6., 34.), piedG=(.14, .42, .16, 6., 10.))
    clip("aerien" + n_, [K(0, h=.98, piedD=(-.13, .24, -.06, -6., 30.), piedG=(.14, .32, .12, 6., 10.)), K(.20, **VOL), K(.60, **{**VOL, "tp": -10.}), K(1.0, **VOL)])
    clip("aplomb" + n_, [K(0, **VOL), K(.07, **{**FEND, "h": .86, "tp": 16., "bz": .06, "e": (0, -.94, .34)}, **av(.14)), K(.15, **BAS_, bz=.14, h=.68, tp=40., rp=12., **av(.24), **ar(.02, .04, 26)),
        K(.52, **BAS_, bz=.14, h=.685, tp=39., rp=12., **av(.24), **ar(.02, .04, 26)), K(.84, g=(-.10, 1.08, .44), l=N((.05, .32, .94)), bz=.06, h=.87, tp=14., **av(.10, .04)), K(1.08)], .10)

# ------------------------------------------------ sprint : la course captée, foulée ouverte, buste jeté en avant
src = next(a for a in J["animations"] if a["name"] == "course")
an = {"name": "sprint", "samplers": [], "channels": []}; noms = {i: x.get("name") for i, x in enumerate(J["nodes"])}
for ch in src["channels"]:
    sa = src["samplers"][ch["sampler"]]; o = noms[ch["target"]["node"]]; v = lire(sa["output"]).copy()
    if ch["target"]["path"] == "rotation":
        r = R.from_quat(v)
        if o in ("jambeD", "jambeG", "brasD", "brasG"):  # amplitude autour de la pose moyenne
            m_ = r.mean(); r = m_ * R.from_rotvec((m_.inv() * r).as_rotvec() * (1.22 if o[0] == "j" else 1.35))
        r = {"torse": R.from_euler("x", 15, degrees=True), "tete": R.from_euler("x", -13, degrees=True)}.get(o, R.identity()) * r
        w = r.as_quat(); w *= np.sign((w * v).sum(1))[:, None]; v = w
    elif o == "bassin":
        v[:, 1] -= .035
    an["samplers"].append({"input": sa["input"], "output": ajoute(v.astype("float32"), "VEC4" if v.shape[1] == 4 else "VEC3"), "interpolation": "LINEAR"})
    an["channels"].append({"sampler": len(an["samplers"]) - 1, "target": dict(ch["target"])})
J["animations"].append(an)
while len(B) % 4:
    B.append(0)
J["buffers"][0]["byteLength"] = len(B)
s = json.dumps(J, separators=(",", ":")).encode(); s += b" " * (-len(s) % 4)
F.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(s) + len(B)) + struct.pack("<II", len(s), 0x4E4F534A) + s + struct.pack("<II", len(B), 0x004E4942) + bytes(B))
print(F.name, round(F.stat().st_size / 1e6, 1), "Mo")
