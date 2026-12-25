class_name WorldSky
extends Node3D
## Un ciel par région, fondus l'un dans l'autre : nuages, étoiles, aurore, braises, et la faille qui grandit
## avec la Convergence. Suivent aussi la météo autour du joueur et la mer de nuages sous les îles.

## top, low : zénith et horizon. cloud : couleur, couverture. stars, aurora : 0..1. sun : teinte, force. weather : voir _weather.
const LOOKS := {
	&"place": { "top": Color(0.2, 0.31, 0.5), "low": Color(0.72, 0.76, 0.82), "cloud": Color(0.85, 0.87, 0.92), "cover": 0.5, "stars": 0.0, "aurora": 0.0, "ember": 0.0, "sun": Color(1.0, 0.95, 0.87), "power": 1.25, "weather": &"neige", "rate": 0.35 },
	&"neige": { "top": Color(0.24, 0.33, 0.5), "low": Color(0.66, 0.73, 0.82), "cloud": Color(0.78, 0.83, 0.9), "cover": 0.66, "stars": 0.0, "aurora": 0.12, "ember": 0.0, "sun": Color(0.92, 0.95, 1.0), "power": 1.1, "weather": &"neige", "rate": 0.6 },
	&"tempete": { "top": Color(0.33, 0.4, 0.5), "low": Color(0.68, 0.73, 0.79), "cloud": Color(0.7, 0.75, 0.82), "cover": 0.88, "stars": 0.0, "aurora": 0.0, "ember": 0.0, "sun": Color(0.86, 0.92, 1.0), "power": 0.95, "weather": &"neige", "rate": 1.0 },
	&"grotte": { "top": Color(0.02, 0.022, 0.028), "low": Color(0.05, 0.055, 0.07), "cloud": Color.BLACK, "cover": 0.0, "stars": 0.0, "aurora": 0.0, "ember": 0.0, "sun": Color.WHITE, "power": 0.0, "weather": &"poussiere", "rate": 0.7 },
	&"cristal": { "top": Color(0.02, 0.03, 0.06), "low": Color(0.06, 0.09, 0.15), "cloud": Color.BLACK, "cover": 0.0, "stars": 0.0, "aurora": 0.0, "ember": 0.0, "sun": Color.WHITE, "power": 0.0, "weather": &"eclats", "rate": 0.6 },
	&"ruines": { "top": Color(0.2, 0.23, 0.42), "low": Color(0.9, 0.6, 0.42), "cloud": Color(0.85, 0.62, 0.56), "cover": 0.52, "stars": 0.25, "aurora": 0.0, "ember": 0.0, "sun": Color(1.0, 0.76, 0.52), "power": 1.35, "weather": &"eclats", "rate": 0.35 },
	&"lave": { "top": Color(0.1, 0.07, 0.07), "low": Color(0.55, 0.2, 0.08), "cloud": Color(0.2, 0.12, 0.1), "cover": 0.8, "stars": 0.0, "aurora": 0.0, "ember": 1.0, "sun": Color(1.0, 0.55, 0.3), "power": 0.0, "weather": &"braises", "rate": 0.7 },
	&"cendre": { "top": Color(0.09, 0.07, 0.075), "low": Color(0.58, 0.2, 0.07), "cloud": Color(0.2, 0.13, 0.12), "cover": 0.86, "stars": 0.0, "aurora": 0.0, "ember": 1.0, "sun": Color(1.0, 0.56, 0.32), "power": 0.55, "weather": &"braises", "rate": 1.0 },
	&"fantome": { "top": Color(0.05, 0.085, 0.095), "low": Color(0.26, 0.36, 0.34), "cloud": Color(0.2, 0.28, 0.28), "cover": 0.72, "stars": 0.2, "aurora": 0.3, "ember": 0.0, "sun": Color(0.62, 0.85, 0.82), "power": 0.4, "weather": &"ames", "rate": 1.0 },
	&"celeste": { "top": Color(0.1, 0.1, 0.27), "low": Color(1.0, 0.62, 0.4), "cloud": Color(0.98, 0.7, 0.62), "cover": 0.44, "stars": 0.8, "aurora": 0.8, "ember": 0.0, "sun": Color(1.0, 0.8, 0.58), "power": 1.45, "weather": &"or", "rate": 0.6 },
	&"surreel": { "top": Color(0.05, 0.02, 0.13), "low": Color(0.46, 0.24, 0.55), "cloud": Color(0.4, 0.26, 0.55), "cover": 0.55, "stars": 1.0, "aurora": 1.0, "ember": 0.0, "sun": Color(0.85, 0.7, 1.0), "power": 0.8, "weather": &"or", "rate": 0.9 },
}
const NOISE := "
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0; float a = 0.5; for (int k = 0; k < 4; k++) { s += a * noise(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }
"
const SKY := "shader_type sky;
uniform vec3 top : source_color; uniform vec3 low : source_color; uniform vec3 cloud : source_color;
uniform float cover; uniform float stars; uniform float aurora; uniform float ember; uniform float rift;
" + NOISE + "
void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	vec3 c = mix(low, top, pow(clamp(h * 1.35, 0.0, 1.0), 0.55));
	float s = 0.0;
	if (stars > 0.01) {
		vec3 g = floor(d * 150.0);
		s = step(0.9965, fract(sin(dot(g, vec3(12.98, 78.23, 37.71))) * 43758.5)) * smoothstep(0.05, 0.5, h) * stars;
	}
	if (LIGHT0_ENABLED) {
		float a = max(dot(d, LIGHT0_DIRECTION), 0.0);
		c += LIGHT0_COLOR * (pow(a, 900.0) * 6.0 + pow(a, 24.0) * 0.22 + pow(a, 5.0) * 0.08) * min(LIGHT0_ENERGY, 1.2);
	}
	vec2 p = d.xz / (h + 0.16);
	if (aurora > 0.01) {
		float w = fbm(vec2(p.x * 0.7 + TIME * 0.02, p.y * 0.25));
		float band = smoothstep(0.16, 0.0, abs(fract(w * 2.6 + p.y * 0.12) - 0.5)) * (0.6 + 0.4 * noise(vec2(p.x * 14.0, TIME * 0.3)));
		c += mix(vec3(0.12, 0.95, 0.55), vec3(0.62, 0.25, 1.0), clamp(h * 1.6, 0.0, 1.0)) * band * aurora * smoothstep(0.08, 0.4, h) * 0.42;
	}
	float n = fbm(p * 1.15 + vec2(TIME * 0.008, TIME * 0.004));
	float deep = fbm(p * 2.6 - TIME * 0.006);
	float k = smoothstep(1.02 - cover, 1.3 - cover, n + 0.32 * deep) * smoothstep(0.0, 0.12, h);
	vec3 lit = cloud * (0.55 + 0.7 * deep) + low * 0.18;
	lit += vec3(1.0, 0.25, 0.04) * ember * pow(1.0 - h, 3.0) * deep * 0.9;
	c = mix(c + s, lit, k * 0.92);
	// la faille : au-dessus de la citadelle, au sud-est, elle s'ouvre avec la Convergence
	vec3 at = normalize(vec3(0.38, 0.62, 0.72));
	vec3 side = normalize(cross(at, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, at);
	vec2 q = vec2(dot(d, side), dot(d, up));
	if (dot(d, at) > 0.0 && top.r + top.b > 0.1) {
		float tall = 0.16 + 0.34 * rift;
		float zig = (noise(vec2(q.y * 9.0, 3.0)) - 0.5) * 0.12 + (noise(vec2(q.y * 31.0, 8.0)) - 0.5) * 0.03;
		float open = (0.004 + 0.075 * rift) * sqrt(max(0.0, 1.0 - q.y * q.y / (tall * tall)));
		float e = abs(q.x - zig);
		float in_ = smoothstep(open, open * 0.6, e) * step(abs(q.y), tall);
		float halo = exp(-e * mix(60.0, 9.0, rift)) * smoothstep(tall * 1.3, 0.0, abs(q.y));
		c += vec3(0.5, 0.16, 1.0) * halo * (0.35 + 0.9 * rift);
		c = mix(c, mix(vec3(0.02, 0.0, 0.05), vec3(1.4, 0.95, 1.8), pow(noise(q * 40.0 + TIME * 0.2), 5.0) + smoothstep(open * 0.55, open, e)), in_);
	}
	COLOR = c;
}"
const SEA := "shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 low : source_color; uniform vec3 cloud : source_color;
varying vec3 world;
" + NOISE + "
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = world.xz * 0.018 + TIME * 0.006;
	float a = fbm(p); float b = fbm(p * 2.7 + 4.0 - TIME * 0.004);
	float light = fbm(p + vec2(0.06, 0.03)) - a;
	vec3 c = mix(cloud * 0.42, cloud * 1.05, smoothstep(0.25, 0.75, a * 0.7 + b * 0.4)) + light * 1.4 * low;
	ALBEDO = mix(c, low, smoothstep(120.0, 420.0, length(world - CAMERA_POSITION_WORLD)));
}"

