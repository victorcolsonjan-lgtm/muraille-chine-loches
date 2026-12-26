"""Soleil et Nuit : l'univers en une fois dans Blender (4.2 ou plus récent).
Ouvrir l'onglet Scripting, coller ce fichier, Exécuter. Ou : blender -b -P univers_blender.py
6 mondes, une flotte et son portail temporel, une passerelle, 17 personnages animés (déplacement, esquive, impact)."""
import bpy, bmesh, math, random
from mathutils import Vector, Matrix, Euler, noise

EXPORT_GLB = ""      # exemple : "/tmp/univers.glb"
GRAINE = 42
R = random.Random(GRAINE)
rad = math.radians

# ------------------------------------------------------------------ outils
def vider():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def collection(nom, parent=None):
    c = bpy.data.collections.new(nom); (parent or bpy.context.scene.collection).children.link(c); return c

class Noeuds:
    """Petit atelier pour écrire une matière en quelques lignes."""
    def __init__(s, nom):
        s.m = bpy.data.materials.new(nom); s.m.use_nodes = True; s.t = s.m.node_tree; s.t.nodes.clear(); s.sortie = s.n('OutputMaterial')
    def n(s, genre, **v):
        q = s.t.nodes.new('ShaderNode' + genre)
        for k, x in v.items():
            if k.startswith('_'): q.inputs[k[1:].replace('_', ' ')].default_value = x
            else: setattr(q, k, x)
        return q
    def lien(s, a, b): s.t.links.new(a, b)
    def fin(s, surface): s.lien(surface, s.sortie.inputs['Surface']); return s.m
    def maths(s, op, a, b=None, borne=False):
        q = s.n('Math', operation=op, use_clamp=borne)
        for i, v in enumerate((a, b)):
            if v is None: continue
            if isinstance(v, (int, float)): q.inputs[i].default_value = v
            else: s.lien(v, q.inputs[i])
        return q.outputs[0]
    def bruit(s, coord, echelle, detail=8, rug=.6, dist=0.):
        q = s.n('TexNoise', _Scale=echelle, _Detail=detail, _Roughness=rug, _Distortion=dist); s.lien(coord, q.inputs['Vector']); return q.outputs[0]
    def rampe(s, entree, points):
        q = s.n('ValToRGB'); e = q.color_ramp.elements
        while len(e) < len(points): e.new(.5)
        for el, (p, c) in zip(e, points): el.position = p; el.color = (*c, 1) if len(c) == 3 else c
        s.lien(entree, q.inputs[0]); return q.outputs[0]

MATS = {}
def metal(nom, c, met=.75, rug=.42, usure=.5):
    if nom in MATS: return MATS[nom]
    k = Noeuds(nom); co = k.n('TexCoord').outputs['Object']; b = k.n('BsdfPrincipled', _Metallic=met)
    gros, fin = k.bruit(co, 2.3, 6), k.bruit(co, 19, 5, .7)
    k.lien(k.rampe(gros, [(.32, [x * .55 for x in c]), (.62, c), (.8, [min(1, x * 1.35 + .02) for x in c])]), b.inputs['Base Color'])
    k.lien(k.maths('ADD', k.maths('MULTIPLY', fin, usure), rug - usure * .5, True), b.inputs['Roughness'])
    bu = k.n('Bump', _Strength=.12, _Distance=.02); k.lien(fin, bu.inputs['Height']); k.lien(bu.outputs[0], b.inputs['Normal'])
    MATS[nom] = k.fin(b.outputs[0]); return MATS[nom]

def lumiere(nom, c, f):
    if nom in MATS: return MATS[nom]
    k = Noeuds(nom); MATS[nom] = k.fin(k.n('Emission', _Color=(*c, 1), _Strength=f).outputs[0]); return MATS[nom]

