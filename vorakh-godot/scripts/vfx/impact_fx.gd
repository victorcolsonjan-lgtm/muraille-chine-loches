class_name ImpactFx
extends RefCounted
## Effets d'impact : étincelles, éclats de pierre, poussière, eau, onde et sol fendu.
## Tout est en CPUParticles3D : même rendu sur PC, mobile et web. Chaque effet s'efface seul.

const CRACK := "shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix;
uniform sampler2D mask : filter_linear_mipmap_anisotropic;
uniform float heat = 1.0;
uniform float fade = 1.0;
uniform float grow = 1.0;
void fragment() {
	vec4 c = texture(mask, UV);
	float r = length(UV - 0.5) * 2.0;
	float open = smoothstep(grow, grow - 0.25, r);
	ALBEDO = vec3(0.012) + vec3(1.7, 0.36, 0.04) * heat * c.r * smoothstep(0.55, 0.0, r) + vec3(0.22, 0.035, 0.004) * heat * c.g * smoothstep(0.45, 0.0, r);
	ALPHA = max(c.r, c.g * 0.30) * open * fade * smoothstep(1.0, 0.7, r);
}"
const WAVE := "shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
uniform sampler2D smoke : filter_linear_mipmap;
uniform float t = 0.0;
uniform vec3 tint : source_color = vec3(0.5);
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / TAU + 0.5;
	float n = texture(smoke, vec2(a, 0.25)).a * 0.6 + texture(smoke, vec2(fract(a * 3.0) * 0.4 + 0.05, 0.7)).a * 0.6;
	float front = mix(0.12, 0.95, 1.0 - pow(1.0 - t, 2.6));
	float ring = smoothstep(front - 0.22, front, r) * smoothstep(front + 0.03, front, r);
	ALBEDO = tint;
	ALPHA = ring * (0.35 + n) * pow(1.0 - t, 1.5) * 0.75;
}"
## Teinte de la poussière et présence d'eau, par biome.
const GROUND := {
	&"neige": [Color(0.72, 0.78, 0.86), 0.0], &"interieur": [Color(0.42, 0.39, 0.35), 0.0], &"mines": [Color(0.30, 0.27, 0.23), 0.5],
	&"lave": [Color(0.24, 0.20, 0.19), 0.0], &"crypte": [Color(0.30, 0.34, 0.34), 1.0], &"ruines": [Color(0.42, 0.38, 0.30), 0.3],
	&"fantome": [Color(0.30, 0.33, 0.31), 0.8], &"celeste": [Color(0.62, 0.56, 0.48), 0.0],
}

static var _shared := {}


## Part des particules gardée selon le profil graphique.
static func density() -> float:
	return [0.3, 0.5, 0.8, 1.0][clampi(MaterialLibrary.quality(), 0, 3)]


## Choc complet au sol. force : 0.3 (saut) à 1 (grande chute). skid : direction où partent éclats et étincelles.
static func ground(parent: Node, at: Vector3, force: float, biome: StringName, skid := Vector3.ZERO) -> void:
	var g: Array = GROUND.get(biome, GROUND[&"interieur"])
	dust(parent, at, force, g[0])
	if force < 0.35:
		return
	sparks(parent, at + Vector3(0, 0.05, 0), int(70 * force), (Vector3.UP * 0.8 + skid).normalized(), 62.0, 3.0 + 4.0 * force)
	debris(parent, at, int(26 * force), skid)
	if g[1] > 0.0:
		water(parent, at, int(90 * force * g[1]))
	if force > 0.6:
		wave(parent, at, 1.5 * force, g[0])
		cracks(parent, at, 0.8 * force)
	flash(parent, at + Vector3(0, 0.25, 0), 0.9 * force)


