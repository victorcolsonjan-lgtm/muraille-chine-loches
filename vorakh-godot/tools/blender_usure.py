"""Usure des personnages, cuite dans Blender : occlusion par lancer de rayons (Cycles), crasse des creux, arêtes frottées.
Le résultat va dans les couleurs de sommet du GLB : aucune texture de plus en mémoire, squelette et animations intacts.
Usage (Python 3.13 avec bpy) : python tools/blender_usure.py modele.glb ...   Un modèle déjà traité est laissé tel quel."""
import sys, json, struct
import numpy as np
import bpy

# matière : (force de l'ombre, crasse des creux RVB, éclat des arêtes)
SOINS = {
    "tissu": (.80, (.80, .76, .72), .16), "cuir": (.80, (.62, .56, .52), .40), "chair": (.62, (.86, .62, .56), .0), "peau": (.70, (.74, .64, .60), .06),
    "poil": (.70, (.70, .68, .66), .10), "crin": (.60, (.70, .68, .66), .0), "os": (.82, (.60, .48, .34), .20), "bois": (.78, (.56, .48, .42), .32),
    "acier": (.72, (.60, .52, .46), .60), "fer": (.75, (.58, .50, .44), .55), "maille": (.75, (.55, .50, .46), .20), "laiton": (.78, (.44, .52, .42), .70),
}
VAELEN = {"vaelen0": "acier", "vaelen1": "fer", "vaelen2": "cuir", "vaelen3": "tissu", "vaelen4": "cuir", "vaelen6": "laiton", "vaelen7": "tissu", "vaelen8": "acier"}
# Vaelen : plaques superposées et acier noir ; on creuse les jointures sans blanchir les arêtes
RETENUE = {"vaelen.glb": (.55, .10, 1.0)} # ombre, arêtes, clarté
TYPE = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}
NB = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


