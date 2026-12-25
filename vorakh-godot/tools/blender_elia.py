"""Élia, la fille de Vaelen : 1,18 m, cape rouge à capuche comme celle de son père, tresse, petite lanterne à la main droite.
Python 3.13 avec bpy : python tools/blender_elia.py  ->  models/elia.glb (matières nommées, reprises par scripts/entities/elia.gd). Visage vers -Y."""
import bpy, numpy as np, os, sys, math
ICI = os.path.dirname(os.path.abspath(__file__)); bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene
M = {}
def mat(n, c, r=.8, e=0):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = r
    if e: b.inputs["Emission Color"].default_value = (*c, 1); b.inputs["Emission Strength"].default_value = e
    M[n] = m
mat("cape", (.30, .018, .015), .86); mat("robe", (.16, .13, .10), .9); mat("peau", (.62, .37, .26), .58); mat("cheveux", (.09, .042, .018), .55)
mat("cuir", (.075, .038, .018), .7); mat("oeil", (.02, .012, .01), .12); mat("blanc", (.75, .70, .66), .3); mat("laiton", (.42, .27, .09), .38); mat("flamme", (1., .55, .16), .5, 6); mat("bouche", (.42, .15, .12), .5)
def grille(nom, P, m, lisse=1, ferme=True, epais=0):
    """P : (rangs, colonnes, 3)."""
    r, c, _ = P.shape; F = [(i * c + j, i * c + (j + 1) % c, (i + 1) * c + (j + 1) % c, (i + 1) * c + j) for i in range(r - 1) for j in range(c if ferme else c - 1)]
    d = bpy.data.meshes.new(nom); d.from_pydata(P.reshape(-1, 3).tolist(), [], F); o = bpy.data.objects.new(nom, d); S.collection.objects.link(o); d.materials.append(M[m])
    for p in d.polygons: p.use_smooth = True
    if epais: k = o.modifiers.new("e", "SOLIDIFY"); k.thickness = epais; k.offset = 0
    if lisse: k = o.modifiers.new("s", "SUBSURF"); k.levels = lisse
    return o
A = lambda n: np.linspace(0, 2 * np.pi, n, endpoint=False)
def boule(nom, c, r, m, f=None, n=28, k=18):
    u, v = np.meshgrid(A(n), np.linspace(.02, np.pi - .02, k)); N = np.stack([np.sin(v) * np.sin(u), -np.sin(v) * np.cos(u), np.cos(v)], -1)
    P = N * np.asarray(r)
    if f: P = f(N, P)
    return grille(nom, P + np.asarray(c), m, 0)
def tube(nom, pts, ray, m, n=12, aplat=1.):
    pts = np.asarray(pts, float); ray = np.asarray(ray, float); L = []
    u0, u1 = pts[0] - pts[1], pts[-1] - pts[-2]; pts = np.vstack([pts[0] + u0 / np.linalg.norm(u0) * ray[0] * .5, pts, pts[-1] + u1 / np.linalg.norm(u1) * ray[-1] * .5]); ray = np.concatenate([[ray[0] * .05], ray, [ray[-1] * .05]])  # bouts fermés
    for i in range(len(pts)):
        t = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]; t /= np.linalg.norm(t); a = np.cross(t, (0, 1, 0.13)); a /= np.linalg.norm(a); b = np.cross(t, a)
        L.append([pts[i] + ray[i] * (np.cos(w) * a + aplat * np.sin(w) * b) for w in A(n)])
    return grille(nom, np.array(L), m)
def tour(nom, prof, m, plis=0, amp=0, coupe=None, n=72, epais=0, ecrase=.82):
    """Révolution avec plis ; coupe(z) : demi-ouverture devant, en radians."""
    L = []
    for r, y, z, k in prof:
        w0 = coupe(z) if coupe else 0; w = np.linspace(w0, 2 * np.pi - w0, n) if coupe else A(n)
        q = r * (1 + amp * k * (np.sin(plis * w + 1.3 * np.sin(2 * w)) + .4 * np.sin(plis * 2.3 * w + z * 6)))
        L.append(np.stack([q * np.sin(w), y - q * ecrase * np.cos(w), np.full_like(w, z)], -1))
    return grille(nom, np.array(L), m, 1, coupe is None, epais)
# bottes, robe, ceinture
for s in (-1, 1):
    tube("botte", [(s * .055, 0, .17), (s * .055, 0, .09), (s * .057, -.008, .045), (s * .06, -.045, .03), (s * .062, -.095, .026)], [.042, .040, .044, .038, .022], "cuir")
