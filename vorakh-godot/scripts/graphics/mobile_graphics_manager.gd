extends Node
## Autoload MobileGraphicsManager : quatre profils, du téléphone modeste au PC. Le choix est enregistré.

signal quality_changed(tier: int)

enum Tier { ULTRA_LOW, LOW, MEDIUM, HIGH }

const NAMES := ["Très léger", "Léger", "Équilibré", "Élevé"]
## sun : [découpes de l'ombre du soleil, portée] ; detail : portée d'un objet en multiple de sa taille ; lamp : extinction des lampes. Vide ou 0 : réglage d'origine.
const PROFILES := [
	{ "normal": 0.0, "emission": 0.75, "scale": 0.6, "msaa": Viewport.MSAA_DISABLED, "shadow": 1024, "glow": false, "ssao": false, "fog": false, "aniso": Viewport.ANISOTROPY_DISABLED, "bias": 0.6, "lod": 4.0, "far": 140.0, "sun": [1, 18.0], "detail": 22.0, "lamp": 20.0 },
	{ "normal": 0.6, "emission": 0.85, "scale": 0.75, "msaa": Viewport.MSAA_DISABLED, "shadow": 2048, "glow": true, "ssao": false, "fog": false, "aniso": Viewport.ANISOTROPY_2X, "bias": 0.3, "lod": 2.5, "far": 200.0, "sun": [1, 28.0], "detail": 32.0, "lamp": 28.0 },
	{ "normal": 0.85, "emission": 1.0, "scale": 0.9, "msaa": Viewport.MSAA_2X, "shadow": 2048, "glow": true, "ssao": false, "fog": false, "aniso": Viewport.ANISOTROPY_4X, "bias": 0.0, "lod": 1.5, "far": 300.0, "sun": [2, 45.0], "detail": 55.0, "lamp": 45.0 },
	{ "normal": 1.0, "emission": 1.0, "scale": 1.0, "msaa": Viewport.MSAA_4X, "shadow": 4096, "glow": true, "ssao": true, "fog": true, "aniso": Viewport.ANISOTROPY_8X, "bias": 0.0, "lod": 1.0, "far": 420.0, "sun": [], "detail": 0.0, "lamp": 0.0 },
]

var tier := Tier.HIGH
var save_path := "user://graphismes.cfg"
## Baisse seule d'un cran si le rythme reste sous 27 images/s, remonte s'il tient au-dessus de 57. Mobile par défaut.
var adaptive := OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android")
var _slow := 0.0
var _fast := 0.0
var _ceiling := 3 # un cran qui a déjà ramé n'est plus retenté


func _ready() -> void:
	get_tree().node_added.connect(func(n: Node) -> void:
		if (n is Light3D or n is MeshInstance3D or n is MultiMeshInstance3D) and tier < Tier.HIGH:
			_lighten.call_deferred(n))
	tier = suggested()
	var file := ConfigFile.new()
	if file.load(save_path) == OK:
		tier = clampi(int(file.get_value("graphismes", "profil", tier)), 0, 3) as Tier
	apply()


## Profil conseillé d'après la machine.
func suggested() -> Tier:
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return Tier.MEDIUM if OS.get_processor_count() >= 6 else Tier.LOW
	return Tier.MEDIUM if RenderingServer.get_current_rendering_method() != "forward_plus" else Tier.HIGH


func set_tier(value: int) -> void:
	tier = clampi(value, 0, 3) as Tier
	apply()
	var file := ConfigFile.new()
	file.set_value("graphismes", "profil", tier)
	file.save(save_path)
	quality_changed.emit(tier)


func cycle() -> void:
	set_tier((tier + 1) % 4)


func apply() -> void:
	var p: Dictionary = PROFILES[tier]
	RenderingServer.global_shader_parameter_set(&"q_normal", p["normal"])
	RenderingServer.global_shader_parameter_set(&"q_emission", p["emission"])
	var view := get_viewport()
	view.scaling_3d_scale = p["scale"]
	view.msaa_3d = p["msaa"]
	view.anisotropic_filtering_level = p["aniso"]
	view.texture_mipmap_bias = p["bias"]
	view.mesh_lod_threshold = p["lod"]
	RenderingServer.directional_shadow_atlas_set_size(p["shadow"], true)
	MaterialLibrary.refresh()
	for kind: String in ["Light3D", "MeshInstance3D", "MultiMeshInstance3D"]:
		for n in get_tree().root.find_children("*", kind, true, false):
			_lighten(n)
	for w: WorldEnvironment in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		if w.environment:
			tune(w.environment)


