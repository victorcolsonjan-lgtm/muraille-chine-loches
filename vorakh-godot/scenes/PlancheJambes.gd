extends Node3D
## Planche technique vivante : Vaelen tombe, se reçoit sur trois appuis, et le temps se fige presque sur l'impact.
## Le même geste et les mêmes effets que dans le jeu (Knight.land). Ouvrir la scène puis F6 ; elle recommence seule.

const FALL := 0.55
## Instant montré, en secondes après le contact, et durée de l'arrêt sur image.
const MOMENT := 0.19
const HOLD := 6.0
## titre, détail, os, décalage dans le repère de Vaelen, place du texte (sur 1920 x 1080), texte à gauche de son point
const LABELS := [
	["Articulated Poleyn", "seven overlapping sliding lames", "genouG", Vector3(0, 0.05, 0.09), Vector2(430, 640), true],
	["Dynamic Impact\n& Friction FX", "", "genouG", Vector3(0, 0.12, 0.02), Vector2(620, 590), true],
	["Chainmail Gussets", "stretching beneath the plates", "genouG", Vector3(-0.02, -0.05, -0.09), Vector2(1180, 985), false],
	["Sliding Lames", "each takes its share of the bend", "genouG", Vector3(0.09, 0.03, 0.05), Vector2(1450, 620), false],
	["Thick Leather Hinges", "tassets fan out over the thigh", "tassetteG", Vector3(0.09, -0.02, 0.05), Vector2(1175, 500), false],
	["Soleret Flexing", "sharply at toe joint and ankle pivot", "orteilsD", Vector3(0, 0.06, -0.03), Vector2(1450, 745), false],
	["Ground Shockwave\n& Debris FX", "shattered stone, dust, water", "orteilsG", Vector3(0.1, 0.0, 0.12), Vector2(400, 930), true],
]

var knight: Knight
var clock := 0.0
var landed := false
var _b: InteriorBuilder
var _cam: Camera3D
var _ui: Control
var _insets: Array = []
var _held := 0.0


func _ready() -> void:
	_b = InteriorBuilder.new(17)
	_b.biome = &"crypte"
	_b.tint = "stone"
	add_child(_b)
	_court()
	_b.finish()
	_puddles()
	_light()
	knight = Knight.new()
	knight.biome = &"crypte"
	knight.rotation.y = -0.72
	add_child(knight)
	_cam = Camera3D.new()
	_cam.fov = 30
	add_child(_cam)
	_cam.look_at_from_position(Vector3(-0.55, 0.50, 4.0), Vector3(-0.14, 0.60, 0))
	_sheet()
	restart()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func restart() -> void:
	Engine.time_scale = 1.0
	clock = -FALL
	landed = false
	_held = 0.0
	knight.airborne()


func _process(delta: float) -> void:
	clock += delta
	if not landed:
		var u := clampf(-clock / FALL, 0.0, 1.0)
		knight.position = knight.basis.z * -1.5 * u + Vector3(0, 2.1 * u * (2.0 - u), 0)
		for t in knight._trails:
			t.power = 1.0
		if clock >= 0.0:
			landed = true
			knight.position = Vector3.ZERO
			knight.land(1.0)
	elif clock >= MOMENT and _held < HOLD:
		_held += delta / maxf(Engine.time_scale, 0.001)
		Engine.time_scale = 0.02
	elif _held >= HOLD:
		Engine.time_scale = 1.0
		if clock > 1.7:
			knight.stop()
			restart()
	_aim_insets()
	_ui.queue_redraw()


# ---------------- décor

func _court() -> void:
	_b.floor_rect(-9, 9, -7, 6, 0.0, "floor", 0.9)
	_b.wall(Vector3(-9, 0, -4.6), Vector3(9, 0, -5.2), 6.0, 1.0, [{ "s": 3.4, "w": 2.2, "h": 4.0 }, { "s": 7.2, "w": 2.2, "h": 4.0 }, { "s": 11.2, "w": 2.4, "h": 4.4 }, { "s": 15.0, "w": 2.2, "h": 4.0 }], "ruin")
	_b.wall(Vector3(-12, 0, -10), Vector3(12, 0, -10), 8.0, 1.0, [{ "s": 8.0, "w": 2.2, "h": 5.0 }, { "s": 15.0, "w": 2.2, "h": 5.0 }], "ruin")
	for x: float in [-7.4, -3.7, 0.3, 4.2, 8.0]:
		_b.shape("prism", Vector3(x, 1.7, -4.2), Vector3(0.42, 3.4, 0.42), "stone")
		_b.box(Vector3(x, 0.16, -4.2), Vector3(0.7, 0.32, 0.7), "trim", false)
		_b.box(Vector3(x, 3.4, -4.2), Vector3(0.66, 0.24, 0.66), "trim", false)
	Kit.basket(_b, Vector3(-3.0, 0.0, -3.4), 0.7)
	Kit.basket(_b, Vector3(3.6, 0.0, -3.3), 0.7)
	_b.rubble(Vector3(-3.4, 0, -1.9), 1.0, 14, "stone")
	_b.rubble(Vector3(3.6, 0, -1.7), 1.1, 14, "stone")


