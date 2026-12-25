class_name InteriorBuilder
extends Node3D
## Générateur de volumes low-poly : murs percés, arcs, voûtes, escaliers, piliers, roche, lumières.
## Tout le visuel part dans des MultiMesh rangés par forme, matière et case de 16 m.
## Les collisions sont des formes simples sur un seul StaticBody3D, lues par la NavigationRegion3D.
##
## Usage : b = InteriorBuilder.new() ; add_child(b) ; b.wall(...) ; b.finish()

const CELL := 16.0
const COLORS := {
	"stone": Color(0.33, 0.345, 0.375), "trim": Color(0.43, 0.445, 0.47), "dark": Color(0.17, 0.18, 0.2),
	"floor": Color(0.34, 0.335, 0.33), "wood": Color(0.33, 0.21, 0.125), "iron": Color(0.12, 0.12, 0.135),
	"snow": Color(0.66, 0.72, 0.8), "rock": Color(0.3, 0.31, 0.335), "roof": Color(0.16, 0.18, 0.225),
	"warm": Color(0.45, 0.34, 0.24), "basalt": Color(0.31, 0.245, 0.22), "cloth": Color(0.42, 0.07, 0.06),
	"gold": Color(0.68, 0.48, 0.18), "moss": Color(0.23, 0.3, 0.14), "bone": Color(0.68, 0.63, 0.5),
	"plaster": Color(0.56, 0.5, 0.41), "ruin": Color(0.36, 0.34, 0.3), "tile": Color(0.46, 0.19, 0.11), "slate": Color(0.2, 0.235, 0.225),
	"thatch": Color(0.33, 0.27, 0.17), "grass": Color(0.24, 0.33, 0.14), "obsidian": Color(0.105, 0.1, 0.115), "mud": Color(0.2, 0.185, 0.165), "sand": Color(0.55, 0.47, 0.36),
}

const MASONRY := ["stone", "ruin", "dark", "basalt", "warm", "trim", "obsidian"]
const PLAIN := ["plaster", "cloth", "grass", "moss", "mud", "thatch", "sand", "roof", "slate", "tile", "bone"]
## Matières modélisées et cuites dans Blender (tools/blender_matieres.py).
const COVER := { "plaster": "crepi", "thatch": "chaume", "roof": "ardoise", "slate": "ardoise", "tile": "tuile", "cloth": "toile" }
const FIR_SHADER := "shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D leaf : source_color, filter_linear_mipmap_anisotropic;
varying float high;
void vertex() {
	high = clamp(NORMAL.y, 0.0, 1.0);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.xz += sin(TIME * 1.3 + w.xz * 0.7) * 0.012 * VERTEX.y;
}
void fragment() {
	vec4 c = texture(leaf, UV);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	float frost = smoothstep(0.35, 0.8, high) * smoothstep(0.12, 0.32, c.g + UV.y * 0.18);
	ALBEDO = mix(c.rgb * COLOR.rgb, vec3(0.62, 0.69, 0.78), FRONT_FACING ? frost * 0.75 : frost * 0.2);
	ROUGHNESS = 0.95;
	BACKLIGHT = vec3(0.05, 0.08, 0.04);
}"

static var _meshes := {}
static var _mats := {}

## Objets nommés que les quêtes déplacent, allument ou cachent.
var named: Dictionary[StringName, Node3D] = {}
var tint := "stone"
## Biome dont les matières prennent la patine (MaterialLibrary.BIOMES).
var biome: StringName = &"neige"
var rng := RandomNumberGenerator.new()

var _batches := {}
var _body: StaticBody3D


func _init(random_seed := 1) -> void:
	rng.seed = random_seed
	_body = StaticBody3D.new()
	_body.name = "Collisions"
	add_child(_body)


# ================= formes unitaires (facettes nettes, 1 m de côté)

static func unit_mesh(kind: String) -> Mesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var mesh: Mesh
	match kind:
		"box": mesh = BoxMesh.new()
		"prism": mesh = _prism(8, 0.5, 0.5)
		"cone": mesh = _prism(8, 0.5, 0.0)
		"spire": mesh = _prism(4, 0.7071, 0.0, PI / 4)
		"crystal": mesh = _prism(6, 0.36, 0.5, 0.0, 0.62)
		"gem": mesh = _gem()
		"rock": mesh = _rock()
		"wedge": mesh = _wedge()
		"fir": mesh = _fir_mesh()
		_: push_error("Forme inconnue : " + kind)
	_meshes[kind] = mesh
	return mesh


## Triangle à normale plate, orienté vers l'extérieur du centre donné.
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, center := Vector3.ZERO) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-10:
		return
	n = n.normalized()
	if n.dot((a + b + c) / 3.0 - center) < 0.0:
		n = -n
		var swap := b
		b = c
		c = swap
	for p: Vector3 in [a, c, b]: # Godot : face avant dans le sens horaire
		st.set_normal(n)
		st.set_uv(Vector2(p.x + p.z, p.y))
		st.add_vertex(p)


static func _prism(sides: int, r0: float, r1: float, turn := 0.0, shoulder := 0.5) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in sides:
		var a := turn + TAU * i / sides
		var b := turn + TAU * (i + 1) / sides
		var va := Vector3(cos(a), 0, sin(a))
		var vb := Vector3(cos(b), 0, sin(b))
		var low := Vector3(0, -0.5, 0)
		var top := Vector3(0, 0.5, 0)
		var rim := Vector3(0, shoulder - (0.5 if shoulder != 0.5 else 0.0), 0)
		_tri(st, low, vb * r0 + low, va * r0 + low)
		_tri(st, va * r0 + low, vb * r0 + low, vb * r1 + rim)
		_tri(st, va * r0 + low, vb * r1 + rim, va * r1 + rim)
		_tri(st, va * r1 + rim, vb * r1 + rim, top)
	return st.commit()