class Forge:
    """On empile des formes dans un seul maillage : une matière et un os par pièce."""
    def __init__(s): s.bm = bmesh.new(); s.mats = []; s.poids = []
    def _fin(s, verts, mat, os, arrondi=0, lisse=False):
        fs = {f for v in verts for f in v.link_faces}
        if arrondi:
            es = list({e for f in fs for e in f.edges}); g = bmesh.ops.bevel(s.bm, geom=es, offset=arrondi, segments=2, affect='EDGES', profile=.6); fs |= set(g['faces']); fs = {f for f in fs if f.is_valid}
        if mat not in s.mats: s.mats.append(mat)
        i = s.mats.index(mat); vs = set()
        for f in fs: f.material_index = i; f.smooth = lisse; vs.update(f.verts)
        s.poids += [(v, os) for v in vs]
    def mat4(s, p, e, r): return Matrix.LocRotScale(Vector(p), Euler([rad(a) for a in r]), Vector(e))
    def boite(s, p, e, mat, r=(0, 0, 0), os=None, arrondi=0):
        v = bmesh.ops.create_cube(s.bm, size=1, matrix=s.mat4(p, e, r))['verts']; s._fin(v, mat, os, arrondi)
    def tube(s, p, r1, r2, h, mat, r=(0, 0, 0), os=None, n=20, e=(1, 1, 1)):
        v = bmesh.ops.create_cone(s.bm, cap_ends=True, segments=n, radius1=r1, radius2=r2, depth=h, matrix=s.mat4(p, e, r))['verts']; s._fin(v, mat, os, 0, True)
    def boule(s, p, e, mat, r=(0, 0, 0), os=None, n=20):
        v = bmesh.ops.create_uvsphere(s.bm, u_segments=n, v_segments=n * 2 // 3, radius=1, matrix=s.mat4(p, e, r))['verts']; s._fin(v, mat, os, 0, True)
    def tore(s, p, gr, pr, mat, r=(0, 0, 0), os=None, n=48, m=10):
        M = s.mat4(p, (1, 1, 1), r); g = [[s.bm.verts.new(M @ Vector(((gr + pr * math.cos(b)) * math.cos(a), (gr + pr * math.cos(b)) * math.sin(a), pr * math.sin(b)))) for b in (6.28319 * j / m for j in range(m))] for a in (6.28319 * i / n for i in range(n))]
        for i in range(n):
            for j in range(m): s.bm.faces.new((g[i][j], g[(i + 1) % n][j], g[(i + 1) % n][(j + 1) % m], g[i][(j + 1) % m]))
        s._fin([v for l in g for v in l], mat, os, 0, True)
    def sections(s, l, mat, n=10):
        """coque : liste de (y, demi-largeur, demi-hauteur, z)"""
        cer = [[s.bm.verts.new((w * math.copysign(abs(math.cos(a)) ** .62, math.cos(a)), y, z + h * math.copysign(abs(math.sin(a)) ** .8, math.sin(a)))) for a in (6.28319 * (i + .5) / n for i in range(n))] for y, w, h, z in l]
        for a, b in zip(cer, cer[1:]):
            for i in range(n): s.bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
        s.bm.faces.new(cer[0][::-1]); s.bm.faces.new(cer[-1]); s._fin([v for c in cer for v in c], mat, None)
    def maille(s, nom):
        s.bm.verts.index_update(); g = {}
        for v, os in s.poids:
            if os and v.is_valid: g.setdefault(os, set()).add(v.index)
        bmesh.ops.recalc_face_normals(s.bm, faces=s.bm.faces); me = bpy.data.meshes.new(nom); s.bm.to_mesh(me); s.bm.free()
        for m in s.mats: me.materials.append(m)
        me['os'] = 1; return me, g

def objet(nom, me, col, p=(0, 0, 0), r=(0, 0, 0), e=1):
    o = bpy.data.objects.new(nom, me); o.location = p; o.rotation_euler = [rad(a) for a in r]; o.scale = (e,) * 3 if isinstance(e, (int, float)) else e; col.objects.link(o); return o

# ------------------------------------------------------------------ 1. six mondes
#        nom         creux              milieu             sommet             lueur             force échelle rugosité anneau air
MONDES = [('Glace', (.02, .10, .24), (.24, .52, .74), (.90, .97, 1.), (.10, .55, 1.), 1.6, .30, .28, (.75, .86, 1.), (.45, .75, 1.)),
          ('Magma', (.010, .006, .006), (.055, .028, .022), (.20, .12, .09), (1., .16, .015), 6, .34, .85, None, (1., .30, .10)),
          ('Ocean', (.004, .03, .10), (.01, .14, .24), (.22, .30, .12), (.02, 1., .70), .9, .26, .22, None, (.20, .55, 1.)),
          ('Toxique', (.05, .07, .01), (.24, .27, .04), (.74, .72, .24), (.45, 1., .08), 3.0, .28, .7, None, (.62, 1., .20)),
          ('Cristal', (.07, .03, .20), (.36, .20, .74), (.90, .78, 1.), (.65, .32, 1.), 1.6, .60, .08, (.80, .62, 1.), (.62, .42, 1.)),
          ('Forteresse', (.012, .013, .017), (.09, .09, .10), (.26, .23, .21), (1., .34, .06), 9, .5, .5, (.55, .40, .30), (1., .28, .12))]

def matiere_monde(nom, c0, c1, c2, lu, force, ech, rug):
    k = Noeuds('Monde ' + nom); co = k.n('TexCoord').outputs['Object']; b = k.n('BsdfPrincipled', _Roughness=rug, _Metallic=.6 if nom == 'Forteresse' else 0)
    if nom in ('Cristal', 'Forteresse', 'Glace'):
        v = k.n('TexVoronoi', _Scale=ech * (2.4 if nom == 'Forteresse' else 1.1), feature='DISTANCE_TO_EDGE', distance='EUCLIDEAN'); v2 = k.n('TexVoronoi', _Scale=ech * (2.4 if nom == 'Forteresse' else 1.1), feature='F1')
        if nom == 'Forteresse':
            br = [k.n('TexBrick', _Scale=s, _Mortar_Size=.03, offset=.5) for s in (1.3, 4.6)]
            for q in br: k.lien(co, q.inputs['Vector']); q.inputs['Color1'].default_value = (.15,) * 3 + (1,); q.inputs['Color2'].default_value = (.95,) * 3 + (1,); q.inputs['Mortar'].default_value = (0, 0, 0, 1)
            h = k.maths('ADD', k.maths('MULTIPLY', br[0].outputs[0], .55), k.maths('MULTIPLY', br[1].outputs[0], .45))
            sx = k.n('SeparateXYZ'); k.lien(co, sx.inputs[0]); tr = k.maths('LESS_THAN', k.maths('ABSOLUTE', sx.outputs[2]), .32); fen = k.maths('GREATER_THAN', k.bruit(co, 9, 2), .63); br = k.maths('GREATER_THAN', k.bruit(co, .22, 7), .64); l = k.maths('ADD', k.maths('MULTIPLY', fen, .35), k.maths('ADD', tr, k.maths('MULTIPLY', br, k.maths('GREATER_THAN', k.bruit(co, 1.4, 8), .55))), True)
        else:
            k.lien(co, v.inputs['Vector']); k.lien(co, v2.inputs['Vector']); fente = k.maths('SMOOTH_MIN', k.maths('MULTIPLY', v.outputs[0], 7), 1.); h = k.maths('ADD', k.maths('MULTIPLY', fente, .5), k.maths('MULTIPLY', k.bruit(co, ech * 5, 9), .6)); l = k.maths('SUBTRACT', 1, k.maths('MULTIPLY', v.outputs[0], 26), True)
            if nom == 'Cristal': sc = k.n('SeparateColor'); k.lien(v2.outputs['Color'], sc.inputs[0]); h = k.maths('ADD', k.maths('MULTIPLY', h, .5), k.maths('MULTIPLY', sc.outputs[0], .5))
    else:
        h = k.bruit(co, ech, 13, .62, .6); fil = k.bruit(co, ech * 1.6, 12, .7, 1.2)
        l = k.maths('MULTIPLY', k.maths('SUBTRACT', .055, k.maths('ABSOLUTE', k.maths('SUBTRACT', fil, .5))), 20, True)
        l = k.maths('MULTIPLY', l, k.maths('LESS_THAN', h, .5 if nom == 'Ocean' else .56))
    k.lien(k.rampe(h, [(.34, c0), (.52, c1), (.68, c2)]), b.inputs['Base Color'])
    if nom in ('Ocean', 'Toxique'):  # nuages
        nu = k.rampe(k.bruit(co, ech * 1.3, 13, .62, 1.6), [(.52, (0, 0, 0)), (.70, (1, 1, 1))]); mx = k.n('Mix', data_type='RGBA'); k.lien(nu, mx.inputs[0]); k.lien(b.inputs['Base Color'].links[0].from_socket, mx.inputs[6]); mx.inputs[7].default_value = (.92, .95, 1, 1) if nom == 'Ocean' else (.80, .84, .32, 1); k.lien(mx.outputs[2], b.inputs['Base Color'])
    b.inputs['Emission Color'].default_value = (*lu, 1); k.lien(k.maths('MULTIPLY', l, force), b.inputs['Emission Strength'])
    bu = k.n('Bump', _Strength=.7, _Distance=.5); k.lien(h, bu.inputs['Height']); k.lien(bu.outputs[0], b.inputs['Normal']); return k.fin(b.outputs[0])

def matiere_air(nom, c):
    k = Noeuds('Air ' + nom); lw = k.n('LayerWeight', _Blend=.32); f = k.maths('POWER', k.maths('SUBTRACT', 1, k.maths('ABSOLUTE', k.maths('SUBTRACT', k.maths('MULTIPLY', lw.outputs['Facing'], 1.3), .85))), 7); em = k.n('Emission', _Color=(*c, 1)); k.lien(k.maths('MULTIPLY', f, .9), em.inputs[1]); ad = k.n('AddShader'); k.lien(em.outputs[0], ad.inputs[0]); k.lien(k.n('BsdfTransparent').outputs[0], ad.inputs[1]); return k.fin(ad.outputs[0])

def matiere_anneau(nom, c, r):
    k = Noeuds('Anneau ' + nom); co = k.n('TexCoord').outputs['Object']; ln = k.n('VectorMath', operation='LENGTH'); k.lien(co, ln.inputs[0]); cx = k.n('CombineXYZ'); k.lien(k.maths('MULTIPLY', ln.outputs['Value'], 5 / r * 2), cx.inputs[0]); a = k.rampe(k.bruit(cx.outputs[0], 2.2, 9, .75), [(.40, (0, 0, 0)), (.62, (1, 1, 1))])
    d = k.n('BsdfDiffuse', _Color=(*c, 1)); mx = k.n('MixShader'); k.lien(a, mx.inputs[0]); k.lien(k.n('BsdfTransparent').outputs[0], mx.inputs[1]); k.lien(d.outputs[0], mx.inputs[2]); return k.fin(mx.outputs[0])

def mondes(col):
    places = [(-76, 250, 41, 12), (-51, 225, 17, 6.5), (-24, 262, 36, 17), (24, 262, 47, 6.5), (88, 250, 44, 8.5), (57, 240, 27, 12.5)]
    for (nom, c0, c1, c2, lu, f, ech, rug, an, air), (x, y, z, r) in zip(MONDES, places):
        F = Forge(); m = matiere_monde(nom, c0, c1, c2, lu, f, ech * 1., rug); v = bmesh.ops.create_uvsphere(F.bm, u_segments=96, v_segments=64, radius=9)['verts']
        for q in v:
            n = q.co.normalized(); q.co += n * (noise.fractal(n * 2.2 + Vector((r, 0, 0)), 1., 2., 6) * (.10 if nom != 'Forteresse' else .02) * 1.4)
        F._fin(v, m, None, 0, True); o = objet('Monde ' + nom, F.maille(nom)[0], col, (x, y, z), (12, 8, R.uniform(0, 360)), r / 9)
        A = Forge(); A.boule((0, 0, 0), (9.5,) * 3, matiere_air(nom, air), n=64); q = objet('Air ' + nom, A.maille('air')[0], col, (x, y, z), e=r / 9); q.visible_shadow = False
        if an:
            bm = bmesh.new(); N = 128; l = [[bm.verts.new((rr * math.cos(6.28319 * i / N), rr * math.sin(6.28319 * i / N), 0)) for i in range(N)] for rr in (12.2, 20.5)]; [bm.faces.new((l[0][i], l[0][(i + 1) % N], l[1][(i + 1) % N], l[1][i])) for i in range(N)]; me = bpy.data.meshes.new('Anneau ' + nom); bm.to_mesh(me); bm.free(); me.materials.append(matiere_anneau(nom, an, 9)); objet('Anneau ' + nom, me, col, (x, y, z), (22, -16 if nom != 'Cristal' else 24, 0), r / 9)
        o.keyframe_insert('rotation_euler', frame=1); o.rotation_euler.z += rad(9); o.keyframe_insert('rotation_euler', frame=240)

# ------------------------------------------------------------------ 2. la guerre et la faille temporelle
def geant(nom, coque, sombre, feu, vitre, graine):
    r = random.Random(graine); F = Forge(); l = [(-5, 1.0, .55, 0), (-4.2, 1.25, .72, 0), (-1, 1.15, .62, 0), (2.2, .85, .42, 0), (4.4, .5, .24, -.05), (6, .10, .07, -.1)]; F.sections(l, coque, 14)
    for i in range(130):  # tourelles, trappes, blocs : la coque est couverte
        y = r.uniform(-4.6, 4.2); k = max(.25, 1 - max(0, y + 1) / 7.5); w = 1.15 * k; x = r.uniform(-w, w) * .82; h = .62 * k * (1 - (x / w) ** 4) ** .5; s = r.choice((1, 1, -1)); F.boite((x, y, s * h), (r.uniform(.05, .3), r.uniform(.08, .6), r.uniform(.04, .2)), r.choice((coque, sombre, sombre)), arrondi=0)
    for i, (y, e) in enumerate(((-3.2, 1), (-2.5, .7))): F.boite((0, y, .95 + i * .35), (.75 * e, .85 * e, .62), coque, arrondi=.05); F.boite((0, y + .43 * e, 1.02 + i * .35), (.6 * e, .03, .07), vitre)
    F.tube((0, -3.1, 1.85), .02, .01, .9, sombre); F.tube((.12, -2.8, 1.75), .015, .008, .6, sombre)
    for s in (-1, 1):
        for i in range(26): F.boite((s * (1.19 - .012 * i * (i > 14)), -4 + i * .22, r.choice((-.12, .02, .16))), (.03, r.uniform(.05, .16), .03), vitre)
        F.boite((s * 1.35, -2.6, -.1), (.5, 2.6, .3), coque, arrondi=.06); F.tube((s * 1.45, -4.2, -.1), .26, .34, .9, sombre, (90, 0, 0)); F.tube((s * 1.45, -4.68, -.1), .24, .24, .06, feu, (90, 0, 0))
        for y in (-1.6, .2, 1.8): F.boule((s * .55, y, .55 - .06 * y), (.17, .17, .12), sombre, n=12); F.tube((s * .55, y + .3, .6 - .06 * y), .025, .02, .5, sombre, (90, 0, 0), n=8)
    for x in (-.5, 0, .5): F.tube((x, -5.05, 0), .22, .30, .5, sombre, (90, 0, 0)); F.tube((x, -5.28, 0), .2, .2, .06, feu, (90, 0, 0))
    return F.maille(nom)[0]

def chasseur(nom, coque, sombre, feu, vitre):
    F = Forge(); F.sections([(-1.1, .26, .2, 0), (-.4, .32, .24, 0), (.5, .22, .17, 0), (1.6, .04, .04, -.02)], coque, 12); F.boule((0, .35, .17), (.13, .36, .12), vitre, n=14)
    for s in (-1, 1): F.boite((s * .85, -.45, 0), (1.25, .55, .05), coque, (0, s * 9, s * -20), arrondi=.012); F.boite((s * 1.42, -.45, .1), (.05, .95, .34), sombre, arrondi=.012); F.tube((s * 1.42, .35, .1), .02, .015, .8, sombre, (90, 0, 0), n=8); F.tube((s * .3, -1.05, 0), .15, .19, .5, sombre, (90, 0, 0)); F.tube((s * .3, -1.3, 0), .14, .14, .05, feu, (90, 0, 0)); F.boite((s * .2, -.8, .27), (.03, .5, .3), coque, (0, s * 18, 0))
    return F.maille(nom)[0]

def faille(col, p, r):
    k = Noeuds('Faille'); co = k.n('TexCoord').outputs['Object']; sx = k.n('SeparateXYZ'); k.lien(co, sx.inputs[0]); an = k.maths('ARCTAN2', sx.outputs[1], sx.outputs[0]); ln = k.n('VectorMath', operation='LENGTH'); k.lien(co, ln.inputs[0]); q = ln.outputs['Value']
    t = k.n('Value'); t.outputs[0].default_value = 0; t.outputs[0].keyframe_insert('default_value', frame=1); t.outputs[0].default_value = 12; t.outputs[0].keyframe_insert('default_value', frame=240)
    ph = k.maths('ADD', k.maths('ADD', k.maths('MULTIPLY', an, 3), k.maths('MULTIPLY', k.maths('LOGARITHM', k.maths('MAXIMUM', q, .02), 2.718), 5)), k.maths('ADD', t.outputs[0], k.maths('MULTIPLY', k.bruit(co, 4, 8), 5))); br = k.maths('POWER', k.maths('MULTIPLY', k.maths('ADD', k.maths('SINE', ph), 1), .5), 3)
    co2 = k.maths('POWER', k.maths('SUBTRACT', 1, q, True), 3); f = k.maths('ADD', k.maths('MULTIPLY', br, 2.4), k.maths('MULTIPLY', co2, 9)); em = k.n('Emission'); k.lien(k.rampe(q, [(0, (1, .9, .75)), (.35, (1, .42, .12)), (1, (.55, .06, .04))]), em.inputs[0]); k.lien(f, em.inputs[1]); m = k.fin(em.outputs[0])
    F = Forge(); F.tube((0, 0, 0), 1, 1, .004, m, n=96); o = objet('Faille temporelle', F.maille('faille')[0], col, p, (78, 0, 14), r); F = Forge(); ac, lu = metal('Portail', (.10, .10, .12)), lumiere('Bord faille', (1, .45, .14), 14); F.tore((0, 0, 0), 1.0, .018, lu, n=128)
    for i in range(24):
        a = 6.28319 * i / 24; F.boite((1.09 * math.cos(a), 1.09 * math.sin(a), 0), (.10, .20, .13), ac, (0, 0, math.degrees(a)), arrondi=.01); F.boite((1.035 * math.cos(a), 1.035 * math.sin(a), 0), (.012, .10, .05), lu, (0, 0, math.degrees(a)))
    F.tore((0, 0, 0), 1.16, .03, ac, n=128); g = objet('Portail', F.maille('portail')[0], col, p, (78, 0, 14), r); g.keyframe_insert('rotation_euler', frame=1); g.rotation_euler.rotate_axis('Z', rad(60)); g.keyframe_insert('rotation_euler', frame=240)

def guerre(col):
    V = lumiere('Hublots', (1, .78, .45), 5); A = [metal('Coque claire', (.40, .43, .48)), metal('Coque creux', (.07, .08, .10)), lumiere('Moteurs bleus', (.12, .5, 1), 18), V]; B = [metal('Coque sombre', (.13, .11, .12)), metal('Coque rouille', (.20, .07, .04)), lumiere('Moteurs rouges', (1, .16, .03), 18), V]
    G = [geant('Géant A', *A, 3), geant('Géant B', *B, 8)]; C = [chasseur('Chasseur A', *A), chasseur('Chasseur B', *B)]
    faille(col, (11, 128, 19), 6.2)
    for i, (camp, p, r, e) in enumerate([(1, (9, 116, 18), (4, 0, 160), 1.0), (1, (30, 128, 27), (0, 6, 118), 1.5), (0, (-34, 118, 23), (0, -6, -76), 1.6), (0, (-14, 128, 10), (3, 0, -98), 1.2), (1, (40, 122, 13), (0, 12, 100), 1.3)]):
        o = objet(f'Géant {i}', G[camp], col, p, r, e); av = o.matrix_basis.to_3x3() @ Vector((0, 1, 0)); o.keyframe_insert('location', frame=1); o.location += av.normalized() * 14; o.keyframe_insert('location', frame=240)
    tir = [lumiere('Tir bleu', (.1, .5, 1), 30), lumiere('Tir rouge', (1, .12, .04), 30)]
    for i in range(34):
        camp = i % 2; y = R.uniform(48, 100); p = Vector((R.uniform(-.34, .34) * (y + 13), y, 3.2 + R.uniform(.02, .19) * (y + 13))); cap = R.uniform(-60, 60) + (90 if camp else -90); o = objet(f'Chasseur {i:02d}', C[camp], col, p, (R.uniform(-15, 15), R.uniform(-40, 40), cap), R.uniform(.8, 1.15)); av = (Euler([rad(0), 0, rad(cap)]).to_matrix() @ Vector((0, 1, 0)))
        for f, d in ((1, 0), (120, 26), (240, 52)): o.location = p + av * d + Vector((0, 0, math.sin(f * .02 + i) * 3)); o.keyframe_insert('location', frame=f)
        if i % 3 == 0: F = Forge(); F.tube((0, 0, 0), .05, .05, 2.6, tir[camp], (90, 0, 0), n=8); q = objet(f'Tir {i}', F.maille('tir')[0], col, p + av * 5, (0, 0, cap)); q.keyframe_insert('location', frame=1); q.location += av * 90; q.keyframe_insert('location', frame=60)
    k = Noeuds('Explosion'); co = k.n('TexCoord').outputs['Object']; em = k.n('Emission'); b = k.bruit(co, 1.6, 10, .7, 1); lw = k.n('LayerWeight', _Blend=.4); k.lien(k.rampe(b, [(.38, (.02, .006, .004)), (.48, (.45, .05, .006)), (.58, (1, .28, .04)), (.70, (1, .72, .32))]), em.inputs[0]); k.lien(k.maths('MULTIPLY', k.maths('POWER', b, 4), 38), em.inputs[1]); mx = k.n('MixShader'); k.lien(k.maths('ADD', lw.outputs['Facing'], k.maths('SUBTRACT', k.maths('SUBTRACT', .5, b), .1), True), mx.inputs[0]); k.lien(em.outputs[0], mx.inputs[1]); k.lien(k.n('BsdfTransparent').outputs[0], mx.inputs[2]); m = k.fin(mx.outputs[0])
    for i, (p, e) in enumerate([((27, 116, 25), 2.0), ((-24, 100, 19), 1.3), ((36, 100, 12), 1.0)]):
        F = Forge(); v = bmesh.ops.create_uvsphere(F.bm, u_segments=40, v_segments=26, radius=1)['verts']
        for q in v: q.co *= 1 + noise.fractal(q.co * 1.7 + Vector((i * 7, 0, 0)), 1, 2, 5) * .5
        F._fin(v, m, None, 0, True); o = objet(f'Explosion {i}', F.maille('boum')[0], col, p, e=e); s = o.scale.copy()
        for f, kk in ((1, .8), (60, 1.35), (110, .02), (150, .3), (240, 1.2)): o.scale = s * kk; o.keyframe_insert('scale', frame=f)

# ------------------------------------------------------------------ 3. la passerelle
def passerelle(col):
    mur, sol, acier, orange = metal('Mur', (.10, .12, .15), .6, .45), metal('Sol', (.055, .06, .07), .8, .34), metal('Acier', (.24, .26, .29), .9, .32), metal('Orange', (.55, .18, .03), .3, .5); bleu, chaud = lumiere('Néon', (.12, .62, 1), 9), lumiere('Plafonnier', (1, .82, .62), 7)
    k = Noeuds('Ecran'); co = k.n('TexCoord').outputs['Object']; br = k.n('TexBrick', _Scale=7, _Mortar_Size=.05); k.lien(co, br.inputs['Vector']); em = k.n('Emission'); mp = k.n('Mapping', _Scale=(1, 1, 5)); k.lien(co, mp.inputs[0]); k.lien(k.rampe(k.maths('MULTIPLY', k.bruit(mp.outputs[0], 5, 2), k.maths('SUBTRACT', 1.15, br.outputs[1])), [(.40, (.002, .02, .04)), (.58, (.01, .16, .30)), (.72, (.25, .80, 1))]), em.inputs[0]); em.inputs[1].default_value = 1.7; ecran = k.fin(em.outputs[0])
    F = Forge(); L, P0, P1, H = 12, -14, 16, 9
    for i in range(12):
        for j in range(15): F.boite((-L + 1 + i * 2, P0 + 1 + j * 2, -.08 + R.choice((0, 0, .012))), (1.94, 1.94, .16), sol, arrondi=.02)
    for s in (-1, 1):
        for j in range(15):
            y = P0 + 1 + j * 2; F.boite((s * (L + .15), y, 1.1), (.4, 1.92, 2.2), mur, arrondi=.04); F.boite((s * (L + .05), y, 3.5), (.4, 1.92, 2.3), mur, arrondi=.04); F.boite((s * (L - .2), y, 6.1), (.4, 1.92, 2.6), mur, (0, s * -14, 0), arrondi=.04); F.boite((s * (L - .08), y, 2.28), (.08, 1.7, .06), bleu)
            if j % 3 == 0: F.boite((s * (L - .45), y - 1, 4), (.5, .34, 8.4), acier, (0, s * -5, 0), arrondi=.05)
            for q in range(3): F.boite((s * (L - .1), y + R.uniform(-.7, .7), R.uniform(.5, 4.2)), (.12, R.uniform(.1, .5), R.uniform(.08, .4)), R.choice((acier, mur, orange)))
        for z, r in ((7.6, .16), (7.95, .1), (.28, .09)): F.tube((s * (L - .75), 1, z), r, r, 30, acier, (90, 0, 0))
        F.boite((s * 6, 1, .10), (.10, 29, .02), bleu)
    for j in range(8): F.boite((0, P0 + 1 + j * 4, H), (24, .5, .55), acier, arrondi=.06)
    for x in (-7, 0, 7): F.boite((x, 1, H + .4), (6.2, 30, .2), mur); [F.boite((x, P0 + 3 + j * 4, H + .26), (2.6, .28, .08), chaud) for j in range(7)]
    for i in range(7): x = -12 + i * 4; F.boite((x, P1, 4.6), (.32, .5, 9.4), acier, (0, (i - 3) * 3, 0), arrondi=.05)
    F.boite((0, P1, .45), (25, .8, .9), acier, arrondi=.08); F.boite((0, P1, H - .2), (25, .8, .8), acier, arrondi=.08); F.boite((0, P1 - .1, .95), (24, .1, .05), bleu)
    F.boite((0, 6.2, .55), (21, 3.2, 1.1), mur, arrondi=.08); F.boite((0, 4.57, 1.0), (20.6, .06, .06), bleu)      # l'estrade des huit machines
    for i in range(3): F.boite((0, 4.3 - i * .35, .75 - i * .3), (3, .4, .3), acier, arrondi=.03)
    for i in range(7):                                                                                         # les consoles, face à la baie
        x = -9.6 + i * 3.2; F.boite((x, 12.6, .55), (2.3, .9, 1.1), mur, arrondi=.08); F.boite((x, 12.45, 1.2), (2.2, .9, .08), acier, (24, 0, 0), arrondi=.02); F.boite((x, 12.42, 1.26), (1.8, .6, .02), ecran, (24, 0, 0)); F.boite((x, 13.0, 1.85), (1.7, .06, .8), ecran, (-8, 0, 0)); [F.boite((x - .8 + q * .18, 12.05, 1.07), (.1, .08, .05), R.choice((chaud, bleu, orange)), (24, 0, 0)) for q in range(10)]
    for s in (-1, 1):                                                                                         # deux réacteurs, sur les côtés
        k2 = lumiere('Coeur', (.20, .75, 1), 6); F.tube((s * 10.2, 8.8, 4), .42, .42, 6.4, k2, n=32); F.tube((s * 10.2, 8.8, .7), 1.1, .8, 1.4, acier, n=32); F.tube((s * 10.2, 8.8, 7.4), .8, 1.1, 1.4, acier, n=32); [F.tore((s * 10.2, 8.8, 1.9 + q * .85), .62, .09, acier) for q in range(6)]; [F.boite((s * 10.2 + .72 * math.cos(a), 8.8 + .72 * math.sin(a), 4), (.1, .1, 5.4), acier) for a in (0, 2.09, 4.19)]
    objet('Passerelle', F.maille('passerelle')[0], col)

# ------------------------------------------------------------------ 4. dix-sept personnages, un seul squelette
OS = [('racine', (0, 0, 0), (0, 0, .2), None), ('bassin', (0, 0, .95), (0, 0, 1.1), 'racine'), ('torse', (0, 0, 1.1), (0, 0, 1.52), 'bassin'), ('tete', (0, 0, 1.55), (0, 0, 1.85), 'torse')]
for c, s in (('G', 1), ('D', -1)): OS += [('bras' + c, (s * .25, 0, 1.46), (s * .30, 0, 1.17), 'torse'), ('avant' + c, (s * .30, 0, 1.17), (s * .32, -.05, .90), 'bras' + c), ('cuisse' + c, (s * .11, 0, .95), (s * .12, 0, .50), 'bassin'), ('mollet' + c, (s * .12, 0, .50), (s * .12, 0, .10), 'cuisse' + c), ('pied' + c, (s * .12, 0, .10), (s * .12, -.2, .03), 'mollet' + c)]
#        nom, taille, largeur, couleur, accent, lueur, tête, atouts, marche(foulée, rebond, buste), esquive(côté, recul, saut, vrille), impact
FICHES = [('Crabe', 1.02, 1.35, (.36, .15, .06), (.10, .07, .05), (1, .45, .1), 'bloc', 'pinces', (.45, .02, .10), (1.2, 0, 0, 0), 'secousse'), ('Colosse', 1.28, 1.5, (.10, .09, .08), (.30, .12, .04), (1, .3, .05), 'enfoncee', 'epaules', (.35, .05, .12), (.6, .1, 0, 0), 'recul'),
    ('Charge', 1.15, 1.3, (.24, .15, .04), (.08, .08, .08), (1, .7, .1), 'corne', 'epaules', (.6, .04, .38), (.9, -.3, 0, 0), 'pivot'), ('Articulé', 1.12, .8, (.32, .48, .55), (.08, .10, .12), (.2, .9, 1), 'fine', 'antenne', (.7, .05, .05), (1.0, .2, .1, .5), 'vibration'),
    ('Tacticien', 1.06, 1., (.44, .46, .49), (.08, .09, .11), (.3, .7, 1), 'visiere', 'dos', (.5, .03, .18), (.9, .2, 0, 0), 'spasme'), ('Lévitant', 1.10, .9, (.22, .17, .50), (.10, .08, .16), (.6, .4, 1), 'dome', 'halo', (.12, .06, .05), (1.4, 0, .25, 0), 'flottement'),
    ('Félin', 1.04, .9, (.34, .03, .07), (.06, .04, .05), (1, .1, .15), 'oreilles', 'lames', (.75, .05, .34), (1.1, 0, .35, 1), 'torsion'), ('Ombre noire', 1.22, 1.1, (.05, .03, .10), (.16, .05, .24), (.75, .2, 1), 'capuche', 'cape', (.4, .02, .10), (1.3, .4, 0, 0), 'glitch'),
    ('Éclaireur', .98, .9, (.10, .17, .10), (.05, .06, .05), (.4, 1, .3), 'visiere', 'dos', (.65, .04, .36), (1.1, 0, 0, .3), 'secousse'), ('Brute', 1.10, 1.3, (.17, .13, .10), (.06, .05, .05), (1, .5, .1), 'bloc', 'epaules', (.4, .05, .10), (.6, 0, 0, 0), 'recul'),
    ('Mercenaire', 1.0, 1., (.07, .15, .32), (.10, .11, .13), (.2, .6, 1), 'visiere', 'dos', (.55, .03, .14), (1.1, .1, 0, 0), 'pivot'), ('Vigie', 1.0, .95, (.16, .17, .11), (.06, .06, .05), (.9, .9, .4), 'capuche', 'antenne', (.5, .03, .15), (.9, .5, 0, 0), 'vibration'),
    ('Commandant', 1.06, 1.05, (.42, .27, .05), (.07, .06, .06), (1, .75, .2), 'crete', 'cape', (.45, .02, -.05), (.8, .4, 0, 0), 'spasme'), ('Assassin', 1.0, .85, (.08, .05, .12), (.04, .03, .05), (.8, .1, .5), 'capuche', 'lames', (.8, .03, .40), (1.6, 0, 0, 0), 'glitch'),
    ('Voltigeuse', .97, .82, (.70, .70, .72), (.45, .03, .04), (1, .15, .1), 'fine', 'cape', (.7, .12, .05), (1.0, 0, .6, 1), 'flottement'), ('Fantassin', 1.0, 1.05, (.24, .24, .25), (.36, .05, .04), (1, .25, .1), 'visiere', 'dos', (.5, .03, .12), (1.0, 0, 0, 0), 'secousse'),
    ('Optique', 1.02, .95, (.17, .10, .32), (.08, .07, .11), (.75, .35, 1), 'optique', 'antenne', (.55, .04, .16), (1.1, .2, 0, 0), 'torsion')]

def corps(i, f):
    nom, taille, lg, c, a, lu, tete, atout = f[:8]; F = Forge(); A, B, S, L = metal('Armure ' + nom, c, .55, .42), metal('Détail ' + nom, a, .75, .38), metal('Sous-armure', (.03, .032, .038), .2, .7), lumiere('Lueur ' + nom, lu, 11); w = lg
    def b(*p, **k): F.boite(*p, **k)
    b((0, 0, 1.02), (.30 * w, .20, .17), S, os='bassin', arrondi=.03); b((0, -.10, .98), (.13, .05, .17), A, os='bassin', arrondi=.015); [b((s * .15 * w, 0, 1.0), (.07, .21, .15), B, (0, s * 10, 0), 'bassin', .015) for s in (-1, 1)]; b((0, 0, 1.095), (.33 * w, .22, .05), B, os='bassin', arrondi=.012); [b((-.13 * w + q * .065 * w, -.115, 1.09), (.045, .035, .055), S, os='bassin', arrondi=.008) for q in range(5)]
    F.tube((0, 0, 1.18), .125 * w, .14 * w, .16, S, os='torse', e=(1, .8, 1)); b((0, 0, 1.37), (.40 * w, .25, .27), A, os='torse', arrondi=.05); [b((s * .095 * w, -.125, 1.40), (.165 * w, .06, .17), A, (6, 0, s * -7), 'torse', .02) for s in (-1, 1)]; b((0, -.15, 1.36), (.035, .03, .16), L, os='torse', arrondi=.006); [b((0, -.10, 1.235 - q * .045), ((.20 - q * .02) * w, .06, .036), B, os='torse', arrondi=.008) for q in range(3)]; b((0, .13, 1.38), (.26 * w, .07, .22), B, os='torse', arrondi=.02); F.tube((0, 0, 1.53), .065, .06, .08, S, os='torse')
    g = 1.35 if atout == 'epaules' else 1.
    for C, s in (('G', 1), ('D', -1)):
        x = s * .27 * w; F.boule((x, 0, 1.46), (.10 * g, .105 * g, .095 * g), A, os='bras' + C); b((x + s * .02, 0, 1.51 + .02 * g), (.15 * g, .19 * g, .055), B, (0, s * 16, 0), 'bras' + C, .015); F.tube((s * .285 * w, 0, 1.31), .05, .058, .25, S, os='bras' + C); b((s * .30 * w, 0, 1.33), (.045, .115, .15), A, os='bras' + C, arrondi=.012); F.boule((s * .30 * w, 0, 1.17), (.055,) * 3, B, os='avant' + C, n=12); F.tube((s * .31 * w, -.02, 1.04), .046, .058, .23, A, (8, 0, 0), 'avant' + C); b((s * .33 * w, -.03, 1.05), (.03, .06, .13), L if i % 3 == 0 else B, (8, 0, 0), 'avant' + C, .006); b((s * .32 * w, -.05, .885), (.065, .085, .10), S, os='avant' + C, arrondi=.018); [b((s * .32 * w + (q - 1) * .02, -.075, .825), (.017, .03, .06), S, (-18, 0, 0), 'avant' + C, .005) for q in range(3)]
        y = s * .115 * max(1, w * .92); F.tube((y, 0, .73), .072, .092, .42, S, os='cuisse' + C); b((y + s * .015, -.045, .76), (.13, .10, .27), A, os='cuisse' + C, arrondi=.025); b((y + s * .085, 0, .80), (.035, .10, .14), B, os='cuisse' + C, arrondi=.01); F.boule((y, -.045, .50), (.068, .072, .078), B, os='mollet' + C, n=14); F.tube((y, .01, .30), .058, .074, .36, S, os='mollet' + C); b((y, -.04, .30), (.115, .09, .31), A, os='mollet' + C, arrondi=.022); b((y, -.09, .32), (.03, .02, .17), L if i % 2 else B, os='mollet' + C, arrondi=.004); b((y, -.05, .055), (.125, .28, .11), A, os='pied' + C, arrondi=.028); b((y, -.05, .014), (.135, .30, .03), S, os='pied' + C, arrondi=.008); b((y, -.155, .085), (.10, .08, .05), B, (18, 0, 0), 'pied' + C, .012)
    t = dict(os='tete'); z = 1.70 - (.05 if tete == 'enfoncee' else 0)
    if tete in ('bloc', 'enfoncee', 'corne'): b((0, 0, z), (.21, .23, .22), A, arrondi=.045, **t); b((0, -.105, z + .02), (.17, .04, .045), L, arrondi=.008, **t); b((0, -.11, z - .065), (.12, .05, .07), B, arrondi=.015, **t)
    elif tete == 'dome': F.boule((0, 0, z), (.125, .135, .15), S, **t); F.boule((0, -.045, z + .01), (.10, .10, .11), L, **t); F.tore((0, 0, z - .1), .11, .022, A, **t)
    elif tete == 'capuche': F.boule((0, .02, z + .01), (.15, .165, .175), B, **t); F.boule((0, -.05, z - .01), (.105, .13, .13), S, **t); [b((s * .042, -.168, z + .005), (.042, .02, .014), L, (0, s * 14, 0), **t) for s in (-1, 1)]
    elif tete == 'optique': F.boule((0, 0, z), (.115, .13, .14), A, **t); F.tube((-.045, -.14, z + .02), .048, .055, .08, B, (90, 0, 0), **t); F.tube((-.045, -.185, z + .02), .04, .04, .01, L, (90, 0, 0), **t); F.tube((.055, -.125, z + .02), .022, .022, .04, L, (90, 0, 0), **t)
    else: e = .9 if tete == 'fine' else 1; F.boule((0, 0, z + .01), (.115 * e, .135, .145), A, **t); b((0, -.10, z + .012), (.17 * e, .085, .062), L, arrondi=.02, **t); b((0, -.10, z - .07), (.10 * e, .09, .07), B, arrondi=.02, **t); [F.tube((s * .115 * e, 0, z), .042, .042, .035, B, (0, 90, 0), **t) for s in (-1, 1)]
    if tete == 'crete': b((0, .01, z + .15), (.028, .22, .10), B, arrondi=.01, **t); b((0, .01, z + .20), (.012, .18, .02), L, **t)
    if tete == 'corne': [F.tube((s * .10, -.03, z + .16), .032, .004, .2, B, (18, s * 28, 0), **t) for s in (-1, 1)]
    if tete == 'oreilles': [F.tube((s * .075, .02, z + .16), .035, .004, .14, A, (-14, s * 14, 0), **t) for s in (-1, 1)]
    if atout == 'dos': b((0, .22, 1.40), (.26, .13, .30), B, os='torse', arrondi=.03); [F.tube((s * .09, .27, 1.25), .035, .045, .16, S, os='torse') for s in (-1, 1)]; b((0, .29, 1.42), (.12, .01, .03), L, os='torse')
    if atout == 'antenne': F.tube((.13, .12, 1.72), .006, .004, .55, S, (-6, 6, 0), 'torse', 6); F.boule((.155, .15, 1.99), (.013,) * 3, L, os='torse', n=8); b((-.10, .2, 1.45), (.13, .10, .18), B, os='torse', arrondi=.02)
    if atout == 'halo': F.tore((0, .16, 1.52), .27, .014, L, (90, 0, 0), 'torse'); F.tore((0, .16, 1.52), .31, .02, B, (90, 0, 0), 'torse')
    if atout == 'pinces': [(b((s * .32 * w + q * .05, -.12, .80), (.03, .09, .20), B, (-16, q * 14, 0), 'avant' + C, .012)) for C, s in (('G', 1), ('D', -1)) for q in (-1, 1)]
    if atout == 'lames': [b((s * .355 * w, -.06, .95), (.012, .05, .42), L, (10, 0, 0), 'avant' + C, .004) for C, s in (('G', 1), ('D', -1))]
    if atout == 'cape':
        n = 9
        for u in range(n): q = (u - (n - 1) / 2) / n; b((q * .50 * w, .17 + .03 * math.cos(q * 9), 1.02 - .02 * (u % 3)), (.052 * w, .012, .90 + .07 * (u % 2)), B, (-7, 0, q * 14), 'torse')
    if atout not in ('pinces', 'lames'): x = -.32 * w; b((x, -.16, .885), (.045, .42, .075), S, os='avantD', arrondi=.01); F.tube((x, -.46, .90), .014, .014, .24, B, (90, 0, 0), 'avantD', 10); b((x, -.12, .82), (.035, .05, .10), B, (14, 0, 0), 'avantD', .008); b((x, -.18, .935), (.022, .16, .03), B, os='avantD'); b((x, -.25, .895), (.05, .10, .015), L, os='avantD')
    return F.maille(nom)

def squelette(nom, col, p):
    d = bpy.data.armatures.new(nom); o = bpy.data.objects.new(nom, d); o.location = p; col.objects.link(o); bpy.context.view_layer.objects.active = o; bpy.ops.object.mode_set(mode='EDIT'); m = {}
    for n, t, q, par in OS: e = d.edit_bones.new(n); e.head, e.tail = t, q; e.roll = 0; e.parent = m.get(par); m[n] = e
    bpy.ops.object.mode_set(mode='OBJECT'); d.display_type = 'STICK'
    for b in o.pose.bones: b.rotation_mode = 'XYZ'
    return o

def animer(o, i, f):
    """trois actions par personnage ; chaque os tourne dans les axes du monde, ce qui évite les surprises"""
    (fo, reb, bu), (cx, rec, saut, vr), choc = f[8], f[9], f[10]; P = o.pose.bones; axe = {b.name: b.bone.matrix_local.to_3x3() for b in P}; cote = 1 if i < 8 else -1  # toute la rangée esquive du même côté : personne ne se traverse
    def pose(fr, dep=(0, 0, 0), **r):
        for b in P:
            e = Euler([rad(v) for v in r.get(b.name, (0, 0, 0))]).to_matrix(); m = axe[b.name]; b.rotation_euler = (m.inverted() @ e @ m).to_euler(); b.keyframe_insert('rotation_euler', frame=fr)
        P['racine'].location = axe['racine'].inverted() @ Vector(dep); P['racine'].keyframe_insert('location', frame=fr)
    def action(n):
        if not o.animation_data: o.animation_data_create()
        a = bpy.data.actions.new(f'{o.name} {n}'); a.use_fake_user = True; o.animation_data.action = a; return a
    A = action('déplacement'); F = math.degrees(fo) * .95; B = math.degrees(bu)
    for k in range(0, 9):
        t = 6.28319 * k / 8; s, c = math.sin(t), math.cos(t); g, d = max(0, -c), max(0, c)
        pose(1 + k * 4, (0, 0, -.02 + reb * abs(c) - .05 * fo), torse=(B * .7, s * 3, s * 8), tete=(-B * .55, 0, -s * 6), bassin=(B * .2, -s * 3, -s * 6), cuisseG=(-s * F, 0, 0), molletG=(d * F * 1.5 + 6, 0, 0), piedG=(-d * 14 + s * 10, 0, 0), cuisseD=(s * F, 0, 0), molletD=(g * F * 1.5 + 6, 0, 0), piedD=(-g * 14 - s * 10, 0, 0), brasG=(s * F * .7, -8, 0), avantG=(-34, 0, 0), brasD=(-s * F * .35 - 14, 8, 0), avantD=(-48, 0, 0))
    E = action('esquive'); q = cote
    for fr, k, z in ((1, 0, 0), (5, .12, -.16), (11, .8, saut), (14, .95, saut * .8), (17, 1, saut * .4), (21, 1, -.12), (32, .0, 0)):
        h = math.sin(math.pi * min(1, (fr - 1) / 24)); an = q * 360 * min(1, max(0, (fr - 5) / 14)) if vr >= 1 and fr < 32 else 0; pose(fr, (q * (.55 + cx * .25) * k - math.sin(rad(an)), rec * k, z + 1 - math.cos(rad(an))), racine=(0, an, 0), bassin=(10 * h, q * 14 * h, 0), torse=(22 * h, q * 24 * h, q * -16 * h), tete=(-14 * h, -q * 18 * h, q * 14 * h), cuisseG=(-46 * h, -10 * h, 0), molletG=(70 * h, 0, 0), cuisseD=(-30 * h, 14 * h, 0), molletD=(58 * h, 0, 0), brasG=(-20 * h, -46 * h, 0), brasD=(-30 * h, 30 * h, 0), avantG=(-50 * h, 0, 0), avantD=(-60 * h, 0, 0))
    I = action('impact'); r = random.Random(i)
    for fr in range(1, 42, 2):
        t = (fr - 1) / 40; am = 0 if fr == 1 else math.exp(-t * 3.6) * (1 if fr < 37 else (41 - fr) / 4); v = math.sin(fr * 2.4 + i); w = math.sin(fr * 1.1 + i * 2); j = r.uniform(-1, 1); K = dict(secousse=(1, .5, .3, 1), recul=(.5, 1.5, .3, .6), pivot=(.5, .8, 2.2, .7), vibration=(1.8, .3, .2, 1.4), spasme=(.8, .7, .5, 1.8), flottement=(.4, 1, .8, .7), torsion=(.7, .6, 2.6, 1), glitch=(2.2, .4, 1, 2))[choc]; a, bck, tw, te = [x * am for x in K]; sac = j if choc in ('glitch', 'spasme') else v
        pose(fr, (sac * .10 * a, .34 * bck, (.16 * am * abs(w) if choc == 'flottement' else -.07 * am)), bassin=(-12 * bck, sac * 8 * a, 24 * tw * cote), torse=(-30 * bck, sac * 16 * a, 34 * tw * cote), tete=(36 * te * v, 30 * te * sac, 38 * te * w), brasG=(-70 * am + 24 * v * a, -52 * am, 0), brasD=(-44 * am - 24 * v * a, 48 * am, 0), avantG=(-60 * am, 0, 22 * sac * a), avantD=(-42 * am, 0, -22 * sac * a), cuisseG=(-34 * am, -9 * am, 0), molletG=(46 * am + 8 * a * v, 0, 0), cuisseD=(18 * am, 9 * am, 0), molletD=(30 * am, 0, 0))
    o.animation_data.action = None; tr = o.animation_data.nla_tracks.new(); tr.name = 'Séquence'; deb = 1
    for a, rep in ((A, 3), (E, 1), (I, 1), (A, 2)): st = tr.strips.new(a.name, deb, a); st.repeat = rep; st.blend_type = 'REPLACE'; st.extrapolation = 'HOLD'; deb = int(st.frame_end) + 1

def personnages(col):
    socle, bord = metal('Socle', (.09, .10, .12), .85, .3), lumiere('Bord socle', (.15, .6, 1), 5)
    for i, f in enumerate(FICHES):
        haut = i < 8; x = (-8.0 + i * 2.28) if haut else (-7.0 + (i - 8) * 1.75); y, z = (6.0, 1.1) if haut else (1.2, 0); S = Forge(); S.tube((0, 0, .05), .62, .56, .10, socle, n=40); S.tore((0, 0, .102), .54, .012, bord); objet(f'Socle {i + 1:02d}', S.maille('socle')[0], col, (x, y, z)); o = squelette(f'{i + 1:02d} {f[0]}', col, (x, y, z + .105)); me, g = corps(i, f); b = objet(f'Corps {i + 1:02d} {f[0]}', me, col)
        for n, vs in g.items(): b.vertex_groups.new(name=n).add(list(vs), 1, 'REPLACE')
        b.parent = o; b.modifiers.new('Squelette', 'ARMATURE').object = o; o.scale = (f[1],) * 3; animer(o, i, f)

# ------------------------------------------------------------------ 5. lumière, ciel, caméra
def decor(col):
    s = bpy.context.scene; s.frame_start, s.frame_end, s.render.fps = 1, 240, 24; w = bpy.data.worlds.new('Espace'); s.world = w; w.use_nodes = True; T = w.node_tree; N = T.nodes; bg = N.get('Background') or N.new('ShaderNodeBackground'); co = N.new('ShaderNodeTexCoord')
    def br(e, d, r, di=0): q = N.new('ShaderNodeTexNoise'); q.inputs['Scale'].default_value = e; q.inputs['Detail'].default_value = d; q.inputs['Roughness'].default_value = r; q.inputs['Distortion'].default_value = di; T.links.new(co.outputs['Generated'], q.inputs['Vector']); return q.outputs[0]
    def rp(a, pts): q = N.new('ShaderNodeValToRGB'); e = q.color_ramp.elements; [e.new(.5) for _ in range(len(pts) - 2)]; [(setattr(k, 'position', p), setattr(k, 'color', (*c, 1))) for k, (p, c) in zip(e, pts)]; T.links.new(a, q.inputs[0]); return q.outputs[0]
    neb = rp(br(1.7, 13, .6, 1.1), [(.36, (.004, .006, .016)), (.52, (.022, .035, .085)), (.64, (.16, .055, .10)), (.78, (.55, .22, .12))]); eto = rp(br(330, 2, .5), [(.70, (0, 0, 0)), (.78, (3, 3.2, 3.6))]); ad = N.new('ShaderNodeMix'); ad.data_type = 'RGBA'; ad.blend_type = 'ADD'; ad.inputs[0].default_value = 1; T.links.new(neb, ad.inputs[6]); T.links.new(eto, ad.inputs[7]); T.links.new(ad.outputs[2], bg.inputs[0]); bg.inputs[1].default_value = 1
    def lampe(nom, genre, p, vers, e, c, t=None):
        d = bpy.data.lights.new(nom, genre); d.energy = e; d.color = c; o = bpy.data.objects.new(nom, d); o.location = p; o.rotation_euler = (Vector(vers) - Vector(p)).to_track_quat('-Z', 'Y').to_euler(); col.objects.link(o)
        if t and genre == 'AREA': d.size = t
        return o
    lampe('Soleil', 'SUN', (-60, -30, 60), (30, 90, 10), 4.2, (1, .90, .78)); lampe('Face', 'AREA', (0, -9, 7.5), (0, 4, 1), 1500, (1, .92, .84), 9); lampe('Contre bleu', 'AREA', (9, 12, 7), (-1, 2, 1), 1100, (.35, .62, 1), 4); lampe('Contre chaud', 'AREA', (-9, 12, 7), (1, 2, 1), 850, (1, .50, .22), 4)
    c = bpy.data.cameras.new('Caméra'); c.lens = 33; o = bpy.data.objects.new('Caméra', c); col.objects.link(o); s.camera = o; c.clip_end = 2000; vise = bpy.data.objects.new('Visée', None); vise.location = (0, 8, 3.05); col.objects.link(vise); t = o.constraints.new('TRACK_TO'); t.target = vise
    for f, p in ((1, (-1.6, -13.4, 3.1)), (240, (1.6, -12.6, 3.3))): o.location = p; o.keyframe_insert('location', frame=f)
    s.render.engine = 'CYCLES'; s.cycles.samples = 64; s.cycles.use_denoising = True; s.render.resolution_x, s.render.resolution_y = 1920, 1080; s.view_settings.view_transform = 'AgX'; s.view_settings.look = 'AgX - Base Contrast'

def main():
    vider(); r = collection('Soleil et Nuit'); mondes(collection('1 Mondes', r)); guerre(collection('2 Guerre', r)); passerelle(collection('3 Passerelle', r)); personnages(collection('4 Personnages', r)); decor(collection('5 Lumière', r)); bpy.context.scene.frame_set(1)
    if EXPORT_GLB: bpy.ops.export_scene.gltf(filepath=EXPORT_GLB, export_animation_mode='NLA_TRACKS')

if __name__ == '__main__':
    main()
