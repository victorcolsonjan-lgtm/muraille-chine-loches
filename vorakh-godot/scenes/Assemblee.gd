extends Node3D
## L'Assemblée : tous les personnages réunis, la nuit, sur l'escalier des ruines gothiques, d'après l'image de référence.
## Rang de devant : les mercenaires et Vaelen. Au milieu : les entités. Au fond : les spectres.

const FRONT := { "ecorcheur": -4.4, "vaelen": -3.05, "avantgarde": -1.72, "arbaletrier": -0.38, "massacreur": 0.95, "duelliste": 2.5, "alchimiste": 3.95 }
const MIDDLE := { "heraut": -4.3, "horloge": -2.85, "observateur": -1.4, "penitent": 0.02, "porteur": 1.42, "scribe": 2.72, "souverain": 4.15 }
const BACK := { "voyant": -3.9, "neige": -2.45, "mineur": -1.05, "banshee": 0.36, "revenant": 1.5, "braises": 2.8, "ciel": 4.1 }
const LANTERNS := ["heraut", "observateur", "penitent", "porteur", "souverain", "voyant"]
## Quatre veilleurs que l'image ne montre pas : ils gardent les arcades.
const WATCH := { "tour": Vector3(-5.2, 2.2, -13.4), "tisserande": Vector3(5.2, 2.2, -13.6), "automate": Vector3(-1.5, 2.2, -12.6), "erudit": Vector3(1.6, 2.2, -12.9) }
const STEP := 1.56

var b: InteriorBuilder


func _ready() -> void:
	b = InteriorBuilder.new(31)
	b.biome = &"fantome"
	b.tint = "stone"
	add_child(b)
	_ground()
	for e: float in [-1.0, 1.0]:
		_parapet(e)
		_side(e)
		_arcade(e)
	_far()
	b.finish()
	_people()
	_night()


func _ground() -> void:
	b.floor_rect(-14, 14, 0.4, 12, 0.0, "floor", 1.25)
	_steps(Vector3(0, 0, 0.6), -4.2, 0.0, 6, 0.26, 9.9)
	b.floor_rect(-9, 9, -8.4, -4.2, STEP, "floor", 1.3)
	_steps(Vector3(0, STEP, -8.4), -9.4, STEP, 3, 0.2134, 11.0)
	b.floor_rect(-12, 12, -20, -9.4, 2.2, "floor", 1.4)
	for i in 46: # touffes d'herbe au pied des marches et entre les dalles
		var p := Vector3(b.rng.randf_range(-7.5, 7.5), 0, b.rng.randf_range(0.5, 0.8) if i < 26 else b.rng.randf_range(1.0, 6.0))
		_grass(p, 0.32 if i < 26 else 0.16)


## Marches en dalles inégales, au nez usé.
func _steps(foot: Vector3, back: float, y0: float, count: int, rise: float, width: float) -> void:
	var run := (foot.z - back) / count
	for i in count:
		var x := -width / 2
		while x < width / 2 - 0.05:
			var w := minf(b.rng.randf_range(0.9, 1.9), width / 2 - x)
			var top := y0 + rise * (i + 1) - b.rng.randf_range(0.0, 0.018)
			b.box(Vector3(x + w / 2, top - 0.21, foot.z - run * (i + 0.5) + b.rng.randf_range(-0.015, 0.02)), Vector3(w - 0.018, 0.42, run + 0.05), "floor", false, Vector3(b.rng.randf_range(-0.008, 0.008), 0, b.rng.randf_range(-0.006, 0.006)))
			x += w
	b.collide(Vector3(0, y0 + rise * count / 2 - 0.15, (foot.z + back) / 2), Vector3(width, 0.3, Vector2(foot.z - back, rise * count).length()), Vector3(atan2(rise * count, foot.z - back), 0, 0))


func _grass(p: Vector3, h: float) -> void:
	for i in 13:
		var lean := Vector3(b.rng.randf_range(-0.5, 0.5), 1, b.rng.randf_range(-0.5, 0.5)).normalized() * h * b.rng.randf_range(0.5, 1.3)
		var foot := p + Vector3(b.rng.randf_range(-0.16, 0.16), 0, b.rng.randf_range(-0.1, 0.1))
		b.beam(foot, foot + lean * 0.6, 0.012, "moss")
		b.beam(foot + lean * 0.6, foot + lean + Vector3(lean.x, -0.02, lean.z) * 0.5, 0.008, "moss")