## Prisme triangulaire de pignon : faîte le long de X, base en y = -0,5.
static func _wedge() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
	var c := Vector3(0, -0.2, 0)
	for e: float in [-0.5, 0.5]:
		_tri(st, p.call(e, -0.5, -0.5), p.call(e, -0.5, 0.5), p.call(e, 0.5, 0), c)
		_tri(st, p.call(-0.5, -0.5, e), p.call(0.5, -0.5, e), p.call(0.5, 0.5, 0), c)
		_tri(st, p.call(-0.5, -0.5, e), p.call(0.5, 0.5, 0), p.call(-0.5, 0.5, 0), c)
	_tri(st, p.call(-0.5, -0.5, -0.5), p.call(0.5, -0.5, -0.5), p.call(0.5, -0.5, 0.5), c)
	_tri(st, p.call(-0.5, -0.5, -0.5), p.call(0.5, -0.5, 0.5), p.call(-0.5, -0.5, 0.5), c)
	return st.commit()


static func _gem() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var a := Vector3(cos(i * PI / 2), 0, sin(i * PI / 2))
		var b := Vector3(cos((i + 1) * PI / 2), 0, sin((i + 1) * PI / 2))
		_tri(st, a, b, Vector3.UP)
		_tri(st, a, b, Vector3.DOWN)
	return st.commit()


## Rocher taillé : sphère subdivisée rabattue sur des plans de cassure, puis grain ; arêtes vives, faces pleines.
static func _rock() -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var cuts: Array[Vector4] = []
	for i in 17:
		var n := Vector3(r.randfn(), r.randfn(), r.randfn()).normalized()
		cuts.append(Vector4(n.x, n.y, n.z, r.randf_range(0.36, 0.47)))
	var grain := FastNoiseLite.new()
	grain.frequency = 1.6
	grain.fractal_octaves = 3
	var g := (1.0 + sqrt(5.0)) / 2.0
	var tris: Array[Vector3] = []
	var v: Array[Vector3] = [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g), Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]
	for k: int in [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]:
		tris.append(v[k].normalized())
	for pass_ in 2:
		var finer: Array[Vector3] = []
		for i in range(0, tris.size(), 3):
			var a := tris[i]
			var b := tris[i + 1]
			var c := tris[i + 2]
			var ab := (a + b).normalized()
			var bc := (b + c).normalized()
			var ca := (c + a).normalized()
			finer.append_array([a, ab, ca, ab, b, bc, ca, bc, c, ab, bc, ca])
		tris = finer
	var shaped := func(d: Vector3) -> Vector3:
		var reach := 0.56
		for q in cuts:
			var along := d.dot(Vector3(q.x, q.y, q.z))
			if along > 0.05:
				reach = minf(reach, q.w / along)
		return d * (reach + grain.get_noise_3dv(d * 2.0) * 0.035)
	# normale : pente locale de la forme, donc nette d'une face de cassure à l'autre
	var slope := func(d: Vector3) -> Vector3:
		var s := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() * 0.09
		var t := d.cross(s).normalized() * 0.09
		var n: Vector3 = (shaped.call((d + s).normalized()) - shaped.call((d - s).normalized())).cross(shaped.call((d + t).normalized()) - shaped.call((d - t).normalized())).normalized()
		return n if n.dot(d) > 0.0 else -n
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, tris.size(), 3):
		for k: int in [i, i + 2, i + 1]:
			st.set_normal(slope.call(tris[k]))
			st.set_uv(Vector2.ZERO)
			st.add_vertex(shaped.call(tris[k]))
	st.index()
	return st.commit()


## Ramure d'un sapin de 1 m de haut : étages de vraies branches qui retombent.
static func _fir_mesh() -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in 11:
		var t := ring / 10.0
		var n := 8 - int(t * 4)
		for i in n:
			var a := TAU * (i + r.randf() * 0.5) / n + ring * 0.9
			var out := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-out.z, 0, out.x)
			var long := lerpf(0.30, 0.05, t) * r.randf_range(0.85, 1.15)
			var wide := long * 0.42
			var foot := Vector3(0, 0.16 + t * 0.80, 0)
			var tip := foot + out * long + Vector3(0, -long * lerpf(0.62, 0.1, t), 0)
			var up := (tip - foot).cross(side).normalized()
			if up.y < 0.0:
				up = -up
			var mid := foot.lerp(tip, 0.5) + up * long * 0.12
			for e: float in [-1.0, 1.0]: # deux pans en toit, avec une cassure à mi-branche
				var drop := side * e * wide - up * wide * 0.45
				for q: Array in [[foot, 0.0, mid, 0.5], [mid, 0.5, tip, 1.0]]:
					var p: Array[Vector3] = [q[0], q[2], q[2] + drop, q[0] + drop]
					var uv: Array[Vector2] = [Vector2(0.5, 1.0 - q[1]), Vector2(0.5, 1.0 - q[3]), Vector2(0.5 + e * 0.5, 1.0 - q[3]), Vector2(0.5 + e * 0.5, 1.0 - q[1])]
					for k: int in [0, 1, 2, 0, 2, 3]:
						st.set_normal((up + out * 0.5 + side * e * 0.35).normalized())
						st.set_uv(uv[k])
						st.add_vertex(p[k])
	return st.commit()


# ================= matières

## Matière d'un lot : la teinte vient de chaque pièce, le dessin et la patine de la bibliothèque.
static func batch_material(family: String, place: StringName) -> Material:
	if family != "sapin":
		return MaterialLibrary.decor(family, place)
	if not _mats.has(family):
		var shader := Shader.new()
		shader.code = FIR_SHADER
		var fir := ShaderMaterial.new()
		fir.shader = shader
		fir.set_shader_parameter("leaf", MaterialLibrary.texture("rameau"))
		_mats[family] = fir
	return _mats[family]


static func _noise(as_normal: bool) -> NoiseTexture2D:
	var key := "noise_n" if as_normal else "noise"
	if _mats.has(key):
		return _mats[key]
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.018
	n.fractal_octaves = 5
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.generate_mipmaps = true
	t.noise = n
	if as_normal:
		t.as_normal_map = true
		t.bump_strength = 6.0
	else:
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.74, 0.74, 0.74))
		ramp.set_color(1, Color(1.0, 1.0, 1.0))
		t.color_ramp = ramp
	_mats[key] = t
	return t


