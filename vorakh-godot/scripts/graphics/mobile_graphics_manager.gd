extends Node
## Autoload MobileGraphicsManager : quatre profils, du téléphone modeste au PC. Le choix est enregistré.

signal quality_changed(tier: int)

enum Tier { ULTRA_LOW, LOW, MEDIUM, HIGH }

const NAMES := ["Très léger", "Léger", "Équilibré", "Élevé"]
const PROFILES := [
	{ "normal": 0.0, "emission": 0.75, "scale": 0.6, "msaa": Viewport.MSAA_DISABLED, "shadow": 1024, "glow": false, "ssao": false, "fog": false, "aniso": Viewport.ANISOTROPY_DISABLED, "bias": 0.6, "lod": 4.0, "far": 140.0 },
	{ "normal": 0.6, "emission": 0.85, "scale": 0.75, "msaa": Viewport.MSAA_DISABLED, "shadow": 2048, "glow": true, "ssao": false, "fog": false, "aniso": Viewport.ANISOTROPY_2X, "bias": 0.3, "lod": 2.5, "far": 200.0 },
	{ "normal": 0.85, "emission": 1.0, "scale": 0.9, "msaa": Viewport.MSAA_2X, "shadow": 2048, "glow": true, "ssao": false, "fog": false, "aniso": Viewport.ANISOTROPY_4X, "bias": 0.0, "lod": 1.5, "far": 300.0 },
	{ "normal": 1.0, "emission": 1.0, "scale": 1.0, "msaa": Viewport.MSAA_4X, "shadow": 4096, "glow": true, "ssao": true, "fog": true, "aniso": Viewport.ANISOTROPY_8X, "bias": 0.0, "lod": 1.0, "far": 420.0 },
]

var tier := Tier.HIGH
var save_path := "user://graphismes.cfg"
## Baisse seule d'un cran si le rythme reste sous 27 images/s, remonte s'il tient au-dessus de 57. Mobile par défaut.
var adaptive := OS.has_feature("mobile")
var _slow := 0.0
var _fast := 0.0
var _ceiling := 3 # un cran qui a déjà ramé n'est plus retenté


func _ready() -> void:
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
	for w: WorldEnvironment in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		if w.environment:
			tune(w.environment)


func _process(delta: float) -> void:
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
