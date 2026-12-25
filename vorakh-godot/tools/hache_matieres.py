"""Suite de blender_hache.py --sortie : ombre cuite par Cycles, matières peintes sur le dépliage (acier forgé noirci, frêne, cuir huilé), GLB et cartes 2K.
Exécuté dans l'espace de noms de blender_hache.py."""
from PIL import Image
sys.path.insert(0, ICI)
from glb import Glb
RACINE = os.path.dirname(ICI); TAILLE = 2048; PAS = COTE / TAILLE # cm par point
rng = np.random.default_rng(1102)

# ---------------------------------------------------------------- ombre des creux, sur un modèle dix fois plus fin
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 64
sc.world = bpy.data.worlds.new("ciel"); sc.world.light_settings.distance = .035
o = objet("fin", 0, 3); im = bpy.data.images.new("ao", 1024, 1024, float_buffer=True)
m = bpy.data.materials.new("m"); m.use_nodes = True; n = m.node_tree.nodes.new("ShaderNodeTexImage"); n.image = im; m.node_tree.nodes.active = n; o.data.materials.append(m)
bpy.context.view_layer.objects.active = o; o.select_set(True); sc.render.bake.margin = 6
bpy.ops.object.bake(type="AO")
A = np.zeros(1024 * 1024 * 4, "f4"); im.pixels.foreach_get(A); A = A.reshape(1024, 1024, 4)[::-1, :, 0]
A = np.asarray(Image.fromarray((np.clip(A, 0, 1) * 255).astype("u1")).resize((TAILLE, TAILLE), Image.BICUBIC)).astype(float) / 255.

# ---------------------------------------------------------------- bruit dans l'espace de l'objet : aucune couture entre les pièces
GRILLE = rng.random((64, 64, 64)).astype("f4")


def bruit(P, f, graine=0):
    q = P * f + graine * 7.31; i = np.floor(q).astype(int); t = q - i; t = t * t * (3 - 2 * t); s = 0
    for d in np.ndindex(2, 2, 2):
        w = np.prod([t[..., k] if d[k] else 1 - t[..., k] for k in range(3)], 0)
        s = s + w * GRILLE[(i[..., 0] + d[0]) % 64, (i[..., 1] + d[1]) % 64, (i[..., 2] + d[2]) % 64]
    return s


def fbm(P, f, n=4, graine=0):
    return sum(bruit(P, f * 2 ** k, graine + k) * .5 ** k for k in range(n)) / sum(.5 ** k for k in range(n))


mel = lambda a, b, k: a + (b - a) * np.asarray(k)[..., None]
rvb = lambda *c: np.array(c, float) / 255
liss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
C = np.zeros((TAILLE, TAILLE, 3)); C[:] = rvb(60, 56, 54); H = np.zeros((TAILLE, TAILLE)); R = np.full((TAILLE, TAILLE), .7); M = np.zeros((TAILLE, TAILLE))
FIL = fil(np.linspace(0, 1, 240))


def segments(P, n, boite, lmin, lmax, sens=None):
    """Rayures : distance au plus proche des n segments tirés dans la boîte (y0, y1, z0, z1)."""
    d = np.full(P.shape[:2], 9.); k = np.zeros(P.shape[:2])
    for _ in range(n):
        a = rng.uniform((boite[0], boite[2]), (boite[1], boite[3])); t = rng.uniform(0, np.pi) if sens is None else rng.normal(sens, .35); l = rng.uniform(lmin, lmax); u = np.array([np.cos(t), np.sin(t)])
        q = P - a; s = np.clip(q @ u, 0, l); e = np.linalg.norm(q - s[..., None] * u, axis=-1) / np.maximum(.25, np.sin(np.clip(s / l, .02, .98) * np.pi)); g = e < d
        k = np.where(g, rng.uniform(.4, 1), k); d = np.minimum(d, e)
    return d, k