static func plain_material(color: Color) -> StandardMaterial3D:
	var key := "plain" + color.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.85
		_mats[key] = m
	return _mats[key]


static func glow_material(color: Color, energy: float) -> StandardMaterial3D:
	var key := "glow%s%.2f" % [color.to_html(), energy]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = energy
		m.roughness = 0.35
		_mats[key] = m
	return _mats[key]


# ================= pièces

func _color(mat: String, spread := 0.06) -> Color:
	var c: Color = COLORS[tint if mat == "stone" else mat]
	var k := 1.0 + rng.randf_range(-spread, spread) * 2.0
	return Color(c.r * k, c.g * k, c.b * k)


func put(kind: String, xf: Transform3D, mat := "stone", color := Color.TRANSPARENT) -> void:
	var cell := Vector3i((xf.origin / CELL).floor())
	var group := "stone"
	if kind == "fir":
		group = "sapin"
	elif mat == "wood":
		var s := xf.basis.get_scale() # une poutre montre son fil ; une porte, un plancher, un tonneau sont en planches
		group = "planche" if s.x + s.y + s.z - s[s.max_axis_index()] - s[s.min_axis_index()] > 0.5 else "wood"
	elif mat in ["iron", "gold", "snow"]:
		group = mat
	elif COVER.has(mat):
		group = COVER[mat]
	elif mat in PLAIN:
		group = "doux"
	elif kind == "rock" or mat == "rock":
		group = "roche"
	elif kind == "box" and (mat in MASONRY or mat == tint):
		var s := xf.basis.get_scale()
		var dims := [s.x, s.y, s.z]
		dims.sort()
		if dims[1] > 1.25: # un pan de mur est maçonné ; une pierre seule est un bloc
			group = "mur"
	var key := "%s|%s|%s|%s" % [kind, group, biome, cell]
	if not _batches.has(key):
		_batches[key] = { "kind": kind, "mat": group, "biome": biome, "xf": [], "col": [] }
	_batches[key]["xf"].append(xf)
	_batches[key]["col"].append(_color(mat) if color.a == 0.0 else color)


## Bloc visuel, avec collision facultative. rot est en radians (YXZ).
func box(center: Vector3, size: Vector3, mat := "stone", solid := true, rot := Vector3.ZERO) -> void:
	var basis_ := Basis.from_euler(rot)
	put("box", Transform3D(basis_.scaled_local(size), center), mat)
	if solid:
		collide(center, size, rot)


func collide(center: Vector3, size: Vector3, rot := Vector3.ZERO) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = Transform3D(Basis.from_euler(rot), center)
	_body.add_child(node)


func shape(kind: String, center: Vector3, size: Vector3, mat := "stone", rot := Vector3.ZERO) -> void:
	put(kind, Transform3D(Basis.from_euler(rot).scaled_local(size), center), mat)


func beam(a: Vector3, b: Vector3, thick: float, mat := "wood", solid := false) -> void:
	var d := b - a
	var length := d.length()
	if length < 0.01:
		return
	var up := Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT
	var basis_ := Basis.looking_at(d, up)
	put("box", Transform3D(basis_.scaled_local(Vector3(thick, thick, length)), (a + b) / 2), mat)
	if solid:
		collide((a + b) / 2, Vector3(thick, thick, length), basis_.get_euler())


## Dalle rectangulaire (dessus en y), pavée de carreaux inégaux.
func floor_rect(x0: float, x1: float, z0: float, z1: float, y: float, mat := "floor", tile := 1.6, thick := 0.5) -> void:
	if x1 - x0 < 0.05 or z1 - z0 < 0.05:
		return
	var center := Vector3((x0 + x1) / 2, y - thick / 2, (z0 + z1) / 2)
	collide(center, Vector3(x1 - x0, thick, z1 - z0))
	if mat == "snow": # nappe continue et congères, sans joints
		put("box", Transform3D(Basis().scaled(Vector3(x1 - x0, thick, z1 - z0)), center), "snow", COLORS["snow"])
		for i in int((x1 - x0) * (z1 - z0) / 22.0):
			var s := rng.randf_range(1.2, 3.4)
			put("rock", Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3(s * 1.5, 0.22, s)), Vector3(rng.randf_range(x0 + 1, maxf(x0 + 1, x1 - 1)), y, rng.randf_range(z0 + 1, maxf(z0 + 1, z1 - 1)))), "snow", COLORS["snow"].lightened(rng.randf() * 0.12))
		return
	put("box", Transform3D(Basis().scaled(Vector3(x1 - x0, thick - 0.1, z1 - z0)), center - Vector3(0, 0.05, 0)), "dark")
	var nx := maxi(1, roundi((x1 - x0) / tile))
	var nz := maxi(1, roundi((z1 - z0) / tile))
	var sx := (x1 - x0) / nx
	var sz := (z1 - z0) / nz
	for i in nx:
		for j in nz:
			var h := 0.1 + rng.randf_range(-0.015, 0.015)
			put("box", Transform3D(Basis().scaled(Vector3(sx - 0.05, h, sz - 0.05)), Vector3(x0 + (i + 0.5) * sx, y - 0.05 + (h - 0.1) / 2, z0 + (j + 0.5) * sz)), mat)


## Même chose avec un trou rectangulaire (Rect2 : x, z) pour laisser passer un escalier.
func floor_with_hole(x0: float, x1: float, z0: float, z1: float, y: float, hole: Rect2, mat := "floor", tile := 1.6) -> void:
	floor_with_holes(Rect2(x0, z0, x1 - x0, z1 - z0), [hole], y, mat, tile)


func floor_with_holes(area: Rect2, holes: Array[Rect2], y: float, mat := "floor", tile := 1.6) -> void:
	for r in cut(area, holes):
		floor_rect(r.position.x, r.end.x, r.position.y, r.end.y, y, mat, tile)