class Modele:
    def __init__(self, f):
        self.f = f
        b = open(f, "rb").read()
        n = struct.unpack("<I", b[12:16])[0]
        self.j = json.loads(b[20:20 + n])
        self.b = bytearray(b[28 + n:])

    def vue(self, i):
        a = self.j["accessors"][i]; v = self.j["bufferViews"][a["bufferView"]]; k = NB[a["type"]]; t = np.dtype(TYPE[a["componentType"]])
        assert v.get("byteStride", k * t.itemsize) == k * t.itemsize
        return np.frombuffer(self.b, t, a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k)

    def sauver(self):
        self.j["asset"]["extras"] = {"usure": "blender"}
        J = json.dumps(self.j, separators=(",", ":")).encode(); J += b" " * (-len(J) % 4)
        open(self.f, "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(J) + len(self.b)) + struct.pack("<I4s", len(J), b"JSON") + J + struct.pack("<I4s", len(self.b), b"BIN\0") + bytes(self.b))

    def pieces(self):
        """(primitive, décalage du nœud) ; ces modèles n'ont que des translations."""
        N = self.j["nodes"]; out = []
        def suit(i, d):
            n = N[i]
            assert not any(k in n for k in ("rotation", "scale", "matrix")) or "mesh" not in n
            d = d + np.array(n.get("translation", (0, 0, 0)), float)
            if "mesh" in n:
                out.extend((p, np.zeros(3) if "skin" in n else d) for p in self.j["meshes"][n["mesh"]]["primitives"])
            for c in n.get("children", []): suit(c, d)
        for r in self.j["scenes"][0]["nodes"]: suit(r, np.zeros(3))
        return out


def occlusion(V, F, portee):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"; s.cycles.device = "CPU"; s.cycles.samples = 48
    s.world = bpy.data.worlds.new("ciel"); s.world.light_settings.distance = portee
    me = bpy.data.meshes.new("corps")
    me.vertices.add(len(V)); me.vertices.foreach_set("co", V.astype("f4").ravel())
    me.loops.add(F.size); me.loops.foreach_set("vertex_index", F.astype("i4").ravel())
    me.polygons.add(len(F)); me.polygons.foreach_set("loop_start", np.arange(0, F.size, 3, "i4"))
    me.polygons.foreach_set("use_smooth", np.ones(len(F), bool))
    me.update(calc_edges=True)
    k = me.color_attributes.new("ao", "FLOAT_COLOR", "POINT")
    me.color_attributes.active_color = k
    o = bpy.data.objects.new("corps", me); s.collection.objects.link(o)
    me.materials.append(bpy.data.materials.new("gris"))
    bpy.context.view_layer.objects.active = o; o.select_set(True)
    bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
    a = np.empty(len(V) * 4, "f4"); o.data.color_attributes["ao"].data.foreach_get("color", a)
    return a.reshape(-1, 4)[:, 0].astype(float)


def moyenne(E, n, x, tours):
    """Lisse une valeur le long des arêtes."""
    d = np.maximum(np.bincount(E.ravel(), minlength=n), 1)
    for _ in range(tours):
        x = .5 * x + .5 * (np.bincount(E[:, 0], x[E[:, 1]], n) + np.bincount(E[:, 1], x[E[:, 0]], n)) / d
    return x


for f in sys.argv[1:]:
    m = Modele(f)
    if m.j["asset"].get("extras", {}).get("usure"):
        print(f, "déjà fait"); continue
    P = m.pieces(); V, F, C, M, n = [], [], [], [], 0
    for p, d in P:
        v = m.vue(p["attributes"]["POSITION"]).astype(float) + d
        V.append(v); F.append(m.vue(p["indices"]).reshape(-1, 3).astype(np.int64) + n)
        nom = m.j["materials"][p["material"]]["name"]; M.append((nom, n, n + len(v))); n += len(v)
    V, F = np.concatenate(V), np.concatenate(F)
    # soude les points confondus : les coupures de matière ou de normale ne font pas de fausse arête
    _, un, inv = np.unique(np.round(V, 5), axis=0, return_index=True, return_inverse=True); inv = inv.ravel()
    W, G = V[un], inv[F]; G = G[(G[:, 0] != G[:, 1]) & (G[:, 1] != G[:, 2]) & (G[:, 0] != G[:, 2])]
    haut = np.ptp(W[:, 1])
    ao = occlusion(W, G, .05 * haut)
    E = np.unique(np.sort(np.concatenate([G[:, :2], G[:, 1:], G[:, ::2]]), 1), axis=0)
    ao = moyenne(E, len(W), ao, 2)
    # arêtes : un point qui dépasse de la moyenne de ses voisins, le long de sa normale
    fn = np.cross(W[G[:, 1]] - W[G[:, 0]], W[G[:, 2]] - W[G[:, 0]]); N = np.zeros_like(W)
    for k in range(3): N += np.stack([np.bincount(G[:, k], fn[:, q], len(W)) for q in range(3)], 1)
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12)
    L = W[E[:, 1]] - W[E[:, 0]]; l = np.maximum(np.linalg.norm(L, axis=1), 1e-7)
    d = np.maximum(np.bincount(E.ravel(), minlength=len(W)), 1)
    bosse = (np.bincount(E[:, 0], -(L * N[E[:, 0]]).sum(1) / l, len(W)) + np.bincount(E[:, 1], (L * N[E[:, 1]]).sum(1) / l, len(W))) / d
    bosse = moyenne(E, len(W), bosse, 1)
    g = np.random.default_rng(3); tache = moyenne(E, len(W), g.normal(size=len(W)), 12); tache = np.clip(.5 + tache / max(tache.std(), 1e-9) * .28, 0, 1)
    fo, fa, fc = RETENUE.get(f.split("/")[-1], (1.0, 1.0, 1.12))
    ao, bosse, tache = ao[inv], bosse[inv], tache[inv]
    for (p, _), (nom, a, b) in zip(P, M):
        s = SOINS.get(VAELEN.get(nom, nom))
        if s is None: continue # yeux, lueurs
        q = m.vue(p["attributes"]["COLOR_0"]); mx = np.iinfo(q.dtype).max if q.dtype.kind == "u" else 1.0
        c = q[:, :3].astype(float) / mx
        o = np.clip(ao[a:b], 0, 1); ref = np.percentile(o, 65); o = np.clip(o / max(ref, .2), 0, 1.06)
        ombre = 1 - s[0] * fo * (1 - np.clip(o, 0, 1) ** 1.25)
        creux = np.clip((.62 - o) / .45, 0, 1)[:, None] * (.55 + .45 * tache[a:b, None]) * fo
        use = np.clip((bosse[a:b] - .10) / .28, 0, 1) * np.clip(o, 0, 1) * (.35 + .65 * tache[a:b]) * s[2] * fa
        c = c * ombre[:, None] * (1 - creux + creux * np.array(s[1])) * fc
        c = c * (1 + use[:, None] * 1.1) + use[:, None] * .035
        t = m.j["accessors"][p["attributes"]["COLOR_0"]]; v = m.j["bufferViews"][t["bufferView"]]
        r = q.copy(); r[:, :3] = np.clip(c, 0, 1) * mx + (.5 if q.dtype.kind == "u" else 0)
        o0 = v.get("byteOffset", 0) + t.get("byteOffset", 0); brut = r.tobytes(); del q
        m.b[o0:o0 + len(brut)] = brut
    m.sauver()
    print(f, len(W), "points, occlusion médiane %.2f, creux %.0f %%, arêtes %.0f %%" % (np.median(ao), 100 * (ao < .5).mean(), 100 * (bosse > .2).mean()), flush=True)