## Rampe de pierre de part et d'autre de l'escalier, et piédestal du brasero.
func _parapet(e: float) -> void:
	var x := e * 5.4
	var from := Vector3(x, 0.65, 0.9)
	var to := Vector3(x, STEP + 0.65, -4.2)
	b.beam(from - Vector3(0, 0.35, 0), to - Vector3(0, 0.35, 0), 0.95, "stone")
	b.beam(from + Vector3(0, 0.22, 0), to + Vector3(0, 0.22, 0), 0.4, "trim")
	b.beam(from + Vector3(0.36, 0.22, 0), to + Vector3(0.36, 0.22, 0), 0.4, "trim")
	b.beam(from + Vector3(-0.36, 0.22, 0), to + Vector3(-0.36, 0.22, 0), 0.4, "trim")
	b.box(Vector3(x, 0.5, 1.2), Vector3(1.3, 1.0, 1.0), "stone")
	b.box(Vector3(x, 1.07, 1.2), Vector3(1.5, 0.2, 1.2), "trim")
	var c := Vector3(e * 5.35, STEP, -5.0)
	b.box(c + Vector3(0, 0.6, 0), Vector3(1.7, 1.2, 1.7), "stone")
	for q: Array in [[0.14, 2.0, 0.28], [1.18, 1.9, 0.14], [1.32, 2.1, 0.18]]:
		b.box(c + Vector3(0, q[0], 0), Vector3(q[1], q[2], q[1]), "trim", false)
	Kit.basket(b, c + Vector3(0, 1.41, 0), 1.0)
	var post := Vector3(e * 2.05, 2.2, -10.7)
	b.box(post + Vector3(0, 0.55, 0), Vector3(1.0, 1.1, 1.0), "stone")
	b.box(post + Vector3(0, 1.16, 0), Vector3(1.25, 0.16, 1.25), "trim", false)
	Kit.basket(b, post + Vector3(0, 1.24, 0), 0.62)


## Hautes murailles latérales, percées d'arcs brisés à colonnettes.
func _side(e: float) -> void:
	var a := Vector3(e * 8.3, 0, 5.5)
	var c := Vector3(e * 6.9, 0, -11.0)
	var openings := [{ "s": 4.4, "w": 3.6, "h": 6.4 }, { "s": 11.6, "w": 3.6, "h": 7.2, "y": 0.8 }]
	b.wall(a, c, 8.2, 1.4, openings, "ruin")
	_courses(a, c, 8.2, 11.5, 8.6, 1.3)
	var dir := (c - a).normalized()
	var out := Vector3(-e * absf(dir.z), 0, e * dir.x * signf(dir.z)).normalized()
	for s: float in [2.1, 6.9, 9.3, 14.0]:
		_shafts(a + dir * s + Vector3(-e * 0.85, 0, 0), 4.4)
	for i in 5:
		_ivy(a + dir * b.rng.randf_range(1, 15) + Vector3(-e * 0.86, 9.6 - (i % 2) * 3.0, 0), dir, b.rng.randf_range(2.0, 4.6))


## Faisceau de colonnettes avec chapiteau.
func _shafts(foot: Vector3, h: float) -> void:
	for q: Vector3 in [Vector3(0, 0, -0.26), Vector3(0, 0, 0.26), Vector3(0.12, 0, 0), Vector3(-0.12, 0, 0)]:
		b.shape("prism", foot + q + Vector3(0, h / 2, 0), Vector3(0.3, h, 0.3), "stone")
	for q: Array in [[0.2, 1.0, 0.4], [0.5, 0.86, 0.2], [h, 1.0, 0.26], [h - 0.25, 0.84, 0.24]]:
		b.box(foot + Vector3(0, q[0], 0), Vector3(0.72 * q[1], q[2], 1.05 * q[1]), "trim", false)