## Découpe un rectangle en bandes qui évitent les trous.
static func cut(area: Rect2, holes: Array[Rect2]) -> Array[Rect2]:
	var xs: Array[float] = [area.position.x, area.end.x]
	for h in holes:
		for x: float in [h.position.x, h.end.x]:
			if x > area.position.x and x < area.end.x and not xs.has(x):
				xs.append(x)
	xs.sort()
	var out: Array[Rect2] = []
	for i in xs.size() - 1:
		var mid := (xs[i] + xs[i + 1]) / 2
		var spans: Array = []
		for h in holes:
			if h.position.x < mid and h.end.x > mid:
				spans.append([h.position.y, h.end.y])
		spans.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
		var z := area.position.y
		for s: Array in spans:
			if s[0] > z:
				out.append(Rect2(xs[i], z, xs[i + 1] - xs[i], s[0] - z))
			z = maxf(z, s[1])
		if z < area.end.y:
			out.append(Rect2(xs[i], z, xs[i + 1] - xs[i], area.end.y - z))
	return out


## Hauteur du dessous de l'arc à la distance x du centre. kind : arch (brisé), round (plein cintre), rect.
static func arch_height(kind: String, w: float, h: float, x: float) -> float:
	var half := w / 2
	x = minf(absf(x), half)
	match kind:
		"arch": return h - w * 0.866 + sqrt(maxf(0.0, w * w - (half + x) * (half + x)))
		"round": return h - half + sqrt(maxf(0.0, half * half - x * x))
	return h


## Mur droit de a vers c (au pied), percé d'ouvertures.
## Ouverture : { s: distance depuis a, w, h, y: allège, kind: arch|round|rect|rose, glass: Color (facultatif) }
func wall(a: Vector3, c: Vector3, height: float, thick := 1.0, openings: Array = [], mat := "stone", dress := true) -> void:
	var length := a.distance_to(c)
	var dir := (c - a) / length
	var yaw := atan2(-dir.z, dir.x)
	var rot := Vector3(0, yaw, 0)
	var side := Vector3(-dir.z, 0, dir.x)
	var at := func(s: float, y: float, d := 0.0) -> Vector3: return a + dir * s + side * d + Vector3(0, y, 0)
	var sorted := openings.duplicate()
	sorted.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p["s"] < q["s"])
	var cursor := 0.0
	var solids: Array[Rect2] = []
	for o: Dictionary in sorted:
		var w: float = o["w"]
		var h: float = o["h"]
		var sill: float = o.get("y", 0.0)
		var kind: String = o.get("kind", "arch")
		var s0: float = o["s"] - w / 2
		if s0 > cursor + 0.01:
			solids.append(Rect2(cursor, 0, s0 - cursor, height))
		cursor = s0 + w
		if sill > 0.01:
			solids.append(Rect2(s0, 0, w, sill))
		if height > sill + h + 0.01:
			solids.append(Rect2(s0, sill + h, w, height - sill - h))
		_opening(at, rot, thick, o["s"], w, h, sill, kind, o)
	if cursor < length - 0.01:
		solids.append(Rect2(cursor, 0, length - cursor, height))
	for r in solids:
		box(at.call(r.position.x + r.size.x / 2, r.position.y + r.size.y / 2), Vector3(r.size.x, r.size.y, thick), mat, true, rot)
		if not dress:
			continue
		# pierres en saillie : jamais de paroi nue
		for i in int(r.size.x * r.size.y / 1.8):
			var size := Vector3(rng.randf_range(0.5, 1.15), rng.randf_range(0.28, 0.5), thick + rng.randf_range(0.06, 0.2))
			if r.size.x < size.x + 0.1 or r.size.y < size.y + 0.1:
				continue
			box(at.call(rng.randf_range(r.position.x + size.x / 2, r.end.x - size.x / 2), rng.randf_range(r.position.y + size.y / 2, r.end.y - size.y / 2)), size, mat, false, rot)
		if r.position.y < 0.01 and r.size.y > 2.0:
			box(at.call(r.position.x + r.size.x / 2, 0.35), Vector3(r.size.x + 0.02, 0.7, thick + 0.36), "trim", false, rot)
	if dress and height > 3.0:
		box(at.call(length / 2, height - 0.2), Vector3(length, 0.4, thick + 0.4), "trim", false, rot)


func _opening(at: Callable, rot: Vector3, thick: float, s: float, w: float, h: float, sill: float, kind: String, o: Dictionary) -> void:
	var n := maxi(8, int(w * 2.5))
	var strip := w / n
	var curve := "round" if kind == "rose" else kind
	if kind != "rect":
		for i in n:
			var x := -w / 2 + (i + 0.5) * strip
			var y := arch_height(curve, w, h, x)
			if h - y > 0.04:
				box(at.call(s + x, sill + (y + h) / 2), Vector3(strip + 0.01, h - y, thick), "stone", h - y > 0.5, rot)
				if kind == "rose":
					box(at.call(s + x, sill + (h - y) / 2), Vector3(strip + 0.01, h - y, thick), "stone", false, rot)
	# encadrement : claveaux et jambages
	var basis_ := Basis.from_euler(rot)
	var m := maxi(10, int(w * 3.5))
	var prev := Vector2(-w / 2, arch_height(curve, w, h, w / 2))
	for i in range(1, m + 1):
		var x := -w / 2 * cos(PI * i / m)
		var p := Vector2(x, arch_height(curve, w, h, x))
		var mid := (p + prev) / 2
		var seg := p - prev
		var roll := Basis(Vector3(0, 0, 1), atan2(seg.y, seg.x))
		var size := Vector3(seg.length() + 0.03, 0.34, thick + 0.3)
		put("box", Transform3D((basis_ * roll).scaled_local(size), at.call(s + mid.x, sill + mid.y)), "trim")
		if kind == "rose":
			put("box", Transform3D((basis_ * roll.inverse()).scaled_local(size), at.call(s + mid.x, sill + h - mid.y)), "trim")
		prev = p
	if kind != "rose":
		var spring := arch_height(curve, w, h, w / 2)
		for e: float in [-1.0, 1.0]:
			box(at.call(s + e * w / 2, sill + spring / 2), Vector3(0.34, spring, thick + 0.3), "trim", false, rot)
	if o.has("glass"):
		_glass(at, rot, s, w, h, sill, kind, o["glass"])
	elif sill > 0.6 and o.get("bars", false):
		for i in 3:
			box(at.call(s + (i - 1) * w / 4, sill + h / 2), Vector3(0.07, h, 0.07), "iron", false, rot)


