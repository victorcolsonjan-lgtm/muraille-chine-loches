# Vrais corps humains (MakeHuman, modèles CC0) : python3 humains.py <makehuman/data>
# Sort des têtes complètes, une par personnage, et les morceaux du corps (bras, avant-bras, main, cuisse, mollet, torse, bassin) posés comme le squelette du jeu.
import numpy as np, json, sys, os, cv2, struct
D = sys.argv[1]; S = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'image', 'humains'); rng = np.random.default_rng(7)
V0, UV, faces, grp = [], [], [], None
for l in open(D + '/3dobjs/base.obj'):
    p = l.split()
    if not p: continue
    if p[0] == 'v': V0.append([float(x) for x in p[1:4]])
    elif p[0] == 'vt': UV.append([float(x) for x in p[1:3]])
    elif p[0] == 'g': grp = p[1]
    elif p[0] == 'f': q = [[int(y) if y else 0 for y in x.split('/')] for x in p[1:]]; faces.append((grp, [a[0] - 1 for a in q], [a[1] - 1 for a in q]))
V0 = np.array(V0); UV = np.array(UV); _c = {}
def cible(n):
    if n not in _c:
        a = np.zeros_like(V0)
        for l in open(f'{D}/targets/{n}.target'):
            if l[0] != '#' and l.strip(): p = l.split(); a[int(p[0])] = [float(x) for x in p[1:4]]
        _c[n] = a
    return _c[n]
sk = json.load(open(D + '/rigs/default.mhskel')); W = {b: np.zeros(len(V0)) for b in sk['bones']}
for b, l in json.load(open(D + '/rigs/default_weights.mhw'))['weights'].items():
    for i, w in l: W[b][i] = w
def fils(b): r = [b]; [r.extend(fils(k)) for k, v in sk['bones'].items() if v['parent'] == b]; return r
def poids(*bs): return sum(W[b] for b in bs)
art = lambda V, b, bout='head': V[sk['joints'][sk['bones'][b][bout]]].mean(0)
def personne(sexe, eth, age=0, muscle=.6, gras=.5, plus={}):
    V = V0.copy(); s = sexe
    for e, k in eth.items():
        for a, w in (('young', 1 - age), ('old', age)):
            if w: V += k * w * cible(f'macrodetails/{e}-{s}-{a}')
    for a, w in (('young', 1 - age), ('old', age)):
        if not w: continue
        for mu, wm in (('averagemuscle', 1 - max(0, 2 * muscle - 1)), ('maxmuscle', max(0, 2 * muscle - 1))):
            for gr, wg in (('minweight', max(0, 1 - 2 * gras)), ('averageweight', 1 - abs(2 * gras - 1)), ('maxweight', max(0, 2 * gras - 1))):
                if w * wm * wg: V += w * wm * wg * cible(f'macrodetails/universal-{s}-{a}-{mu}-{gr}')
    for n, w in plus.items(): V += w * cible(n)
    return V / 10 * [-1, 1, -1]  # en mètres, l'avant regarde -Z
tri = lambda F: np.array([t for f in F for t in ([[f[0], f[1], f[2]], [f[0], f[2], f[3]]] if len(f) == 4 else [f])])
def normales(V, T): n = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]); N = np.zeros_like(V); [np.add.at(N, T[:, k], n) for k in range(3)]; return N / np.maximum(1e-12, np.linalg.norm(N, axis=1, keepdims=True))
corps = [(f, u) for g, f, u in faces if g == 'body']; Tc = tri([f for f, _ in corps]); Tu = tri([u for _, u in corps])
bin_, idx = bytearray(), {}
def range_(nom, a, t):
    while len(bin_) % 4: bin_.append(0)
    a = np.asarray(a); idx[nom] = [len(bin_), int(a.size), t]; bin_.extend(a.astype({'s': '<i2', 'u': '<u2', 'b': 'i1'}[t]).tobytes())