def acier(P, sombre=1.):
    """Fer forgé noirci et piqué : taches, piqûres, martelage."""
    g, f, t = fbm(P, .35, 4, 3), fbm(P, 1.6, 4, 9), bruit(P, .85, 21); p = bruit(P, 5.5, 5); piq = liss(.70, .86, p) * liss(.35, .6, g)
    c = mel(rvb(74, 75, 77), rvb(136, 137, 137), liss(.32, .68, g * .55 + f * .45)); c = mel(c, rvb(98, 82, 66), .30 * liss(.55, .75, bruit(P, .6, 33))) * (1 - .45 * piq[..., None]) * sombre
    return c, -.012 * piq + .020 * t + .006 * f, .60 - .13 * liss(.4, .7, g) + .12 * piq


for i, q in enumerate(PIECES):
    x, y, w, k, couche = PLACES[i]; deb = .09
    i0, i1, j0, j1 = [int(round(v)) for v in ((x - deb) / PAS, (x + w + deb) / PAS, (y - deb) / PAS, (y + k + deb) / PAS)]; i0, j0 = max(i0, 0), max(j0, 0)
    X, Y = np.meshgrid((np.arange(i0, i1) + .5) * PAS, (np.arange(j0, j1) + .5) * PAS); s, t = np.clip((X - x) / w, 0, 1), np.clip((Y - y) / k, 0, 1)
    a, b = (t, s) if couche else (s, t); mt = q["m"]; ao = A[j0:j1, i0:i1]
    if q["plan"]:
        P = pack(np.full_like(a, .5 if "+" in q["nom"] else -.5), Y0 + a * (Y1 - Y0), Z1 - b * (Z1 - Z0))
    else:
        P = q["f"](a, b)
    me = 1.
    if mt == "fer" and q["plan"]:
        c, h, r = acier(P); pl = P[..., 1:]; d = np.full(a.shape, 99.)
        for e0 in FIL[::2]:
            d = np.minimum(d, np.linalg.norm(pl - e0, axis=-1))
        d = d + .10 * (fbm(P, 1.1, 3, 40) - .5); bis = 1 - liss(1.75, 1.95, d); poli = 1 - liss(.25, 1.5, d) # biseau meulé, fil poli
        strie = bruit(np.stack([P[..., 1] * 14, P[..., 2] * 1.2, P[..., 0]], -1), 1., 50); bc = mel(rvb(128, 129, 130), rvb(196, 198, 200), np.clip(poli * .75 + .35 * strie, 0, 1))
        c = mel(c, bc, bis * (.72 + .28 * strie)); r = r * (1 - bis) + bis * (.42 - .12 * poli + .08 * strie); h = h * (1 - .7 * bis) - .035 * np.exp(-((d - 1.85) / .10) ** 2) + .004 * strie * bis
        for nb, lo, hi, ep, prof in ((34, .5, 2.6, .022, .018), (120, .3, 1.8, .010, .006)): # balafres, puis rayures fines
            e, f = segments(pl, nb, (Y0, Y1, Z0, Z1), lo, hi); g = np.exp(-(e / ep) ** 2) * f; h = h - prof * g; lev = np.exp(-((e - ep * 2) / ep) ** 2) * f
            c = c * (1 - .45 * g[..., None]) + .10 * lev[..., None]; r = r - .08 * lev
        for tt, pr in ENTAILLES: # fil ébréché, métal replié clair
            g = np.exp(-(np.linalg.norm(pl - fil(np.array(tt)), axis=-1) / (.18 + pr)) ** 2); c = mel(c, rvb(205, 205, 204), .5 * g); h = h - .05 * g
        sang = liss(.46, .72, fbm(P * [1, 1, .55], .75, 4, 70)) * (1 - liss(.2, 3.0, d)) * liss(Z1 - 6, Z0 + 3, P[..., 2]) # taches sombres et sèches, vers la pointe basse
        c = mel(c, rvb(66, 24, 19), .62 * sang); r = r + .16 * sang; me = .95 - .55 * sang
    elif mt in ("fer", "bec", "chant", "anneau", "rivet"):
        c, h, r = acier(P, {"fer": .92, "bec": .95, "chant": .9, "anneau": .72, "rivet": 1.05}[mt]); me = .95
        bord = np.minimum.reduce([a, 1 - a, b, 1 - b]) if q["nom"].startswith("attelle") else np.minimum(b, 1 - b) if q["nom"] in ("douille", "embout") else np.ones_like(a)
        us = np.exp(-(bord / .03) ** 2) * bruit(P, 2.2, 60)
        if mt == "bec":
            us = np.maximum(us, np.abs(np.cos(a * 4 * np.pi)) ** 14 * liss(.3, .4, b) * .8 + liss(.75, 1, b) * .5) # arêtes et pointe frottées
        if mt == "rivet":
            us = np.maximum(us, .55 * liss(.3, 1, b) * bruit(P, 4, 61)); h = h + .02 * bruit(P, 5, 62)
        if mt == "anneau":
            us = .35 * liss(.45, .8, bruit(P, 1.4, 63))
        c = mel(c, rvb(178, 178, 178), .75 * np.clip(us, 0, 1)); r = r - .16 * np.clip(us, 0, 1)
        if q["nom"] in ("douille", "embout") or q["nom"].startswith("attelle"):
            pl = np.stack([P[..., 1] if q["nom"] != "embout" else a * 12, P[..., 2]], -1); e, f = segments(pl, 26, (pl[..., 0].min(), pl[..., 0].max(), pl[..., 1].min(), pl[..., 1].max()), .3, 1.8)
            g = np.exp(-(e / .016) ** 2) * f; h = h - .010 * g; c = c * (1 - .4 * g[..., None])
        if q["nom"] == "douille": # soudure de forge du fer et du bec
            h = h - .02 * np.exp(-((np.abs(np.abs(a - .5) - .25) - .115) / .006) ** 2)
    elif mt in ("bois", "bois_bout"):
        me = 0.
        if mt == "bois":
            G = np.stack([P[..., 0] * 2.4, P[..., 1] * 2.4, P[..., 2] * .16], -1); on = fbm(G + .35 * bruit(P, .22, 80)[..., None], 1.6, 4, 81); fin = bruit(np.stack([P[..., 0] * 9, P[..., 1] * 9, P[..., 2] * .5], -1), 1., 85)
            vei = np.abs(np.sin(on * 22)); fen = liss(.80, .93, bruit(np.stack([P[..., 0] * 1.7, P[..., 1] * 1.7, P[..., 2] * .13], -1), 1., 90)) * liss(.35, .6, fin)
            c = mel(rvb(64, 43, 28), rvb(124, 88, 58), np.clip(.35 * vei + .65 * liss(.3, .7, on) - .25 * fin, 0, 1)); h = -.028 * fen + .010 * vei - .008 * fin
            brul = liss(LONG - 27, LONG - 21, P[..., 2]) * .55 + .35 * liss(.55, .75, fbm(P, .3, 3, 95)); lustre = 1 - liss(CUIR1, CUIR1 + 8, P[..., 2]) # noirci près du fer, lustré près du grip
            c = mel(c, rvb(34, 25, 20), np.clip(brul, 0, .8)) * (1 - .7 * fen[..., None]) * (1 - .22 * lustre[..., None]); r = .83 - .11 * lustre - .04 * vei + .05 * fen
        else:
            ray = np.hypot(P[..., 0], P[..., 1]); an = np.abs(np.sin(ray * 9 + 1.2 * bruit(P, 1.3, 97))); e = liss(.75, .95, bruit(np.stack([a * 26, 0 * a, 0 * a], -1), 1., 98)); c = mel(rvb(58, 40, 27), rvb(112, 80, 54), an) * (1 - .5 * e[..., None]); h = -.03 * e + .01 * an; r = .85
    else:
        me = 0.; gr = bruit(P, 9, 100) * .6 + bruit(P, 17, 101) * .4; g = fbm(P, .5, 3, 102); rid = liss(.62, .8, bruit(P * [1, 1, 2.2], 2.0, 103))
        c = mel(rvb(44, 26, 19), rvb(88, 52, 35), np.clip(g * 1.5 - .3, 0, 1)); h = .010 * gr - .014 * rid; r = .73 - .10 * g; c = c * (.86 + .28 * gr[..., None])
        if mt == "laniere":
            bd = np.minimum(b, 1 - b); c = mel(c * 1.12, rvb(120, 76, 50), .5 * np.exp(-((bd - .13) / .07) ** 2) * bruit(P, 1.6, 110)) * (.55 + .45 * liss(0, .14, bd))[..., None]; r = r - .06; h = h - .02 * np.exp(-(bd / .06) ** 2)
        if q["nom"] == "gaine":
            th = a * 2 * np.pi; dessous = np.zeros_like(a)
            for sens in (1, -1): # l'ombre des lanières ; de loin, c'est elle qui dessine le laçage
                q_ = ((P[..., 2] - CUIR0 - .9) / (CUIR1 - CUIR0 - 1.8)) * TOURS; f0 = sens * (th - sens * np.pi / 2) / (2 * np.pi); e = np.abs((q_ - f0 + .5) % 1 - .5) * (CUIR1 - CUIR0 - 1.8) / TOURS
                c = c * (1 - .45 * np.exp(-((e - LAN * .55) / .14) ** 2))[..., None]; dessous = np.maximum(dessous, e < LAN * .52); c = mel(c, rvb(112, 70, 47), .7 * (e < LAN * .45))
            ao = np.maximum(ao, .9 * dessous); A[j0:j1, i0:i1] = ao # caché de près par la lanière, visible de loin
            # couture de lin ciré, en croix, côté dos
            v = (a - .5) * 11.8; z = P[..., 2]; pas = 1.9; f = ((z - CUIR0) / pas) % 1; dedans = (z > CUIR0 + 1.2) & (z < CUIR1 - 4.6)
            h = h - .05 * np.exp(-(v / .07) ** 2) * dedans; x_ = np.minimum(np.abs(v - (f * 2 - 1) * .62), np.abs(v + (f * 2 - 1) * .62)); fi = np.exp(-(x_ / .085) ** 4) * (np.abs(v) < .62) * dedans
            c = mel(c, rvb(150, 128, 96) * 1., .85 * fi); h = h + .05 * fi; r = r + .05 * fi
        if mt == "passant":
            bd = np.minimum.reduce([a, 1 - a, b, 1 - b]); pts = np.exp(-((np.minimum(b, 1 - b) - .13) / .025) ** 2) * (np.sin(a * 60) > 0); c = mel(c * .8, rvb(140, 118, 90), .7 * pts); h = h + .02 * pts - .02 * np.exp(-(bd / .05) ** 2)
    c = c * (.42 + .58 * ao)[..., None]; Z = (slice(j0, j1), slice(i0, i1)) # crasse des creux, en plus de l'occlusion
    C[Z], H[Z], R[Z], M[Z] = np.clip(c, 0, 1), h, np.clip(r, .25, .95), me