## Vitrail : carreaux émissifs dans une résille de plomb.
func _glass(at: Callable, rot: Vector3, s: float, w: float, h: float, sill: float, kind: String, color: Color) -> void:
	var basis_ := Basis.from_euler(rot)
	if kind == "rose":
		var c: Vector3 = at.call(s, sill + h / 2)
		for ring in 3:
			var count: int = [1, 8, 16][ring]
			for i in count:
				var a := TAU * (i + 0.5 * ring) / count
				var r: float = [0.0, 0.42, 0.78][ring] * w / 2
				var size: float = [0.26, 0.24, 0.2][ring] * w / 2 * 2
				var hue := Color.from_hsv(fposmod(color.h + [0.0, 0.5, 0.92][ring] + (i % 2) * 0.06, 1.0), 0.75, 0.9)
				_glow("prism", Transform3D((basis_ * Basis(Vector3.RIGHT, PI / 2)).scaled_local(Vector3(size, 0.08, size)), c + basis_ * Vector3(cos(a) * r, sin(a) * r, 0)), hue)
		for i in 8:
			var spoke := basis_ * Basis(Vector3(0, 0, 1), PI * i / 8)
			put("box", Transform3D(spoke.scaled_local(Vector3(w, 0.12, 0.2)), c), "trim")
		return
	var rows := maxi(2, roundi(h / 0.9))
	var cols := maxi(2, roundi(w / 0.6))
	for i in cols:
		var x := -w / 2 + (i + 0.5) * w / cols
		var top := arch_height(kind, w, h, absf(x) + w / cols / 2)
		for j in rows:
			var y := (j + 0.5) * h / rows
			if y > top:
				continue
			var tone := Color.from_hsv(fposmod(color.h + rng.randf_range(-0.05, 0.05), 1.0), color.s, color.v * rng.randf_range(0.6, 1.1))
			_glow("box", Transform3D(basis_.scaled_local(Vector3(w / cols - 0.07, h / rows - 0.07, 0.08)), at.call(s + x, sill + y)), tone)
	collide(at.call(s, sill + h / 2), Vector3(w, h, 0.2), rot)


func _glow(kind: String, xf: Transform3D, color: Color) -> void:
	var key := "%s|glass|%s" % [kind, Vector3i((xf.origin / CELL).floor())]
	if not _batches.has(key):
		_batches[key] = { "kind": kind, "mat": "glass", "xf": [], "col": [] }
	_batches[key]["xf"].append(xf)
	_batches[key]["col"].append(color)


## Pilier octogonal à base et chapiteau. h : hauteur totale depuis le pied.
func pillar(foot: Vector3, h: float, r := 0.7, square := false) -> void:
	var kind := "box" if square else "prism"
	var d := r * 2
	put(kind, Transform3D(Basis().scaled(Vector3(d, h, d)), foot + Vector3(0, h / 2, 0)), "stone")
	for q: Array in [[0.25, 1.5, 0.5], [0.65, 1.28, 0.3], [h - 0.2, 1.5, 0.4], [h - 0.55, 1.28, 0.3], [h - 0.95, 1.12, 0.16]]:
		put(kind, Transform3D(Basis().scaled(Vector3(d * q[1], q[2], d * q[1])), foot + Vector3(0, q[0], 0)), "trim")
	if square: # pans gravés
		for k in 4:
			var b := Basis(Vector3.UP, k * PI / 2)
			for y: float in [h * 0.32, h * 0.62]:
				put("box", Transform3D((b * Basis(Vector3(0, 0, 1), PI / 4)).scaled_local(Vector3(r * 0.8, r * 0.8, 0.12)), foot + b * Vector3(0, y, r)), "trim")
	collide(foot + Vector3(0, h / 2, 0), Vector3(d * 1.25, h, d * 1.25))


## Nervure en arc brisé entre deux points hauts, pour les voûtes et les travées.
func rib(a: Vector3, b: Vector3, rise: float, thick := 0.4, mat := "trim") -> void:
	var prev := a
	for i in range(1, 13):
		var t := i / 12.0
		var p := a.lerp(b, t)
		p.y += rise * arch_height("arch", 1.0, 0.866, t - 0.5) / 0.866
		beam(prev, p, thick, mat)
		prev = p


## Volée droite. from : pied de la première marche (au centre), to : arête d'arrivée.
func stairs(from: Vector3, to: Vector3, width: float, mat := "floor", rail := false) -> void:
	var flat := Vector3(to.x - from.x, 0, to.z - from.z)
	var run := flat.length()
	var rise := to.y - from.y
	var n := maxi(1, roundi(absf(rise) / 0.22))
	var dir := flat / run
	var yaw := atan2(-dir.z, dir.x)
	for i in n:
		var y := from.y + rise * (i + 1) / n
		put("box", Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(run / n + 0.06, 0.34, width)), from + dir * (run * (i + 0.5) / n) + Vector3(0, y - from.y - 0.17, 0)), mat)
	# la collision est une rampe : montée fluide pour le joueur, continue pour la navigation
	var slope := atan2(rise, run)
	var basis_ := Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), slope)
	var length := Vector2(run, rise).length()
	collide((from + to) / 2 + basis_ * Vector3(0, -0.15, 0), Vector3(length, 0.3, width), basis_.get_euler())
	if rail:
		var side := Vector3(-dir.z, 0, dir.x)
		for e: float in [-1.0, 1.0]:
			var off := side * e * (width / 2 - 0.08)
			beam(from + off + Vector3(0, 1, 0), to + off + Vector3(0, 1, 0), 0.14, "wood")
			for i in range(0, n + 1, 3):
				var p := from.lerp(to, float(i) / n) + off
				beam(p, p + Vector3(0, 1, 0), 0.1, "wood")