tour("robe", [(.172, 0, .135, 1), (.165, 0, .20, 1), (.142, 0, .36, .8), (.112, 0, .52, .4), (.092, 0, .60, .15), (.100, 0, .68, 0), (.108, 0, .76, 0), (.088, 0, .83, 0), (.045, 0, .865, 0)], "robe", 11, .055)
tour("ceinture", [(.097, 0, .585, 0), (.101, 0, .59, 0), (.101, 0, .612, 0), (.097, 0, .617, 0)], "cuir")
boule("boucle", (0, -.085, .602), (.016, .008, .016), "laiton")
# tête : joues rondes, menton court, petit nez
def visage(N, P):
    x, y, z = N[..., 0], N[..., 1], N[..., 2]; f = np.clip(-y, 0, 1)
    P[..., 0] *= 1 - .20 * np.clip(-z, 0, 1) ** 1.5; P[..., 1] *= 1 - .10 * np.clip(-z, 0, 1)
    P[..., 1] -= .017 * np.exp(-(x / .13) ** 2 - ((z + .16) / .13) ** 2) * f                       # nez
    P[..., 1] += .009 * (np.exp(-((np.abs(x) - .36) / .17) ** 2 - ((z - .06) / .12) ** 2)) * f       # orbites
    P[..., 1] -= .006 * np.exp(-((np.abs(x) - .42) / .22) ** 2 - ((z + .30) / .20) ** 2) * f        # joues
    P[..., 1] -= .005 * np.exp(-(x / .2) ** 2 - ((z + .46) / .07) ** 2) * f; return P               # lèvres
C = np.array((0, -.012, 1.0)); boule("tete", C, (.088, .093, .108), "peau", visage, 72, 56); tube("cou", [(0, .004, .85), (0, 0, .93)], [.034, .032], "peau")
for s in (-1, 1):
    boule("blanc", C + (s * .032, -.074, .008), (.0135, .009, .0098), "blanc"); boule("iris", C + (s * .0315, -.0805, .0075), (.0072, .0042, .0080), "oeil")
    tube("cil", [C + (s * .017, -.0835, .013), C + (s * .031, -.0865, .0205), C + (s * .047, -.076, .0135)], [.0014, .0022, .0013], "cheveux", 6)
    tube("sourcil", [C + (s * .015, -.090, .034), C + (s * .031, -.089, .0395), C + (s * .049, -.075, .034)], [.0016, .0026, .0010], "cheveux", 6)
tube("levres", [C + (-.017, -.0815, -.0495), C + (0, -.0895, -.0515), C + (.017, -.0815, -.0495)], [.0012, .0034, .0012], "bouche", 6)
# cheveux : calotte, mèches de front, tresse sur l'épaule
def calotte(N, P): P[..., 2] = np.where(N[..., 1] < -.1, np.maximum(P[..., 2], .044 - .02 * np.abs(N[..., 0])), P[..., 2]); return P
boule("calotte", C + (0, .008, .006), (.094, .099, .112), "cheveux", calotte, 48, 32)
for k, (a, b, l) in enumerate([(-.9, -.95, .13), (-.62, -.80, .085), (-.3, -.62, .055), (.02, -.45, .05), (.34, .66, .06), (.64, .84, .09), (.92, .98, .135)]):
    p = [C + (.095 * a * .35, -.055, .098), C + (.095 * (a + b) / 2, -.092 + .03 * abs(a), .078), C + (.096 * b, -.088 + .062 * abs(b) ** 2, .066 - l * .5), C + (.094 * b, -.078 + .068 * abs(b) ** 2, .066 - l)]
    tube("meche", p, [.012, .017, .013, .003], "cheveux", 8, .6)
for k in range(9): boule("tresse", (.075 + .012 * math.sin(k * math.pi) - .001 * k, -.058 - .006 * k, .925 - .027 * k), (.0185 - .0009 * k, .015, .024), "cheveux", None, 14, 10)
boule("lien", (.066, -.112, .69), (.012, .012, .009), "cape")
# cape et capuche ouvertes devant
tour("cape", [(.205, .016, .19, 1), (.198, .014, .30, 1), (.184, .012, .46, .8), (.168, .008, .62, .6), (.150, .004, .74, .35), (.118, .004, .82, .1), (.076, .004, .868, 0)], "cape", 9, .06, lambda z: .62 - .42 * (z - .19) / .68, 80, .007)
tour("capuche", [(.082, .012, .858, 0), (.106, .014, .90, 0), (.121, .014, .96, 0), (.123, .012, 1.02, 0), (.115, .012, 1.075, 0), (.088, .022, 1.118, 0), (.045, .036, 1.142, 0), (.004, .046, 1.150, 0)], "cape", 0, 0,
     lambda z: .75 + .22 * math.sin(max(0, min(1, (z - .858) / .29)) * math.pi), 56, .008, 1.0)