var env: Environment
var sun_color := Color.WHITE
var sun_power := 1.0

var _sky := ShaderMaterial.new()
var _sea := ShaderMaterial.new()
var _now: Dictionary = (LOOKS[&"place"] as Dictionary).duplicate()
var _rift := 0.0
## Le film d'ouverture décide de la faille ; négatif : l'histoire décide.
static var film := -1.0
var _weather: Dictionary[StringName, CPUParticles3D] = {}


func setup(e: Environment) -> void:
	env = e
	var shader := Shader.new()
	shader.code = SKY
	_sky.shader = shader
	var sky := Sky.new()
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_sky_affect = 0.0
	env.volumetric_fog_sky_affect = 0.0
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1100, 1100)
	sea.mesh = plane
	var water := Shader.new()
	water.code = SEA
	_sea.shader = water
	sea.material_override = _sea
	sea.position = Vector3(20, -32, 20)
	add_child(sea)
	_make(&"neige", Color(1, 1, 1, 0.9), 0.05, Vector3(-0.35, -1, 0.1), 1.8, 900, 0.0)
	_make(&"braises", Color(1.0, 0.45, 0.1), 0.045, Vector3(0.2, 1, 0.1), 1.2, 320, 3.0)
	_make(&"ames", Color(0.45, 1.0, 0.85, 0.7), 0.07, Vector3(0.1, 1, 0), 0.35, 140, 2.0)
	_make(&"or", Color(1.0, 0.8, 0.45, 0.8), 0.035, Vector3(0.6, 0.35, 0), 0.5, 200, 2.0)
	_make(&"poussiere", Color(0.75, 0.72, 0.6, 0.35), 0.025, Vector3(0.3, -0.3, 0), 0.15, 200, 0.0)
	_make(&"eclats", Color(0.75, 0.88, 1.0, 0.7), 0.03, Vector3(0.3, -0.5, 0.2), 0.25, 160, 1.0)
	_apply()