## Arcade du fond, éventrée vers le centre.
func _arcade(e: float) -> void:
	var a := Vector3(e * 7.6, 2.2, -11.6)
	var c := Vector3(e * 1.35, 2.2, -11.6)
	b.wall(a, c, 5.0, 1.1, [{ "s": 3.2, "w": 2.9, "h": 4.7 }], "ruin")
	_courses(a, c, 5.0, 7.0, 4.9, 1.05)
	for x: float in [1.35, 5.1]:
		_shafts(a + Vector3(-e * x, 0, 0.62), 2.4)
	# départ d'un arc écroulé au-dessus du vide
	for i in 3:
		var x := -1.7 + i * 0.3
		var y0 := InteriorBuilder.arch_height("arch", 3.4, 5.4, x)
		var y1 := InteriorBuilder.arch_height("arch", 3.4, 5.4, x + 0.3)
		b.box(c + Vector3(-e * (x + 1.85), (y0 + y1) / 2 + 0.2, 0), Vector3(Vector2(0.3, y1 - y0).length() + 0.04, 0.42, 1.1), "trim", false, Vector3(0, 0, -e * atan2(y1 - y0, 0.3)))
		b.box(c + Vector3(-e * (x + 1.85), (y1 + 0.4 + 5.3 - i * 0.5) / 2, 0), Vector3(0.32, maxf(0.2, 4.9 - i * 0.5 - y1), 0.95), "ruin", false)
	_ivy(a + Vector3(-e * 5.4, 5.2, 0.58), Vector3(1, 0, 0), 2.8)
	_ivy(a + Vector3(-e * 1.2, 6.6, 0.58), Vector3(1, 0, 0), 2.2)
	b.rubble(Vector3(e * 1.9, 2.2, -12.4), 1.7, 16, "ruin")
	b.rubble(Vector3(e * 6.0, STEP, -7.4), 1.0, 9, "stone")
	b.rubble(Vector3(e * 6.7, 0, 1.6), 1.2, 9, "stone")


## Assises de pierres au-dessus d'un mur : la crête descend de h0 à h1 et s'ébrèche.
func _courses(a: Vector3, c: Vector3, base: float, h0: float, h1: float, thick: float) -> void:
	var length := a.distance_to(c)
	var dir := (c - a) / length
	var yaw := atan2(-dir.z, dir.x)
	var y := base
	var row := 0
	while y < maxf(h0, h1):
		var s := -0.35 * (row % 2)
		while s < length:
			var w := b.rng.randf_range(0.6, 1.0)
			var crest := lerpf(h0, h1, clampf(s / length, 0, 1)) + sin(s * 1.7 + a.x) * 0.55 + sin(s * 0.6) * 0.5
			if y + 0.42 < crest + b.rng.randf_range(-0.35, 0.2):
				b.box(a + dir * (s + w / 2) + Vector3(0, y + 0.21, 0), Vector3(w - 0.03, 0.41, thick * b.rng.randf_range(0.92, 1.06)), "ruin", false, Vector3(0, yaw, 0))
			s += w
		y += 0.42
		row += 1


func _ivy(top: Vector3, along: Vector3, h: float) -> void:
	for k in 5:
		var p := top + along * b.rng.randf_range(-0.7, 0.7)
		var y := 0.0
		while y < h * b.rng.randf_range(0.5, 1.1):
			p += along * b.rng.randf_range(-0.09, 0.09) + Vector3(0, -0.11, 0)
			y += 0.11
			for j in 3:
				var size := b.rng.randf_range(0.07, 0.15)
				b.shape("box", p + along * b.rng.randf_range(-0.13, 0.13) + Vector3(0, b.rng.randf_range(-0.06, 0.06), 0), Vector3(size, size, 0.012), "moss", Vector3(b.rng.randf_range(-0.7, 0.3), atan2(-along.z, along.x) + b.rng.randf_range(-0.6, 0.6), b.rng.randf_range(0, 3)))


## Silhouettes dans la brume : nef éventrée, pans de murs, donjon.
func _far() -> void:
	var a := Vector3(-13, 0, -25)
	b.wall(a, Vector3(5, 0, -25), 8.0, 1.6, [{ "s": 5.0, "w": 2.6, "h": 6.6 }, { "s": 12.6, "w": 3.0, "h": 6.4 }])
	_courses(a, Vector3(5, 0, -25), 8.0, 11.5, 8.6, 1.6)
	b.wall(Vector3(1.6, 0, -23), Vector3(6.2, 0, -23), 10.5, 1.4, [{ "s": 2.4, "w": 1.7, "h": 4.6, "y": 4.4 }])
	for x: float in [-9.0, -2.0]:
		b.box(Vector3(x, 6, -27), Vector3(2.4, 13 + x * 0.3, 2.4), "stone")
	Kit.tower(b, Vector3(10.5, 0, -27), 8.5, 22.0)
	b.box(Vector3(6.4, 7, -24.6), Vector3(1.6, 14, 2.4), "stone")
	Kit.dead_tree(b, Vector3(-1.4, 1, -19), 6.0)