# ================= TÊTES
wT = poids(*fils('head')) + poids('neck01', 'neck02', 'neck03'); garde = (wT[Tc].min(1) > .25); Ft, Fu = Tc[garde], Tu[garde]
cles, inv = np.unique(np.stack([Ft.ravel(), Fu.ravel()], 1), axis=0, return_inverse=True); inv = inv.ravel(); vi, ui = cles[:, 0], cles[:, 1]; uv = UV[ui]; u0, u1 = uv.min(0) - .004, uv.max(0) + .004; cote = (u1 - u0).max(); uvn = (uv - u0) / cote
range_('tetes.f', inv, 'u'); range_('tetes.uv', np.round(uvn * 65535), 'u')
mag = lambda *n: (lambda m: m / m.max())(np.max([np.linalg.norm(cible(x), axis=1) for x in n], 0)); lev = np.maximum(mag('mouth/mouth-upperlip-volume-incr'), mag('mouth/mouth-lowerlip-volume-incr')); ore = np.maximum(mag('ears/l-ear-scale-incr'), mag('ears/r-ear-scale-incr')) ** .3 > .3
E = 'macrodetails'; C, A, N = 'caucasian', 'asian', 'african'; M, F = 'male', 'female'
GENS = { # sexe, origines, âge, muscle, gras, traits | peau, poil, barbe rase, rides
 'suzu': (F, {A: 1}, 0, .5, .42, {}, 0xe2b496, 0x0c0c10, 0, 0), 'basile': (M, {N: 1}, .32, .9, .68, {'chin/chin-width-incr': .5}, 0x6a4230, 0x2a2624, .8, .5),
 'maelle': (F, {C: 1}, .04, .5, .45, {'nose/nose-scale-vert-incr': .15}, 0xe0b094, 0x7a3416, 0, .05), 'pavel': (M, {C: 1}, .42, .6, .45, {'nose/nose-hump-incr': .5}, 0xc89478, 0x5a4e44, .9, .85),
 'tarek': (M, {N: .75, C: .25}, .03, .9, .5, {}, 0x7a4830, 0x1c1614, .5, .1), 'ivo': (M, {A: .5, C: .5}, .05, .5, .25, {'cheek/l-cheek-bones-incr': .5, 'cheek/r-cheek-bones-incr': .5}, 0xd0b890, 0x14100e, .3, .15),
 'naia': (F, {N: .45, C: .55}, .06, .6, .42, {}, 0xc89478, 0xe4e2dc, 0, .05), 'oren': (M, {C: 1}, .12, .85, .5, {'chin/chin-width-incr': .4}, 0xc89070, 0x4a3426, .9, .3),
 'juno': (F, {A: .35, N: .25, C: .4}, .03, .5, .42, {}, 0xa87050, 0x18161a, 0, .05), 'varn': (M, {C: 1}, .3, .9, .45, {'chin/chin-prominent-incr': .5, 'head/head-square': .5}, 0xd0a088, 0x4a4040, .7, .6),
 'orsene': (F, {N: .8, C: .2}, .28, .6, .45, {}, 0x8a5236, 0x1a100c, 0, .4), 'sirrah': (F, {N: 1}, .08, .6, .4, {}, 0x6a3e28, 0x0e0a08, 0, .1),
 'nour': (F, {C: .6, N: .15, A: .25}, .1, .5, .45, {}, 0xc98a62, 0x1a1210, 0, .15), 'alma': (F, {C: 1}, .5, .4, .5, {}, 0xc69a80, 0x6a625c, 0, .9), 'sol': (M, {N: .6, C: .4}, .02, .5, .4, {}, 0x8f5a3a, 0x120c0a, .15, .05),
 # les visages des soldats : à la fin, pour que les autres ne changent pas
 'rolf': (M, {C: 1}, .18, .9, .5, {'chin/chin-width-incr': .7, 'head/head-square': .6}, 0xd2a48a, 0x6a4a30, .75, .35), 'dax': (M, {N: .9, A: .1}, .12, .85, .45, {'cheek/l-cheek-bones-incr': .3, 'cheek/r-cheek-bones-incr': .3}, 0x5e3a26, 0x14100e, .45, .2),
 'kell': (F, {C: .8, A: .2}, .1, .6, .4, {'cheek/l-cheek-bones-incr': .4, 'cheek/r-cheek-bones-incr': .4}, 0xd8a890, 0x8a6a48, 0, .15), 'yara': (F, {A: .4, N: .3, C: .3}, .08, .6, .45, {}, 0x9a6444, 0x1a1210, 0, .1),
 'bram': (M, {C: .8, N: .2}, .45, .8, .6, {'nose/nose-hump-incr': .4}, 0xb8805e, 0x4a4642, .9, .8), 'sento': (M, {A: 1}, .1, .7, .4, {'head/head-square': .3}, 0xdab08e, 0x100e0e, .35, .15) }