func _make(id: StringName, color: Color, size: float, dir: Vector3, speed: float, amount: int, glow: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 6.0
	p.preprocess = 3.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(17, 6, 17)
	p.direction = dir
	p.spread = 18.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = speed * 0.7
	p.initial_velocity_max = speed * 1.4
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	p.mesh = quad
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(color.r * (1 + glow), color.g * (1 + glow), color.b * (1 + glow), color.a)
	p.material_override = m
	p.emitting = false
	add_child(p)
	_weather[id] = p


## Impose un ciel d'un coup (scènes fixes).
func show_look(look: Dictionary) -> void:
	_now = look.duplicate()
	_apply()


## Glisse vers le ciel demandé. at : autour de qui tombe la neige. sheltered : sous un toit.
func blend(look: StringName, at: Vector3, sheltered: bool, delta: float) -> void:
	var goal: Dictionary = LOOKS[look]
	var t := 1.0 - exp(-delta * 1.4)
	for key: String in ["top", "low", "cloud", "cover", "stars", "aurora", "ember", "sun", "power"]:
		_now[key] = lerp(_now[key], goal[key], t)
	_rift = lerpf(_rift, 0.0 if Campaign.ending() in [&"accepter", &"partager"] else 0.08 + 0.92 * Campaign.convergence() / 100.0, 1.0 - exp(-delta * 0.6))
	if film >= 0.0:
		_rift = film
	sun_color = _now["sun"]
	sun_power = _now["power"]
	for id in _weather:
		var on: bool = id == goal["weather"] and (not sheltered or id != &"neige")
		var p := _weather[id]
		p.emitting = on
		if on:
			p.speed_scale = 0.6 + float(goal["rate"]) * 0.6
			p.global_position = at + Vector3(0, 5 if id == &"neige" else 1, 0)
	_apply()


func _apply() -> void:
	for key: String in ["top", "low", "cloud", "cover", "stars", "aurora", "ember"]:
		_sky.set_shader_parameter(key, _now[key])
	_sky.set_shader_parameter("rift", _rift)
	_sea.set_shader_parameter("low", _now["low"])
	_sea.set_shader_parameter("cloud", _now["cloud"])
