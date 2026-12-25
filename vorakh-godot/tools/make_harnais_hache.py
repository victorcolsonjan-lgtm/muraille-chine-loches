"""Harnais de la hache, par-dessus la cape : épine de fer à deux crochets, sangles d'épaule et de flanc. Repère de l'os « haut ».
python3 tools/make_harnais_hache.py  ->  models/harnais_hache.glb   (mêmes cotes que AXE dans sword_sheath.gd et war_axe.gd)"""
import sys, os
import numpy as np
ICI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, ICI)
from glb import Glb
SRC = open(os.path.join(ICI, "make_fourreaux.py")).read() # outils communs : on n'exécute que les fonctions
g = Glb(); g.j["nodes"] = [{"name": "Racine", "children": []}]
CUIR = g.material("vaelen2", .66); ACIER = g.material("vaelen0", .38, .92); LAITON = g.material("vaelen6", .3, .95); rng = np.random.default_rng(7)
exec(SRC[SRC.index("def normales"):SRC.index("TOUR = 32")]); TOUR = 32; ANG = np.linspace(0, 2 * np.pi, TOUR, endpoint=False)
exec(SRC[SRC.index("def anneau"):SRC.index("def fourreau")]); exec(SRC[SRC.index("def courbe"):SRC.index("CANT = ")])
A, PENTE = np.radians(40.), np.radians(2.); GRAB, SAISIE, ANNEAUX = np.array([-.150, .310, -.312]), .16, (.302, .048)
haut = np.array([-np.sin(A) * np.cos(PENTE), np.cos(A) * np.cos(PENTE), np.sin(PENTE)]); cote = np.array([-np.cos(A), -np.sin(A), 0]); corps = np.array([0, 0, 1.])
sur = lambda s, x=0., z=.031: GRAB + haut * (s - SAISIE) + cote * x + corps * z
pieces = []


def lame(pts, larg, ep, dehors, coul, n_=10):
    """Fer plat à bords adoucis le long d'une courbe."""
    C = courbe(pts, n_); T_ = np.gradient(C, axis=0); T_ /= np.linalg.norm(T_, axis=1, keepdims=True); D = np.broadcast_to(np.array(dehors, float), C.shape); D = D - T_ * (D * T_).sum(1, keepdims=True); D /= np.linalg.norm(D, axis=1, keepdims=True); S = np.cross(T_, D)
    l = np.interp(np.linspace(0, 1, len(C)), np.linspace(0, 1, len(larg)), larg); prof = [(-1, 0), (-.86, 1), (0, 1.1), (.86, 1), (1, 0), (.86, -1), (0, -1), (-.86, -1)]
    P = np.stack([C + S * a * l[:, None] + D * b * ep for a, b in prof], 1); c = np.stack([coul * v for v in (1.25, 1.1, .8, 1.1, 1.25, .5, .4, .5)])[None] * (1 + .12 * rng.standard_normal((len(C), 1, 1)))
    return grille(P, np.broadcast_to(c, P.shape), ACIER)


GRIS = FER_ = np.array([.62, .62, .66])
pieces.append(lame([sur(-.02), sur(.05), sur(.16), sur(.27), sur(.325)], [.004, .016, .013, .015, .006], .0028, -corps, GRIS)) # épine
for s in ANNEAUX: # crochets ouverts vers le haut, où l'anneau de la hache vient se poser
    b = s - .046; pieces.append(lame([sur(b - .012), sur(b - .012, 0, .018), sur(b + .002, 0, .010), sur(b + .020, 0, .012)], [.0065, .006, .005, .003], .0022, cote * 0 + haut, GRIS * 1.1, 6))
    pieces.append(boule(sur(b - .030, 0, .028), .0045, LAITON, np.array([.52, .40, .22])))
OR = np.array([.52, .40, .22])
H = [([(.150, .335, .055), (.150, .372, -.04), (.140, .345, -.16), (.115, .27, -.255), (.045, .20, -.285), sur(.06, -.012, .034)], [(.1, .5, 1), (0, 1, 0), (.1, .9, -.6), (.1, .3, -1), (0, 0, -1), (0, 0, -1)]),
     ([(-.236, .06, -.05), (-.262, .045, -.135), (-.19, .075, -.255), (-.12, .14, -.285), sur(.10, .012, .034)], [(-1, 0, .2), (-1, 0, -.5), (-.4, 0, -1), (0, 0, -1), (0, 0, -1)]),
     ([(.232, .02, -.05), (.268, -.01, -.14), (.235, .03, -.250), sur(.0, .0, .034)], [(1, 0, .2), (1, 0, -.5), (.3, 0, -1), (0, 0, -1)]),
     ([(-.120, .345, .055), (-.125, .378, -.04), (-.135, .345, -.17), (-.140, .30, -.262), sur(.17, .0, .034)], [(-.1, .5, 1), (0, 1, 0), (0, .9, -.6), (0, .3, -1), (0, 0, -1)])]
for pts, deh in H:
    q, C, D, T_ = sangle(pts, deh, .019); pieces.append(q); i = int(len(C) * .62); pieces.append(anneau(C[i] + D[i] * .005, D[i], .022, .003, LAITON, OR))
    pieces.append(boule(C[-2] + D[-2] * .005, .005, LAITON, OR))
g.mesh("HarnaisHache", pose(pieces), skinned=False); g.save(os.path.join(os.path.dirname(ICI), "models", "harnais_hache.glb")); print(sum(len(q["f"]) for q in pieces), "triangles")