## Escalier carré le long des quatre murs. Ordre des volées : gauche (vers le fond), fond, droite, avant.
## first : première volée. early : volées qui arrivent sur un plancher ; elles finissent 1,2 m avant l'angle.
## Les paliers sont aux angles. x0..x1, z0 (fond)..z1 (avant) : vide intérieur.
func square_stairs(x0: float, x1: float, z0: float, z1: float, w: float, y0: float, flights: int, rise: float, mat := "floor", first := 0, early: Array = []) -> void:
	var h := w / 2
	var corners: Array[Vector3] = [Vector3(x0 + h, 0, z1 - h), Vector3(x0 + h, 0, z0 + h), Vector3(x1 - h, 0, z0 + h), Vector3(x1 - h, 0, z1 - h)]
	for i in flights:
		var a := corners[(i + first) % 4]
		var b := corners[(i + first + 1) % 4]
		var d := (b - a).normalized()
		a.y = y0 + i * rise
		b.y = y0 + (i + 1) * rise
		stairs(a + d * h, b - d * (h + (1.2 if i in early else 0.0)), w, mat)
		if i < flights - 1:
			box(b - Vector3(0, 0.15, 0), Vector3(w, 0.3, w), mat)


## Trémie à réserver dans un plancher au-dessus de la volée i.
func stair_hole(x0: float, x1: float, z0: float, z1: float, w: float, i: int, early := 0.0) -> Rect2:
	match i % 4:
		0: return Rect2(x0, z0 + w + early, w, z1 - z0 - w - early)
		1: return Rect2(x0, z0, x1 - x0 - w - early, w)
		2: return Rect2(x1 - w, z0, w, z1 - z0 - w - early)
	return Rect2(x0 + w + early, z1 - w, x1 - x0 - w - early, w)


## Merlons le long d'une crête, quelques-uns cassés.
func crenels(a: Vector3, c: Vector3, thick := 0.7, ruin := 0.12) -> void:
	var length := a.distance_to(c)
	var dir := (c - a) / length
	var rot := Vector3(0, atan2(-dir.z, dir.x), 0)
	box((a + c) / 2 + Vector3(0, 0.45, 0), Vector3(length, 0.9, thick), "stone", true, rot)
	var n := maxi(2, roundi(length / 1.7))
	for i in n:
		var h := 0.9 if rng.randf() > ruin else rng.randf_range(0.15, 0.5)
		box(a + dir * (length * (i + 0.5) / n) + Vector3(0, 0.9 + h / 2, 0), Vector3(length / n * 0.58, h, thick), "stone", false, rot)
		if h > 0.8:
			box(a + dir * (length * (i + 0.5) / n) + Vector3(0, 1.86, 0), Vector3(length / n * 0.66, 0.14, thick + 0.16), "trim", false, rot)


func balustrade(a: Vector3, c: Vector3, mat := "trim") -> void:
	var length := a.distance_to(c)
	var dir := (c - a) / length
	var yaw := atan2(-dir.z, dir.x)
	beam(a + Vector3(0, 1.05, 0), c + Vector3(0, 1.05, 0), 0.26, mat)
	beam(a + Vector3(0, 0.12, 0), c + Vector3(0, 0.12, 0), 0.24, mat)
	var n := maxi(2, roundi(length / 0.7))
	for i in n + 1:
		var big := i % 6 == 0 or i == n
		var p := a.lerp(c, float(i) / n)
		put("prism", Transform3D(Basis().scaled(Vector3(0.42 if big else 0.2, 1.25 if big else 0.95, 0.42 if big else 0.2)), p + Vector3(0, 0.62 if big else 0.55, 0)), mat)
	collide((a + c) / 2 + Vector3(0, 0.6, 0), Vector3(length, 1.2, 0.26), Vector3(0, yaw, 0))


## Paroi rocheuse : des blocs taillés empilés autour d'une ligne.
func rocks(a: Vector3, c: Vector3, height: float, size := 3.0, mat := "rock", solid := true, snow := false) -> void:
	var length := a.distance_to(c)
	var dir := (c - a) / maxf(length, 0.01)
	var side := Vector3(-dir.z, 0, dir.x)
	var n := maxi(1, int(length / (size * 0.55)))
	var rows := maxi(1, int(height / (size * 0.7)))
	for i in n:
		for j in rows:
			var s := size * rng.randf_range(0.8, 1.35)
			var p := a + dir * (length * (i + rng.randf()) / n) + side * rng.randf_range(-0.2, 0.2) * size + Vector3(0, (j + 0.4) * height / rows, 0)
			var spin := Basis.from_euler(Vector3(rng.randf() * 0.4, rng.randf() * TAU, rng.randf() * 0.4))
			put("rock", Transform3D(spin.scaled_local(Vector3(s, s * 1.25, s)), p), mat)
			if snow and j == rows - 1:
				put("rock", Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3(s * 0.85, s * 0.35, s * 0.85)), p + Vector3(0, s * 0.5, 0)), "snow")
	if solid:
		collide((a + c) / 2 + Vector3(0, height / 2, 0), Vector3(length, height, size * 0.8), Vector3(0, atan2(-dir.z, dir.x), 0))


func rubble(center: Vector3, radius: float, count: int, mat := "stone") -> void:
	for i in count:
		var a := rng.randf() * TAU
		var r := radius * sqrt(rng.randf())
		var s := rng.randf_range(0.18, 0.62)
		put("box" if i % 3 else "rock", Transform3D(Basis.from_euler(Vector3(rng.randf() * 0.7, a * 3, rng.randf() * 0.7)).scaled_local(Vector3(s * 1.4, s, s)), center + Vector3(cos(a) * r, s * 0.3, sin(a) * r)), mat)