gx, gy = np.gradient(H, axis=1) / PAS, np.gradient(H, axis=0) / PAS
N = np.stack([-gx, gy, np.ones_like(gx)], -1); N /= np.linalg.norm(N, axis=-1, keepdims=True)
sort = lambda n, a: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype("u1")).save(os.path.join(RACINE, "textures", n + ".webp"), quality=94, method=6)
sort("hache_c", C); sort("hache_n", N * .5 + .5); sort("hache_orm", np.stack([A, R, M], -1))

g = Glb(); g.j["nodes"] = [{"name": "Racine", "children": []}]; mat = g.material("hache", 1., 1.)
for l in range(3):
    V, No, T, F = maille(l); g.mesh("Hache_LOD%d" % l, [dict(p=V, n=No, uv=T, c=np.ones((len(V), 3)), f=F, m=mat)], skinned=False)
    print("LOD%d : %d triangles, %.1f x %.1f x %.1f cm" % (l, len(F), *((V.max(0) - V.min(0)) * 100)), " bas %.3f haut %.3f" % (V[:, 2].min(), V[:, 2].max()))
g.save(os.path.join(RACINE, "models", "hache.glb"))
print("dépliage : %.1f cm de côté, %.0f points par cm" % (COTE, TAILLE / COTE))
