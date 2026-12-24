"""Ajoute à un corps animé des coordonnées de texture projetées selon la face (Vaelen n'en avait pas). python3 tools/ajoute_uv.py modele.glb"""
import json, struct, sys
import numpy as np
f = sys.argv[1]; b = open(f, "rb").read(); n = struct.unpack("<I", b[12:16])[0]
j = json.loads(b[20:20 + n]); bin_ = bytearray(b[28 + n:]); bin_ = bin_[:j["buffers"][0]["byteLength"]]
def lire(i):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; o = v.get("byteOffset", 0) + a.get("byteOffset", 0); t = {5126: "<f4", 5122: "<i2", 5120: "i1"}[a["componentType"]]
    pas = v.get("byteStride", 3 * np.dtype(t).itemsize); q = np.lib.stride_tricks.as_strided(np.frombuffer(bin_, "u1", offset=o), (a["count"], 3 * np.dtype(t).itemsize), (pas, 1))
    return q.copy().view(t).astype(float)
faits = 0
for m in j["meshes"]:
    for p in m["primitives"]:
        A = p["attributes"]
        if "TEXCOORD_0" in A: continue
        P, N = lire(A["POSITION"]), np.abs(lire(A["NORMAL"])).argmax(1)[:, None]
        uv = (np.where(N == 0, P[:, [2, 1]], np.where(N == 1, P[:, [0, 2]], P[:, [0, 1]])) * 3.2).astype("<f4")
        bin_ += b"\0" * (-len(bin_) % 4); j["bufferViews"].append(dict(buffer=0, byteOffset=len(bin_), byteLength=uv.nbytes, target=34962)); bin_ += uv.tobytes()
        j["accessors"].append(dict(bufferView=len(j["bufferViews"]) - 1, componentType=5126, count=len(uv), type="VEC2")); A["TEXCOORD_0"] = len(j["accessors"]) - 1; faits += 1
bin_ += b"\0" * (-len(bin_) % 4); j["buffers"][0]["byteLength"] = len(bin_); J = json.dumps(j, separators=(",", ":")).encode(); J += b" " * (-len(J) % 4)
open(f, "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(J) + len(bin_)) + struct.pack("<I4s", len(J), b"JSON") + J + struct.pack("<I4s", len(bin_), b"BIN\0") + bytes(bin_)); print(faits, "surfaces")