func _people() -> void:
	for x: String in FRONT:
		_stand(x, Vector3(FRONT[x], 0, 2.1 + 0.25 * absf(sin(FRONT[x]))))
	for x: String in MIDDLE:
		_stand(x, Vector3(MIDDLE[x], 0.26 * 3, -1.4))
	for x: String in BACK:
		_stand(x, Vector3(BACK[x], STEP + 0.12, -5.6))
	for x: String in WATCH:
		_stand(x, WATCH[x])


func _stand(title: String, at: Vector3) -> void:
	var p := HumanoidMercenaryBuilder.new()
	p.name = title
	p.character = title
	p.position = at
	p.rotation.y = -at.x * 0.035
	add_child(p)
	if title in LANTERNS: # la lanterne éclaire vraiment celui qui la porte
		var hand := p.find_child("HandSocket_L", true, false) as Node3D
		var where: Vector3 = p.to_global(p.to_local(hand.global_position)) if hand else at + Vector3(0.5, 0.9, 0.2)
		b.light(where + Vector3(0, -0.35, 0.28), Color(1.0, 0.7, 0.4), 0.8, 2.6)


func _night() -> void:
	var e := Environment.new()
	InteriorBase.configure_environment(e, { "sky": Color(0.03, 0.04, 0.06), "ambient": Color(0.42, 0.55, 0.78), "ambient_energy": 0.55, "fog": Color(0.115, 0.155, 0.21), "fog_density": 0.03, "volumetric": 0.012, "exposure": 1.35 })
	if RenderingServer.get_current_rendering_method() != "forward_plus": # huit lumières par objet au plus : le clair de lune compense
		e.ambient_light_energy = 1.3
	var sky := WorldSky.new()
	add_child(sky)
	sky.setup(e)
	sky.show_look({ "top": Color(0.012, 0.018, 0.034), "low": Color(0.10, 0.135, 0.19), "cloud": Color(0.17, 0.215, 0.29), "cover": 0.72, "stars": 0.0, "aurora": 0.0, "ember": 0.0, "sun": Color.WHITE, "power": 0.0 })
	e.fog_height = 1.0
	e.fog_height_density = 0.09
	var world := WorldEnvironment.new()
	world.environment = e
	add_child(world)
	for q: Array in [[Vector3(-34, 152, 0), Color(0.6, 0.75, 1.0), 1.15, true], [Vector3(-28, -24, 0), Color(0.62, 0.72, 0.9), 0.75, false]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = q[0]
		l.light_color = q[1]
		l.light_energy = q[2]
		l.shadow_enabled = q[3]
		l.light_angular_distance = 1.5
		add_child(l)
	for x: float in [-7.0, 0.0, 7.0]: # chaleur des braseros sur les visages
		b.light(Vector3(x * 0.95, 3.4, 6.5), Color(1.0, 0.74, 0.5), 1.1, 9.0)
	for q: Array in [[-20.0, 9.0, 0.9], [-13.5, 5.0, 0.7], [-8.9, 3.4, 0.6], [-4.6, 2.2, 0.45], [-0.6, 1.5, 0.34], [1.4, 1.1, 0.3], [3.6, 0.8, 0.25]]:
		var m := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(30, q[1])
		m.mesh = quad
		m.material_override = MaterialLibrary.mist(Color(0.40, 0.49, 0.6), q[2])
		var ground := 2.2 if q[0] < -9.4 else (STEP if q[0] < -4.2 else (0.2 if q[0] < 0.0 else 0.0))
		m.position = Vector3(0, ground + float(q[1]) / 2 - 0.1, q[0])
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	var cam := Camera3D.new()
	cam.fov = 33
	add_child(cam)
	cam.position = Vector3(0, 2.6, 11.6)
	cam.look_at(Vector3(0, 2.15, -4))
	cam.current = true
	var a := OS.get_cmdline_user_args() # réglage de cadre pour les photos : x y z visée-x visée-y visée-z champ
	if a.size() > 8:
		cam.position = Vector3(float(a[2]), float(a[3]), float(a[4]))
		cam.look_at(Vector3(float(a[5]), float(a[6]), float(a[7])))
		cam.fov = float(a[8])