## Traits de métal en fusion, étirés dans le sens de leur course.
static func sparks(parent: Node, at: Vector3, amount: int, dir := Vector3.UP, spread := 180.0, speed := 4.5, life := 0.55) -> CPUParticles3D:
	var p := _emitter(parent, at, amount, life, dir, spread, speed * 0.25, speed)
	p.gravity = Vector3(0, -9.0, 0)
	p.damping_min = 0.5
	p.damping_max = 2.5
	p.particle_flag_align_y = true
	p.scale_amount_min = 0.35
	p.scale_amount_max = 1.25
	p.scale_amount_curve = _curve([1.0, 0.8, 0.0])
	p.color_ramp = _ramp([Color(2.2, 0.85, 0.16), Color(1.9, 0.42, 0.04), Color(0.9, 0.12, 0.01, 0.0)])
	p.mesh = _once("trait", func() -> Mesh:
		var m := BoxMesh.new()
		m.size = Vector3(0.003, 0.062, 0.003)
		m.material = _glow()
		return m)
	return p


## Éclats de pierre : trois formes, projetés puis retombés.
static func debris(parent: Node, at: Vector3, amount: int, skid := Vector3.ZERO) -> void:
	for i in 3:
		var p := _emitter(parent, at, maxi(1, amount / 3), 1.1, (Vector3.UP + skid * 0.6).normalized(), 58.0, 1.2, 4.4)
		p.gravity = Vector3(0, -11.0, 0)
		p.angle_min = -180.0
		p.angle_max = 180.0
		p.angular_velocity_min = -500.0
		p.angular_velocity_max = 500.0
		p.particle_flag_rotate_y = true
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.10
		p.scale_amount_min = 0.25
		p.scale_amount_max = 1.5
		p.scale_amount_curve = _curve([1.0, 1.0, 0.85, 0.0])
		p.mesh = _once("eclat%d" % i, _chunk.bind(i))


static func dust(parent: Node, at: Vector3, force: float, tint: Color) -> void:
	var p := _emitter(parent, at + Vector3(0, 0.08, 0), int(12 + 40 * force), 1.1 + force * 0.8, Vector3(0, 0.45, 0), 180.0, 0.5, 1.2 + 2.0 * force)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.18
	p.emission_ring_inner_radius = 0.03
	p.emission_ring_height = 0.05
	p.flatness = 0.72
	p.gravity = Vector3(0, 0.35, 0)
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -30.0
	p.angular_velocity_max = 30.0
	p.anim_offset_max = 1.0
	p.scale_amount_min = 0.35 + 0.25 * force
	p.scale_amount_max = 0.8 + 0.8 * force
	p.scale_amount_curve = _curve([0.3, 0.8, 1.0, 1.15])
	p.color = tint
	p.color_ramp = _ramp([Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
	p.mesh = _puff()


static func water(parent: Node, at: Vector3, amount: int) -> void:
	var p := _emitter(parent, at, amount, 0.75, Vector3.UP, 38.0, 1.2, 4.6)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.16
	p.emission_ring_inner_radius = 0.1
	p.emission_ring_height = 0.01
	p.particle_flag_align_y = true
	p.gravity = Vector3(0, -10.5, 0)
	p.scale_amount_min = 0.25
	p.scale_amount_max = 1.3
	p.scale_amount_curve = _curve([1.0, 0.9, 0.4])
	p.mesh = _once("goutte", func() -> Mesh:
		var s := SphereMesh.new()
		s.radius = 0.0035
		s.height = 0.020
		s.radial_segments = 6
		s.rings = 4
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.50, 0.60, 0.68, 0.5)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.05
		m.metallic_specular = 0.9
		m.rim_enabled = true
		s.material = m
		return s)


## Anneau de poussière rasant.
static func wave(parent: Node, at: Vector3, radius: float, tint: Color) -> void:
	var q := _plate(parent, at + Vector3(0, 0.05, 0), radius * 2.0, WAVE)
	var m := q.material_override as ShaderMaterial
	m.set_shader_parameter("smoke", load("res://textures/fumee.webp"))
	m.set_shader_parameter("tint", tint)
	var tw := q.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("t", v), 0.0, 1.0, 0.6)
	tw.tween_callback(q.queue_free)


## Sol fendu : s'ouvre d'un coup, rougeoie, refroidit, disparaît.
static func cracks(parent: Node, at: Vector3, radius: float) -> void:
	var q := _plate(parent, at + Vector3(0, 0.022, 0), radius * 2.0, CRACK)
	q.rotation.y = randf() * TAU
	var m := q.material_override as ShaderMaterial
	m.set_shader_parameter("mask", load("res://textures/fissures.webp"))
	var tw := q.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("grow", v), 0.2, 1.3, 0.12)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("heat", v), 1.0, 0.0, 1.6)
	tw.tween_interval(2.0)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("fade", v), 1.0, 0.0, 1.5)
	tw.tween_callback(q.queue_free)