## Dalles trempées : un film d'eau sombre, lisse, qui ride à peine.
func _puddles() -> void:
	var m := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(12, 9)
	m.mesh = plane
	m.position = Vector3(0, 0.016, 0.4)
	var s := Shader.new()
	s.code = "shader_type spatial;
render_mode depth_draw_never;
uniform sampler2D masks : repeat_enable, filter_linear_mipmap;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(masks, at.xz * 0.11).r * 0.65 + texture(masks, at.xz * 0.37 + 0.3).r * 0.35;
	vec2 rip = vec2(texture(masks, at.xz * 0.9 + TIME * 0.03).r, texture(masks, at.zx * 0.9 - TIME * 0.025).r) - 0.5;
	ALBEDO = vec3(0.012, 0.015, 0.018);
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(rip.x * 0.10, 1.0, rip.y * 0.10)), 0.0)).xyz);
	ALPHA = 0.25 + 0.62 * smoothstep(0.50, 0.60, n);
}"
	var mat := ShaderMaterial.new()
	mat.shader = s
	mat.set_shader_parameter("masks", MaterialLibrary.texture("masques"))
	m.material_override = mat
	add_child(m)


func _light() -> void:
	var e := Environment.new()
	InteriorBase.configure_environment(e, { "sky": Color(0.05, 0.06, 0.08), "ambient": Color(0.5, 0.6, 0.76), "ambient_energy": 0.32, "fog": Color(0.055, 0.068, 0.088), "fog_density": 0.075, "volumetric": 0.0, "exposure": 0.95 })
	var world := WorldEnvironment.new()
	world.environment = e
	add_child(world)
	# lumière principale froide, contre-jour net sur l'arête des lames, appoint chaud
	for q: Array in [[Vector3(-38, -34, 0), Color(0.80, 0.88, 1.0), 1.5, true], [Vector3(-24, 205, 0), Color(0.72, 0.84, 1.0), 2.2, false], [Vector3(-14, -112, 0), Color(1.0, 0.78, 0.56), 0.9, false]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = q[0]
		l.light_color = q[1]
		l.light_energy = q[2]
		l.shadow_enabled = q[3]
		add_child(l)
	for q: Array in [[-3.8, 3.0, 0.5], [-1.7, 1.2, 0.35]]:
		var m := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(22, q[1])
		m.mesh = quad
		m.material_override = MaterialLibrary.mist(Color(0.34, 0.39, 0.45), q[2])
		m.position = Vector3(0, float(q[1]) / 2 - 0.08, q[0])
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


# ---------------- planche

func _sheet() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_ui)
	for q: Array in [[Rect2(36, 136, 448, 404), "KNEE POLEYN ARTICULATION & SPARK VFX", "genouG"], [Rect2(1436, 136, 448, 404), "SABATON FLEXION & GROUND IMPACT VFX", "orteilsD"]]:
		var box := SubViewportContainer.new()
		box.stretch = true
		var view := SubViewport.new()
		view.msaa_3d = Viewport.MSAA_4X
		var eye := Camera3D.new()
		eye.near = 0.02
		view.add_child(eye)
		box.add_child(view)
		_ui.add_child(box)
		_insets.append([q[0], q[1], q[2], box, eye])
	var ink := Control.new() # par-dessus les vignettes
	ink.set_anchors_preset(Control.PRESET_FULL_RECT)
	ink.draw.connect(_draw_sheet)
	_ui.add_child(ink)
	_ui = ink


func _aim_insets() -> void:
	var k := _scale()
	for q: Array in _insets:
		var r: Rect2 = q[0]
		var box := q[3] as SubViewportContainer
		box.position = Vector2(r.position.x, r.position.y + 38) * k
		box.size = Vector2(r.size.x, r.size.y - 38) * k
		var at := knight.joint(q[2])
		var eye := q[4] as Camera3D
		eye.fov = 26
		if q[2] == "genouG": # de côté : l'arc de flexion se lit dans le plan de l'image
			eye.look_at_from_position(at + knight.basis * Vector3(1.25, 0.06, 0.42), at + knight.basis * Vector3(0, -0.05, -0.08))
		else:
			eye.look_at_from_position(at + knight.basis * Vector3(-1.15, 0.22, 0.50), at + knight.basis * Vector3(0, 0.08, -0.03))


func _scale() -> Vector2:
	return get_viewport().get_visible_rect().size / Vector2(1920, 1080)