L = 1024; lin = lambda h: (np.array([h >> 16 & 255, h >> 8 & 255, h & 255]) / 255.) ** 2.2; B = lambda d, r: np.exp(-(d / r) ** 2); sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def etaler(att): # chaque point de la peau dans l'image, avec sa valeur interpolée
    I = np.zeros((L, L, att.shape[1]), 'f4'); Z = np.zeros((L, L), bool)
    for t in inv.reshape(-1, 3):
        p = uvn[t] * L; x0, y0 = np.floor(p.min(0)).astype(int) - 1; x1, y1 = np.ceil(p.max(0)).astype(int) + 1; X, Y = np.meshgrid(np.arange(max(0, x0), min(L, x1)) + .5, np.arange(max(0, y0), min(L, y1)) + .5); d = (p[1, 0] - p[0, 0]) * (p[2, 1] - p[0, 1]) - (p[2, 0] - p[0, 0]) * (p[1, 1] - p[0, 1])
        if abs(d) < 1e-9 or not X.size: continue
        b = ((X - p[0, 0]) * (p[2, 1] - p[0, 1]) - (p[2, 0] - p[0, 0]) * (Y - p[0, 1])) / d; c = ((p[1, 0] - p[0, 0]) * (Y - p[0, 1]) - (X - p[0, 0]) * (p[1, 1] - p[0, 1])) / d; m = (b > -.03) & (c > -.03) & (b + c < 1.03); yy, xx = (Y[m] - .5).astype(int), (X[m] - .5).astype(int); I[yy, xx] = att[t[0]] * (1 - b[m] - c[m])[:, None] + att[t[1]] * b[m][:, None] + att[t[2]] * c[m][:, None]; Z[yy, xx] = True
    return I, Z