func banner(top: Vector3, h: float, w: float, yaw := 0.0, color := COLORS["cloth"]) -> void:
	var b := Basis(Vector3.UP, yaw)
	for i in 5:
		var x := (i - 2) * w / 5
		var l := h * (1.0 - 0.09 * absf(i - 2) - rng.randf() * 0.1)
		put("box", Transform3D((b * Basis(Vector3.UP, 0.18 * (1 if i % 2 else -1))).scaled_local(Vector3(w / 5 + 0.02, l, 0.05)), top + b * Vector3(x, -l / 2, 0.02 * (i % 2))), "cloth", color.darkened(0.12 * (i % 2)))
	beam(top + b * Vector3(-w * 0.6, 0, 0), top + b * Vector3(w * 0.6, 0, 0), 0.1, "iron")


## Statue de sentinelle, mains sur la garde de l'épée.
func sentinel(foot: Vector3, h: float, yaw := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw)
	var k := h / 8.0
	var add := func(kind: String, p: Vector3, s: Vector3, mat := "trim", rot := Vector3.ZERO) -> void:
		put(kind, Transform3D((b * Basis.from_euler(rot)).scaled_local(s * k), foot + b * (p * k)), mat)
	add.call("box", Vector3(0, 0.6, 0), Vector3(3.0, 1.2, 3.0), "stone")
	add.call("box", Vector3(0, 1.3, 0), Vector3(2.4, 0.3, 2.4))
	for e: float in [-1.0, 1.0]:
		add.call("box", Vector3(e * 0.42, 2.4, 0), Vector3(0.62, 2.1, 0.7))
		add.call("box", Vector3(e * 0.42, 1.6, 0.2), Vector3(0.66, 0.35, 1.0))
		add.call("rock", Vector3(e * 1.0, 5.75, 0), Vector3(1.05, 0.9, 1.05))
		add.call("box", Vector3(e * 0.95, 4.95, 0.35), Vector3(0.45, 1.5, 0.5), "trim", Vector3(-0.45, 0, e * 0.12))
		add.call("box", Vector3(e * 0.5, 4.35, 0.85), Vector3(0.9, 0.42, 0.42), "trim", Vector3(0, e * 0.5, 0))
	add.call("cone", Vector3(0, 3.7, -0.15), Vector3(3.0, 5.6, 2.0), "stone")
	add.call("box", Vector3(0, 5.35, 0), Vector3(1.9, 1.5, 1.15))
	add.call("box", Vector3(0, 4.35, 0), Vector3(1.5, 0.3, 1.1), "dark")
	add.call("prism", Vector3(0, 5.0, 0), Vector3(1.6, 1.9, 1.1))
	add.call("prism", Vector3(0, 6.7, 0.0), Vector3(1.0, 1.2, 1.05), "stone")
	add.call("box", Vector3(0, 6.62, 0.42), Vector3(0.56, 0.7, 0.3), "dark")
	add.call("cone", Vector3(0, 7.65, -0.05), Vector3(1.15, 0.9, 1.2), "stone")
	add.call("box", Vector3(0, 2.7, 1.0), Vector3(0.28, 3.2, 0.12), "iron")
	add.call("box", Vector3(0, 4.2, 1.0), Vector3(1.1, 0.16, 0.2), "iron")
	collide(foot + Vector3(0, h / 2, 0), Vector3(3.0 * k, h, 3.0 * k), Vector3(0, yaw, 0))


func crate(p: Vector3, s := 0.9) -> void:
	var yaw := rng.randf() * 0.8
	box(p + Vector3(0, s / 2, 0), Vector3(s, s, s), "wood", true, Vector3(0, yaw, 0))
	for y: float in [0.1, 0.9]:
		box(p + Vector3(0, s * y, 0), Vector3(s * 1.06, s * 0.12, s * 1.06), "wood", false, Vector3(0, yaw, 0))


func barrel(p: Vector3) -> void:
	shape("prism", p + Vector3(0, 0.55, 0), Vector3(0.8, 1.1, 0.8), "wood")
	for y: float in [0.2, 0.9]:
		shape("prism", p + Vector3(0, y, 0), Vector3(0.86, 0.08, 0.86), "iron")
	collide(p + Vector3(0, 0.55, 0), Vector3(0.75, 1.1, 0.75))


func fir(p: Vector3, h := 5.0) -> void:
	shape("prism", p + Vector3(0, h * 0.12, 0), Vector3(0.35, h * 0.3, 0.35), "wood")
	put("fir", Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3(h, h * 1.05, h)), p), "moss", Color(0.75, 0.8, 0.78).darkened(rng.randf() * 0.25))


# ================= feux et lumières

