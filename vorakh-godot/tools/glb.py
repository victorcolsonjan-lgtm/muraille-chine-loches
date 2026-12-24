"""Écrit un GLB : maillages avec peau, squelette et animations. Sert au cheval et à Vaelen."""
import json, struct
import numpy as np


class Glb:
    def __init__(self):
        self.bin = bytearray()
        self.j = {"asset": {"version": "2.0", "generator": "vorakh"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [], "meshes": [], "materials": [], "accessors": [], "bufferViews": [], "skins": [], "animations": []}

    def acc(self, a, kind, target=None, norm=False, mm=False):
        a = np.ascontiguousarray(a)
        while len(self.bin) % 4:
            self.bin.append(0)
        v = {"buffer": 0, "byteOffset": len(self.bin), "byteLength": a.nbytes}
        if target:
            v["target"] = target
        self.bin += a.tobytes()
        self.j["bufferViews"].append(v)
        code = {"float32": 5126, "uint32": 5125, "uint16": 5123, "uint8": 5121}[a.dtype.name]
        o = {"bufferView": len(self.j["bufferViews"]) - 1, "componentType": code, "count": len(a), "type": kind}
        if norm:
            o["normalized"] = True
        if mm:
            o["min"] = np.atleast_1d(a.min(0)).tolist()
            o["max"] = np.atleast_1d(a.max(0)).tolist()
        self.j["accessors"].append(o)
        return len(self.j["accessors"]) - 1

    def material(self, name, rough, metal=0.0, two=False, color=(1, 1, 1)):
        m = {"name": name, "pbrMetallicRoughness": {"baseColorFactor": [*color, 1], "roughnessFactor": rough, "metallicFactor": metal}}
        if two:
            m["doubleSided"] = True
        self.j["materials"].append(m)
        return len(self.j["materials"]) - 1

    def skeleton(self, bones):
        """bones : [(nom, parent ou None, position monde au repos)]. Nœud 0 = racine, os ensuite."""
        self.names = [b[0] for b in bones]
        self.rest = np.array([b[2] for b in bones], float)
        self.parent = [self.names.index(b[1]) if b[1] else -1 for b in bones]
        self.j["nodes"] = [{"name": "Racine", "children": []}]
        for i, b in enumerate(bones):
            p = self.parent[i]
            self.j["nodes"].append({"name": b[0], "translation": (self.rest[i] - (self.rest[p] if p >= 0 else 0)).tolist()})
            self.j["nodes"][p + 1].setdefault("children", []).append(i + 1)
        inv = np.tile(np.eye(4, dtype=np.float32), (len(bones), 1, 1))
        inv[:, 3, :3] = -self.rest  # rangé par colonnes
        self.j["skins"].append({"joints": [i + 1 for i in range(len(bones))], "skeleton": 1, "inverseBindMatrices": self.acc(inv.astype("float32"), "MAT4")})

    def mesh(self, name, prims, skinned=True):
        """prims : [dict(p, n, c, j, w, f, m)] ; c en linéaire 0..1."""
        out = []
        for q in prims:
            at = {"POSITION": self.acc(q["p"].astype("float32"), "VEC3", 34962, mm=True), "NORMAL": self.acc(q["n"].astype("float32"), "VEC3", 34962)}
            if q.get("uv") is not None:
                at["TEXCOORD_0"] = self.acc(q["uv"].astype("float32"), "VEC2", 34962)
            c = np.concatenate([np.clip(q["c"], 0, 1), np.ones((len(q["c"]), 1))], 1)
            at["COLOR_0"] = self.acc((c * 65535 + .5).astype("uint16"), "VEC4", 34962, True)
            if skinned:
                at["JOINTS_0"] = self.acc(q["j"].astype("uint8"), "VEC4", 34962)
                at["WEIGHTS_0"] = self.acc(q["w"].astype("float32"), "VEC4", 34962)
            out.append({"attributes": at, "indices": self.acc(q["f"].astype("uint32").ravel(), "SCALAR", 34963), "material": q["m"]})
        self.j["meshes"].append({"name": name, "primitives": out})
        node = {"name": name, "mesh": len(self.j["meshes"]) - 1}
        if skinned:
            node["skin"] = 0
        self.j["nodes"].append(node)
        self.j["nodes"][0]["children"].append(len(self.j["nodes"]) - 1)

    def animation(self, name, times, quats, moves=None):
        """quats : {os: (n, 4) xyzw} ; moves : {os: (n, 3)} positions locales."""
        t = self.acc(np.asarray(times, "float32"), "SCALAR", mm=True)
        an = {"name": name, "samplers": [], "channels": []}
        for table, path, kind in ((quats, "rotation", "VEC4"), (moves or {}, "translation", "VEC3")):
            for b, v in table.items():
                an["samplers"].append({"input": t, "output": self.acc(np.asarray(v, "float32"), kind), "interpolation": "LINEAR"})
                an["channels"].append({"sampler": len(an["samplers"]) - 1, "target": {"node": self.names.index(b) + 1, "path": path}})
        self.j["animations"].append(an)

    def save(self, path):
        while len(self.bin) % 4:
            self.bin.append(0)
        self.j["buffers"] = [{"byteLength": len(self.bin)}]
        for k in ("skins", "animations"):
            if not self.j[k]:
                del self.j[k]
        s = json.dumps(self.j, separators=(",", ":")).encode()
        s += b" " * (-len(s) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(s) + len(self.bin)))
            f.write(struct.pack("<II", len(s), 0x4E4F534A) + s + struct.pack("<II", len(self.bin), 0x004E4942) + self.bin)