## Ce qui ne se voit pas ne se calcule pas : ombres proches, lampes et petits objets lointains éteints. Réversible.
func _lighten(n: Node) -> void:
	if not is_instance_valid(n):
		return
	var p: Dictionary = PROFILES[tier]
	if n is DirectionalLight3D:
		var sun := n as DirectionalLight3D
		if not sun.has_meta(&"origine"):
			sun.set_meta(&"origine", [sun.directional_shadow_mode, sun.directional_shadow_max_distance])
		var o: Array = sun.get_meta(&"origine")
		var q: Array = p["sun"]
		sun.directional_shadow_mode = o[0] if q.is_empty() else (DirectionalLight3D.SHADOW_ORTHOGONAL if q[0] == 1 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)
		sun.directional_shadow_max_distance = o[1] if q.is_empty() else minf(o[1], q[1])
	elif n is Light3D:
		var lamp := n as Light3D
		lamp.distance_fade_enabled = p["lamp"] > 0.0
		if p["lamp"] > 0.0:
			lamp.distance_fade_begin = p["lamp"]
			lamp.distance_fade_length = 8.0
			lamp.distance_fade_shadow = 14.0
	elif n is GeometryInstance3D and n.is_inside_tree():
		var g := n as GeometryInstance3D
		if (g is MeshInstance3D and (g as MeshInstance3D).skin != null) or (g.visibility_range_end > 0.0 and not g.has_meta(&"loin")):
			return # les corps restent visibles ; ce qui a déjà une portée la garde
		var size := g.get_aabb().size.length() * g.global_basis.get_scale().x
		var end := maxf(26.0, size * float(p["detail"]))
		var limited: bool = p["detail"] > 0.0 and size > 0.0 and size < 5.0
		if limited or g.has_meta(&"loin"):
			g.set_meta(&"loin", true)
			g.visibility_range_end = end if limited else 0.0


var _tell := 0.0


func _process(delta: float) -> void:
	if OS.has_feature("web"):
		_tell += delta
		if _tell > 4.0: # la page affiche ces mesures si son adresse finit par #mesures
			_tell = 0.0
			var r := report()
			r["calcul_ms"] = snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1)
			r["physique_ms"] = snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.1)
			r["triangles"] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			r["musique_s"] = snappedf(MusicManager.voices[MusicManager._now].get_playback_position(), 0.1)
			JavaScriptBridge.eval("window.mesures&&mesures(%s)" % JSON.stringify(JSON.stringify(r)))
	if adaptive and Engine.time_scale == 1.0:
		observe(delta)


## Un pas d'observation : delta est la durée de l'image.
func observe(delta: float) -> void:
	if delta > 0.5: # chargement
		return
	_slow = _slow + delta if delta > 1.0 / 27.0 else maxf(0.0, _slow - delta * 2.0)
	_fast = _fast + delta if delta < 1.0 / 57.0 else 0.0
	if _slow > 5.0 and tier > 0:
		_ceiling = tier - 1
		_shift(tier - 1)
	elif _fast > 45.0 and tier < mini(_ceiling, suggested()):
		_shift(tier + 1)


func _shift(value: int) -> void:
	_slow = 0.0
	_fast = 0.0
	tier = value as Tier
	apply()
	quality_changed.emit(tier)


## Effets d'image. Les noirs restent lisibles : la correction relève à peine les ombres sans grisailler l'OLED.
func tune(e: Environment) -> void:
	var p: Dictionary = PROFILES[tier]
	e.ssao_enabled = p["ssao"]
	e.glow_enabled = p["glow"]
	if not p["fog"]:
		e.volumetric_fog_enabled = false
	e.adjustment_enabled = true
	e.adjustment_brightness = 1.03
	e.adjustment_contrast = 1.04


func far() -> float:
	return PROFILES[tier]["far"]


## Mémoire et rythme mesurés, pour la liste de vérification.
func report() -> Dictionary:
	return {
		"profil": NAMES[tier], "images_s": Engine.get_frames_per_second(),
		"textures_mo": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, 0.1),
		"tampons_mo": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0, 0.1),
		"appels": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
	}


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		cycle()
		QuestManager.message.emit("Graphismes : " + NAMES[tier])