func light(p: Vector3, color: Color, energy := 2.0, reach := 9.0, id: StringName = &"", shadow := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.3
	l.shadow_enabled = shadow
	l.distance_fade_enabled = true
	l.distance_fade_begin = 45.0
	l.distance_fade_length = 12.0
	l.add_to_group(&"feux")
	add_child(l)
	if id != &"":
		named[id] = l
	return l


## Flamme low-poly et lumière vacillante. Le nœud renvoyé peut être caché ou montré.
func fire(p: Vector3, size := 1.0, color := Color(1.0, 0.5, 0.16), id: StringName = &"", smoke := false) -> Node3D:
	var node := Flame.new()
	node.position = p
	node.setup(size, color, smoke)
	add_child(node)
	if id != &"":
		named[id] = node
	return node


func brazier(p: Vector3, size := 1.0, id: StringName = &"", smoke := false) -> void:
	shape("prism", p + Vector3(0, 0.12 * size, 0), Vector3(0.95, 0.24, 0.95) * size, "trim")
	shape("prism", p + Vector3(0, 0.45 * size, 0), Vector3(0.36, 0.6, 0.36) * size, "trim")
	shape("cone", p + Vector3(0, 0.75 * size, 0), Vector3(1.2, 0.7, 1.2) * size, "iron", Vector3(PI, 0, 0))
	shape("prism", p + Vector3(0, 1.02 * size, 0), Vector3(1.15, 0.14, 1.15) * size, "iron")
	collide(p + Vector3(0, 0.55 * size, 0), Vector3(0.95, 1.1, 0.95) * size)
	fire(p + Vector3(0, 1.1 * size, 0), size, Color(1.0, 0.5, 0.16), id, smoke)


## Torche murale ; out : direction qui s'éloigne du mur.
func torch(p: Vector3, out: Vector3) -> void:
	beam(p, p + out * 0.35 + Vector3(0, 0.45, 0), 0.1, "iron")
	fire(p + out * 0.36 + Vector3(0, 0.5, 0), 0.5)


func crystals(p: Vector3, size: float, color: Color, id: StringName = &"") -> void:
	var group := Node3D.new()
	group.position = p
	add_child(group)
	for i in 6:
		var a := i * TAU / 6 + rng.randf()
		var mesh := MeshInstance3D.new()
		mesh.mesh = unit_mesh("crystal")
		mesh.material_override = glow_material(color, 1.1)
		var h := size * rng.randf_range(0.5, 1.2)
		mesh.transform = Transform3D(Basis.from_euler(Vector3(sin(a) * 0.5, a, -cos(a) * 0.5)).scaled_local(Vector3(h * 0.3, h, h * 0.3)), Vector3(cos(a), 0, sin(a)) * size * 0.28 + Vector3(0, h * 0.4, 0))
		group.add_child(mesh)
	var l := light(p + Vector3(0, size, 0), color, 1.6, size * 6.0)
	l.reparent.call_deferred(group)
	if id != &"":
		named[id] = group


## Élément mobile avec collision (porte, herse, pont). Déplacé par InteriorBase.move_to().
func mover(id: StringName, center: Vector3, size: Vector3, mat := "stone", bars := false) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.name = String(id)
	body.position = center
	body.sync_to_physics = false
	var col := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = size
	col.shape = form
	body.add_child(col)
	var parts: Array = []
	if bars:
		for i in int(size.x / 0.5) + 1:
			parts.append([Vector3(-size.x / 2 + i * size.x / int(size.x / 0.5), 0, 0), Vector3(0.14, size.y, 0.14)])
		for i in int(size.y / 0.8) + 1:
			parts.append([Vector3(0, -size.y / 2 + i * size.y / int(size.y / 0.8), 0), Vector3(size.x, 0.12, 0.18)])
	else:
		var nx := maxi(1, roundi(size.x / 1.2))
		var ny := maxi(1, roundi(size.y / 1.2))
		var nz := maxi(1, roundi(size.z / 1.2))
		for i in nx:
			for j in ny:
				for k in nz:
					parts.append([Vector3((i + 0.5) * size.x / nx - size.x / 2, (j + 0.5) * size.y / ny - size.y / 2, (k + 0.5) * size.z / nz - size.z / 2), Vector3(size.x / nx - 0.04, size.y / ny - 0.04, size.z / nz - 0.04)])
	for q: Array in parts:
		var m := MeshInstance3D.new()
		m.mesh = unit_mesh("box")
		m.position = q[0]
		m.scale = q[1]
		m.material_override = MaterialLibrary.decor(mat if mat in ["iron", "gold", "wood"] else "stone", biome, (COLORS[tint if mat == "stone" else mat] as Color).lightened(0.04 * rng.randi_range(0, 2)), true)
		body.add_child(m)
	add_child(body)
	named[id] = body
	return body


## Nappe de lave animée. Mortelle : elle renvoie au dernier point sûr.
func lava(center: Vector3, size: Vector2, id: StringName = &"") -> void:
	var node := Node3D.new()
	node.position = center
	add_child(node)
	var plane := PlaneMesh.new()
	plane.size = size
	var mesh := MeshInstance3D.new()
	mesh.mesh = plane
	mesh.material_override = MaterialLibrary.lava()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mesh)
	node.add_child(HazardArea.make(Vector3(size.x, 1.2, size.y), Vector3(0, -0.35, 0)))
	if id != &"":
		named[id] = node


func lava_vein(a: Vector3, c: Vector3, thick: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = unit_mesh("rock")
	m.material_override = glow_material(Color(1.0, 0.2, 0.02), 1.8)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.transform = Transform3D(Basis.looking_at(c - a, Vector3.RIGHT).scaled_local(Vector3(thick * 1.6, thick, a.distance_to(c) * 1.35)), (a + c) / 2)
	add_child(m)


## Grand bloc qui masque ce qui est derrière lui (élagage par occlusion).
func occluder(center: Vector3, size: Vector3) -> void:
	var o := OccluderInstance3D.new()
	var form := BoxOccluder3D.new()
	form.size = size
	o.occluder = form
	o.position = center
	add_child(o)


# ================= assemblage

## À appeler une fois toutes les pièces posées : crée les MultiMeshInstance3D.
func finish() -> void:
	for key: String in _batches:
		var data: Dictionary = _batches[key]
		var xf: Array = data["xf"]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = unit_mesh(data["kind"])
		mm.instance_count = xf.size()
		for i in xf.size():
			mm.set_instance_transform(i, xf[i])
			mm.set_instance_color(i, data["col"][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = _glass_material() if data["mat"] == "glass" else batch_material(data["mat"], data["biome"])
		if data["mat"] == "glass":
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	_batches.clear()


static func _glass_material() -> StandardMaterial3D:
	if not _mats.has("glass"):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.albedo_color = Color(1.7, 1.7, 1.7)
		_mats["glass"] = m
	return _mats["glass"]


func piece_count() -> int:
	var n := 0
	for child in get_children():
		if child is MultiMeshInstance3D:
			n += (child as MultiMeshInstance3D).multimesh.instance_count
	return n