func _draw_sheet() -> void:
	var k := _scale()
	var font := ThemeDB.fallback_font
	var bold := FontVariation.new()
	bold.base_font = font
	bold.variation_embolden = 0.7
	_ui.draw_set_transform(Vector2.ZERO, 0.0, k)
	var white := Color(0.95, 0.96, 0.97)
	var grey := Color(0.76, 0.79, 0.82)
	_ui.draw_rect(Rect2(0, 0, 1920, 122), Color(0.03, 0.035, 0.045, 0.55))
	_ui.draw_string(bold, Vector2(36, 58), "KNIGHT LEG ARTICULATION & KINETIC IMPACT VFX", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, white)
	_ui.draw_line(Vector2(36, 72), Vector2(960, 72), Color(1, 1, 1, 0.4), 1.5)
	_ui.draw_string(font, Vector2(36, 102), "ASSASSIN'S CREED HIGH-MOBILITY MOTION & RIGGING STUDY", HORIZONTAL_ALIGNMENT_LEFT, -1, 23, grey)
	for q: Array in _insets:
		var r: Rect2 = q[0]
		_ui.draw_rect(Rect2(r.position, Vector2(r.size.x, 38)), Color(0.07, 0.08, 0.10, 0.95))
		_ui.draw_string(bold, r.position + Vector2(12, 26), q[1], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 20, 18, white)
		_ui.draw_rect(r, Color(1, 1, 1, 0.55), false, 1.6)
	if not landed or clock > 0.75:
		return
	_inset_notes(font, white)
	for q: Array in LABELS:
		var world := knight.joint(q[2]) + knight.basis * (q[3] as Vector3)
		var tip := _cam.unproject_position(world) / k
		var at: Vector2 = q[4]
		var lines := (q[0] as String).split("\n")
		var right: bool = q[5]
		_ui.draw_line(Vector2(at.x + (10 if right else -10), at.y - 7), tip, Color(1, 1, 1, 0.85), 1.4, true)
		_ui.draw_circle(tip, 4.0, white)
		var y := at.y
		for l in lines:
			_text(bold, l, Vector2(at.x, y), 22, white, right)
			y += 26
		if q[1] != "":
			_text(font, q[1], Vector2(at.x, y - 1), 17, grey, right)


func _text(font: Font, what: String, at: Vector2, size: int, color: Color, right: bool) -> void:
	var w := font.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := at - Vector2(w, 0) if right else at
	_ui.draw_string_outline(font, p, what, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(0, 0, 0, 0.55))
	_ui.draw_string(font, p, what, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Repères des deux vignettes, accrochés aux vraies pièces ; l'angle affiché est celui du squelette à cet instant.
func _inset_notes(font: Font, white: Color) -> void:
	var knee: Array = _insets[0]
	var foot: Array = _insets[1]
	for q: Array in [
		[knee, "genouG", Vector3(0.09, 0.10, 0.03), Vector2(20, 72), "Multi-lame sliding plates"],
		[knee, "genouG", Vector3(0.09, 0.0, -0.012), Vector2(20, 372), "Sliding rivets"],
		[knee, "genouG", Vector3(0.05, -0.05, -0.08), Vector2(262, 384), "Chainmail expanding"],
		[foot, "orteilsD", Vector3(-0.05, 0.05, -0.01), Vector2(18, 72), "Overlapping sliding toe-lames"],
		[foot, "orteilsD", Vector3(-0.05, 0.19, -0.10), Vector2(18, 110), "Ankle pivot joint"],
		[foot, "orteilsD", Vector3(-0.03, -0.01, 0.07), Vector2(150, 384), "Impact sparks & pressure waves"],
	]:
		var box: Array = q[0]
		var r: Rect2 = box[0]
		var tip := r.position + Vector2(0, 38) + (box[4] as Camera3D).unproject_position(knight.joint(q[1]) + knight.basis * (q[2] as Vector3)) / _scale()
		var at: Vector2 = r.position + (q[3] as Vector2)
		var w := font.get_string_size(q[4], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		if r.has_point(tip):
			_ui.draw_line(Vector2(clampf(tip.x, at.x + 6, at.x + w - 6), at.y + (7 if tip.y > at.y else -18)), tip, Color(1, 1, 1, 0.85), 1.3, true)
			_ui.draw_circle(tip, 3.2, white)
		_text(font, q[4], at, 17, white, false)
	var c: Vector2 = (knee[0] as Rect2).position + Vector2(0, 38) + (knee[4] as Camera3D).unproject_position(knight.joint("genouG")) / _scale()
	_ui.draw_arc(c, 128, deg_to_rad(150), deg_to_rad(235), 30, white, 2.0, true)
	_text(font, "%d°" % roundi(rad_to_deg(knight.legs.flex[1])), c + Vector2(-190, 6), 26, white, false)