tube("ourlet", [(.03 * s, -.064, .862) for s in (-1, 0, 1)], [.008, .009, .008], "cape"); boule("fibule", (0, -.078, .862), (.014, .007, .014), "laiton")
# bras : le droit tient la lanterne, le gauche serre la cape
tube("manche", [(-.070, -.02, .78), (-.095, -.045, .70), (-.130, -.090, .62), (-.150, -.128, .605)], [.030, .033, .028, .026], "robe"); boule("main", (-.150, -.146, .602), (.017, .023, .019), "peau")
tube("manche", [(.070, -.02, .78), (.096, -.06, .70), (.090, -.105, .665), (.055, -.118, .69)], [.030, .033, .027, .024], "robe"); boule("main", (.040, -.126, .698), (.022, .016, .018), "peau")
L = np.array((-.150, -.150, .49))
tube("anse", [L + (.03 * math.sin(a), 0, .075 + .035 * math.cos(a)) for a in np.linspace(-1.9, 1.9, 9)], [.003] * 9, "laiton", 6)
def disque(n, z, r, h, m): L_ = [(1e-3, 0, z, 0), (r, 0, z, 0), (r, 0, z + h, 0), (1e-3, 0, z + h, 0)]; o = tour(n, L_, m, n=8, ecrase=1.); o.location = L; o.modifiers.clear(); return o
disque("socle", -.055, .036, .012, "laiton"); disque("toit", .045, .036, .012, "laiton"); disque("faite", .057, .020, .014, "laiton")
for a in range(4): w = a * math.pi / 2 + .78; tube("montant", [L + (.031 * math.cos(w), .031 * math.sin(w), -.045), L + (.031 * math.cos(w), .031 * math.sin(w), .047)], [.0032] * 2, "laiton", 6)
boule("flamme", L + (0, 0, -.004), (.013, .013, .028), "flamme")
D = bpy.context.evaluated_depsgraph_get(); O = [o for o in S.collection.objects]
for o in O: o.data = bpy.data.meshes.new_from_object(o.evaluated_get(D)); o.modifiers.clear()
with bpy.context.temp_override(active_object=O[0], selected_editable_objects=O, object=O[0]): bpy.ops.object.join()
o = O[0]; o.name = "elia"; k = o.modifiers.new("d", "DECIMATE"); k.ratio = .36; o.data = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); print("triangles", sum(len(p.vertices) - 2 for p in o.data.polygons))
bpy.ops.export_scene.gltf(filepath=os.path.join(ICI, "..", "models", "elia.glb"), export_apply=True, export_yup=True)
if "--vue" in sys.argv:
    S.render.engine = "CYCLES"; S.cycles.samples = 24; S.render.resolution_x, S.render.resolution_y = 1500, 900; S.world = bpy.data.worlds.new("w"); S.world.use_nodes = True; S.world.node_tree.nodes["Background"].inputs[0].default_value = (.3, .32, .38, 1)
    from mathutils import Matrix
    for x, a, k, z in ((-1.05, 0, 1, 0), (-.35, 45, 1, 0), (.3, 180, 1, 0), (1.05, -14, 3, -2.42)):
        q = bpy.data.objects.new("v", o.data); S.collection.objects.link(q); q.matrix_world = Matrix.Translation((x, 0, z)) @ Matrix.Rotation(math.radians(a), 4, "Z") @ Matrix.Scale(k, 4)
    o.hide_render = True; c = bpy.data.cameras.new("c"); c.type = "ORTHO"; c.ortho_scale = 2.7; k = bpy.data.objects.new("c", c); S.collection.objects.link(k); k.location = (.15, -6, .6); k.rotation_euler = (math.pi / 2, 0, 0); S.camera = k
    l = bpy.data.lights.new("l", "SUN"); l.energy = 3; l.angle = .1; k = bpy.data.objects.new("l", l); k.rotation_euler = (.85, 0, -.6); S.collection.objects.link(k); S.render.filepath = sys.argv[-1]; bpy.ops.render.render(write_still=True)