def grain(s, n=1): g = cv2.GaussianBlur(rng.standard_normal((L, L)).astype('f4'), (0, 0), s); return g / g.std()
infos = {}
for nom, (sx, eth, age, mu, gr, plus, peau, poil, barbe, rides) in GENS.items():
    V = personne(sx, eth, age, mu, gr, plus); oe = {g: np.unique([v for G, f, _ in faces if G == f'helper-{g}-eye' for v in f]) for g in 'lr'}; c = {g: (V[o].max(0) + V[o].min(0)) / 2 for g, o in oe.items()}; r = float((V[oe['l']].max(0) - V[oe['l']].min(0)).max() / 2)
    m = (c['l'] + c['r']) / 2; ech = .0325 / abs(c['l'][0] - c['r'][0]) * 2; ech = ech * .5 + .5 * 1.03; P = lambda q: (q - m) * ech + [0, .1635, 0]; Vt = P(V); zoff = -.1085 - Vt[vi][np.abs(Vt[vi][:, 1] - .19) < .02][:, 2].min(); Vt[:, 2] += zoff; ce = P(c['r']) + [0, 0, zoff]; n = normales(V, Tc)
    # table des rayons, oreilles à part : sert à poser cheveux et accessoires sur le vrai crâne
    na, ne = 96, 48; R = np.zeros((ne, na)); q = Vt - [0, .15, 0]; rr = np.linalg.norm(q, axis=1); az = np.arctan2(q[:, 0], -q[:, 2]); el = np.arcsin(q[:, 1] / rr)
    dirs = np.array([[np.sin((a + .5) / na * 2 * np.pi - np.pi) * np.cos((e + .5) / ne * np.pi - np.pi / 2), np.sin((e + .5) / ne * np.pi - np.pi / 2), -np.cos((a + .5) / na * 2 * np.pi - np.pi) * np.cos((e + .5) / ne * np.pi - np.pi / 2)] for e in range(ne) for a in range(na)])
    tt = Ft[~ore[Ft].any(1)]; a0, b0, c0 = q[tt[:, 0]], q[tt[:, 1]], q[tt[:, 2]]; e1, e2 = b0 - a0, c0 - a0
    for i, d in enumerate(dirs):
        h = np.cross(d, e2); de = (e1 * h).sum(1); de = np.where(np.abs(de) < 1e-12, 1e-12, de); f = 1 / de; s = -a0; u = f * (s * h).sum(1); w = np.cross(s, e1); v = f * (w @ d); t = f * (e2 * w).sum(1); ok = (u >= -.001) & (v >= -.001) & (u + v <= 1.001) & (t > .02); R[i // na, i % na] = t[ok].max() if ok.any() else 0
    for _ in range(40): z = R == 0; k = cv2.blur(np.where(z, 0, 1.).astype('f4'), (3, 3)); b_ = cv2.blur(R.astype('f4'), (3, 3)); R = np.where(z & (k > 0), b_ / np.maximum(k, 1e-6), R)
    range_(nom + '.p', np.round(Vt[vi] * 1e5), 's'); range_(nom + '.n', np.round(n[vi] * 127), 'b'); range_(nom + '.r', np.round(R * 1e5), 's')
    infos[nom] = dict(oeil=[round(float(x), 5) for x in ce], r=round(r * ech, 5))
    # ---- la peau
    att = np.concatenate([Vt[vi], lev[vi][:, None], ore[vi][:, None].astype(float)], 1); I, Z = etaler(att); x, y, z, le, oo = [I[..., k] for k in range(5)]; X = np.abs(x); av = sm(.0, -.05, z) * Z; ey = ce[1]; ex = abs(ce[0]); bou = lev > .5; pb = Vt[np.where(bou)[0]]; yb = pb[pb[:, 2] < pb[:, 2].min() + .02][:, 1].mean(); yn = yb + .021
    base = lin(peau); som = 1 - np.dot(base, [.3, .59, .11]) ** .5; col = np.ones((L, L, 3), 'f4') * base; rouge = np.array([1.1, .78, .74]); g1, g2, g3 = grain(60), grain(14), grain(3.2)
    col *= (1 + .045 * g1 + .035 * g2 + .03 * g3)[..., None]
    def vers(k, mult): col[:] = col * (1 + np.clip(k, 0, 1)[..., None] * (np.asarray(mult) - 1))
    vers(.42 * av * (B(X - .042, .015) * B(y - (ey - .036), .016) + B(x, .014) * B(y - (yn + .012), .014) * 1.1) + .5 * oo + .2 * B(y - (yb - .03), .012) * B(x, .02) * av, rouge)
    vers(.75 * av * B(np.hypot((X - ex) / 1.35, y - ey + .002), .014), [.72, .6, .6]); vers(.3 * av * B(y - (ey - .017), .005) * B(X - ex + .004, .013), [.72, .66, .74])
    vers(av * B(X - .0075, .0042) * B(y - (yn + .002), .003), [.35, .22, .2])
    if som < .75: tac = (cv2.GaussianBlur((rng.random((L, L)) > .9988).astype('f4'), (0, 0), 1.5) * 9).clip(0, 1); vers(tac * av * (.55 if sx == F else .3), [.72, .55, .45])
    if rides: # ombres douces du temps : front, pattes d'oie, sillons
        si = B(X - (.022 + (yn + .012 - y) * .42), .0032) * sm(yb - .016, yb, y) * sm(yn + .018, yn + .004, y); fr = sum(B(y - (ey + h + .004 * np.cos(x * 40)), .0011) for h in (.046, .056, .066)) * B(x, .036); po = sum(B(y - ey - (X - ex - .02) * k, .0009) for k in (-.5, 0, .5)) * sm(ex + .017, ex + .022, X) * sm(ex + .036, ex + .026, X); ri = av * (si + .8 * fr + po); vers(ri * .55 * rides, [.62, .5, .48])
    else: ri = 0 * x
    kl = sm(.28, .62, le); bl = base * [1.0, .58, .56] * (.86 if sx == M else .8); bl = bl * (1.0 if som > .5 else .95); col = col * (1 - kl[..., None] * .8) + bl * kl[..., None] * .8; vers(av * B(y - yb, .0011) * B(x, .022) * (le > .1), [.32, .22, .22])
    pc = lin(poil); poils = np.zeros((L, L), 'f4'); fil = cv2.GaussianBlur(rng.standard_normal((L, L)).astype('f4'), (0, 0), .7); fil = (fil / fil.std())
    ys = ey + .0215 + .006 * np.sin(np.clip((X - .012) / .045, 0, 1) * 2.5) - .004 * np.clip((X - .035) / .02, 0, 1); ep = (.0044 if sx == M else .003) * (1 - .55 * np.clip((X - .012) / .043, 0, 1)); so = av * sm(.008, .0135, X) * sm(.058, .048, X) * B(y - ys, ep); pcs = pc if poil < 0xc0c0c0 else lin(0x8a8078); ks = np.clip(so * (1.05 + .45 * fil), 0, .93); col = col * (1 - ks[..., None]) + pcs * .7 * ks[..., None]
    if barbe: zo = av * np.maximum(sm(yb + .02, yb + .008, y) * sm(yb + .003, yb + .007, y) * B(x, .034), np.maximum(sm(yb - .008, yb - .016, y), sm(.034, .052, X) * sm(ey - .03, ey - .045, y))) * sm(.02, .045, y) * (1 - kl); pt = np.clip(.42 + .4 * fil, 0, 1); kb = zo * barbe * (.35 + .5 * pt); col = col * (1 - kb[..., None]) + pc * .8 * kb[..., None] + col * 0
    else: zo = 0 * x
    # bord des paupières et cils
    d = np.hypot((X - ex) / 1.12, (y - ey) * 1.0); vers(av * B(y - (ey + .0062), .0016) * sm(.0165, .012, np.abs(X - ex)) * .8, [.25, .18, .16])
    img = np.where(Z[..., None], col, 0).astype('f4'); msk = Z.astype('f4')
    for _ in range(12): k = cv2.blur(msk, (3, 3)); e = cv2.blur(img, (3, 3)) / np.maximum(k, 1e-6)[..., None]; v = (msk == 0) & (k > 0); img[v] = e[v]; msk[v] = 1
    img[msk == 0] = base; o8 = (np.clip(img, 0, 1) ** (1 / 2.2) * 255 + .5).astype('uint8')[::-1, :, ::-1]; cv2.imwrite(f'{S}/{nom}.webp', cv2.resize(o8, (768, 768), interpolation=cv2.INTER_AREA), [cv2.IMWRITE_WEBP_QUALITY, 86])
    if nom in ('maelle', 'pavel'): # relief : pores, plis des lèvres, rides ; un jeune et un âgé suffisent
        po_ = cv2.GaussianBlur(rng.standard_normal((L, L)).astype('f4'), (0, 0), 1.1) * 2.2 + grain(2.4) * .45; h = po_ * .5 * (1 - .5 * kl) + kl * np.sin(x * 2600 + 2 * grain(9)) * .55 - ri * 5 * (rides > .3); h = np.where(Z, h, 0).astype('f4'); h = cv2.GaussianBlur(h, (0, 0), .8); gx = cv2.Sobel(h, cv2.CV_32F, 1, 0) / 8; gy = cv2.Sobel(h, cv2.CV_32F, 0, 1) / 8; q3 = np.dstack([-gx, -gy, np.ones_like(gx) * 1.0]); q3 /= np.linalg.norm(q3, axis=2, keepdims=True); cv2.imwrite(f"{S}/relief_{'jeune' if nom == 'maelle' else 'age'}.webp", cv2.resize(((q3 * .5 + .5) * 255).astype('uint8')[::-1, :, ::-1], (768, 768), interpolation=cv2.INTER_AREA), [cv2.IMWRITE_WEBP_QUALITY, 88])
# ================= CORPS : chaque morceau pend vers le bas depuis son articulation, côté extérieur en +X (côté droit)
def tourner(a, b): a, b = a / np.linalg.norm(a), b / np.linalg.norm(b); v = np.cross(a, b); c = a @ b; K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3) + K + K @ K / (1 + c)
def axe(k, t): k = k / np.linalg.norm(k); K = np.array([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]]); return np.eye(3) + np.sin(t) * K + (1 - np.cos(t)) * K @ K
def ecrire(nom, P, mask):
    t = Tc[mask[Tc].all(1)]; u, i = np.unique(t, return_inverse=True); n = normales(P, Tc); range_(nom + '.f', i.ravel(), 'u'); range_(nom + '.p', np.round(P[u] * 3e4), 's'); range_(nom + '.n', np.round(n[u] * 127), 'b'); infos[nom] = [round(float(x), 4) for x in (*P[u].min(0), *P[u].max(0))]; print(nom, len(u), infos[nom])