static func flash(parent: Node, at: Vector3, energy: float) -> void:
	if MaterialLibrary.quality() == 0:
		return
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.56, 0.2)
	l.light_energy = energy
	l.omni_range = 3.2
	parent.add_child(l)
	l.global_position = at
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_callback(l.queue_free)


# ---------------- fabrique

static func _emitter(parent: Node, at: Vector3, amount: int, life: float, dir: Vector3, spread: float, v0: float, v1: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.96
	p.amount = maxi(1, int(amount * density()))
	p.lifetime = life
	p.lifetime_randomness = 0.45
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = v0
	p.initial_velocity_max = v1
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = at
	p.add_to_group(&"impacts")
	p.finished.connect(p.queue_free)
	p.emitting = true
	return p


static func _plate(parent: Node, at: Vector3, size: float, code: String) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	q.mesh = plane
	var m := ShaderMaterial.new()
	m.shader = _once(code.md5_text(), func() -> Shader:
		var s := Shader.new()
		s.code = code
		return s)
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.add_to_group(&"impacts")
	parent.add_child(q)
	q.global_position = at
	return q


static func _once(key: String, make: Callable) -> Variant:
	if not _shared.has(key):
		_shared[key] = make.call()
	return _shared[key]


static func _glow() -> StandardMaterial3D:
	return _once("braise", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.vertex_color_use_as_albedo = true
		return m)


static func _puff() -> Mesh:
	return _once("bouffee", func() -> Mesh:
		var q := QuadMesh.new()
		q.size = Vector2(0.6, 0.6)
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://textures/fumee.webp")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.particles_anim_h_frames = 2
		m.particles_anim_v_frames = 2
		m.roughness = 1.0
		m.metallic_specular = 0.0
		m.backlight_enabled = true
		m.backlight = Color(0.35, 0.35, 0.35)
		q.material = m
		return q)


## Caillou anguleux : un cube dont les coins sont tirés au hasard, faces franches.
static func _chunk(seed_value: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + seed_value
	var pts: Array[Vector3] = []
	for i in 14:
		var a := rng.randf() * TAU
		var y := rng.randf_range(-1, 1)
		pts.append(Vector3(cos(a) * sqrt(1 - y * y) * 0.034, y * 0.020, sin(a) * sqrt(1 - y * y) * 0.026) * rng.randf_range(0.75, 1.15))
	var hull := ConvexPolygonShape3D.new()
	hull.points = PackedVector3Array(pts)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# enveloppe : chaque triplet dont tous les autres points sont du même côté
	for a in pts.size():
		for b in range(a + 1, pts.size()):
			for c in range(b + 1, pts.size()):
				var n := (pts[b] - pts[a]).cross(pts[c] - pts[a]).normalized()
				var side := 0
				var good := true
				for d in pts.size():
					if d in [a, b, c]:
						continue
					var s := signf(n.dot(pts[d] - pts[a]))
					if side == 0:
						side = int(s)
					elif int(s) != side:
						good = false
						break
				if good:
					var out := n * -side
					for k: int in ([a, b, c] if side > 0 else [a, c, b]):
						st.set_normal(out)
						st.add_vertex(pts[k])
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://textures/roche.webp")
	m.albedo_color = Color(0.42, 0.42, 0.45)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 6.0
	m.roughness = 0.8
	st.set_material(m)
	return st.commit()


static func _curve(values: Array) -> Curve:
	return _once("courbe%s" % [values], func() -> Curve:
		var c := Curve.new()
		c.max_value = 2.0
		for i in values.size():
			c.add_point(Vector2(float(i) / (values.size() - 1), values[i]))
		return c)


static func _ramp(colors: Array) -> Gradient:
	return _once("rampe%s" % [colors], func() -> Gradient:
		var g := Gradient.new()
		var at := PackedFloat32Array()
		for i in colors.size():
			at.append(float(i) / (colors.size() - 1))
		g.offsets = at
		g.colors = PackedColorArray(colors)
		return g)