for s_, sx, mu in (('h', M, .85), ('f', F, .6)):
    V = personne(sx, {C: .6, N: .2, A: .2}, .05, mu, .45); J = {b: art(V, b) for b in sk['bones']}; g = '.R'
    for nom, a, b, os_, lo in (('bras', 'upperarm01', 'lowerarm01', ('shoulder01', 'upperarm01', 'upperarm02', 'lowerarm01'), .3), ('avant', 'lowerarm01', 'wrist', ('upperarm02', 'lowerarm01', 'lowerarm02', 'wrist'), .3), ('cuisse', 'upperleg01', 'lowerleg01', ('pelvis', 'upperleg01', 'upperleg02', 'lowerleg01'), .37), ('tibia', 'lowerleg01', 'foot', ('upperleg02', 'lowerleg01', 'lowerleg02', 'foot'), .41)):
        d = J[b + g] - J[a + g]; l = np.linalg.norm(d); P = (V - J[a + g]) @ tourner(d, np.array([0, -1., 0])).T * (lo / l); P[:, 0] *= l / lo; P[:, 2] *= l / lo; w = poids(*[o + g for o in os_]); mk = (w > .5) & (P[:, 1] < .06) & (P[:, 1] > -lo - .045); ecrire(f'{s_}.{nom}', P, mk)
    # la main : doigts repliés comme pour tenir une arme
    for nm, C1, pc in (('main', {1: .5, 2: .75, 3: .55}, .22), ('poing', {1: .95, 2: 1.2, 3: .75}, .38)):
        Pm = V.copy(); ax0 = J['finger5-1' + g] - J['finger2-1' + g]
        for f in range(1, 6):
            for j in (3, 2, 1):
                b = f'finger{f}-{j}{g}'; bs = [x for x in fils(b)]; w = np.minimum(1, poids(*bs))[:, None]; k = ax0 if f > 1 else J['finger2-1' + g] - J['finger1-1' + g]; ang = C1[j] if f > 1 else pc; R1 = axe(k, -ang); Pm = Pm * (1 - w) + ((Pm - J[b]) @ R1.T + J[b]) * w
        y_ = J['wrist' + g] - J['finger3-1' + g]; y_ /= np.linalg.norm(y_); z_ = ax0 - (ax0 @ y_) * y_; z_ /= np.linalg.norm(z_); x_ = np.cross(y_, z_); P = (Pm - J['wrist' + g]) @ np.stack([x_, y_, z_]).T; w = poids(*fils('wrist' + g)) + W['lowerarm02' + g]; ecrire(f'{s_}.{nm}', P, (w > .5) & (P[:, 1] < .05))
    tr = poids('spine01', 'spine02', 'spine03', 'spine04', 'spine05', 'root', 'breast.L', 'breast.R', 'clavicle.L', 'clavicle.R', 'shoulder01.L', 'shoulder01.R', 'pelvis.L', 'pelvis.R', 'neck01'); o = J['spine05']; o = np.array([0, (J['upperleg01.R'][1]), J['upperleg01.R'][2]]); ecrire(f'{s_}.torse', V - o, tr > .5); infos[f'{s_}.ep'] = [round(float(x), 4) for x in (J['upperarm01.R'] - o)]; infos[f'{s_}.hx'] = round(float(abs(J['upperleg01.R'][0])), 4)
json.dump(__import__('base64').b64encode(bin_).decode(), open(S + '/corps_points.json', 'w')); json.dump(dict(idx=idx, infos=infos), open(S + '/corps.json', 'w'), separators=(',', ':')); print(len(bin_) // 1024, 'Ko', len(vi), 'points par tête', infos['maelle'], infos['basile'])
