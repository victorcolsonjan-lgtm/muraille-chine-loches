class_name MaterialLibrary
extends RefCounted
## Toutes les matières du jeu au même endroit : décors (shader par biome) et personnages (StandardMaterial3D).

const DECOR: Shader = preload("res://shaders/triplanar_biome_weathering.gdshader")
const DECOR_LITE: Shader = preload("res://shaders/triplanar_biome_weathering_lite.gdshader")
const SPIRIT: Shader = preload("res://shaders/surreal_entity_fresnel.gdshader")
const MIST: Shader = preload("res://shaders/ground_mist.gdshader")
const LAVA: Shader = preload("res://shaders/stylized_lava_flow.gdshader")

## Décors. tex : fichier ; m : mètres par motif ; n : relief ; r : rugosité bosse, creux ; metal ; gain.
## pose : 1 en rangs qui montent la pente, 2 dans le fil de la pièce, sinon projetée dans le monde.
const FAMILIES := {
	"mur": { "tex": "taille", "m": 3.5, "n": 1.0, "r": [0.78, 0.92], "metal": 0.0, "gain": 2.0 },
	"stone": { "tex": "pierre", "m": 1.9, "n": 1.0, "r": [0.78, 0.92], "metal": 0.0, "gain": 1.3 },
	"moellon": { "tex": "moellon", "m": 2.6, "n": 1.25, "r": [0.78, 0.92], "metal": 0.0, "gain": 1.35 },
	"roche": { "tex": "roche", "m": 4.2, "n": 1.4, "r": [0.82, 0.94], "metal": 0.0, "gain": 1.3 },
	"wood": { "tex": "poutre", "m": 1.3, "n": 1.0, "r": [0.72, 0.9], "metal": 0.0, "gain": 1.8, "pose": 2 },
	"planche": { "tex": "planche", "m": 1.15, "n": 1.0, "r": [0.72, 0.9], "metal": 0.0, "gain": 1.8, "pose": 2 },
	"crepi": { "tex": "crepi", "m": 2.6, "n": 1.0, "r": [0.84, 0.95], "metal": 0.0, "gain": 1.4, "pose": 1 },
	"ardoise": { "tex": "ardoise", "m": 1.9, "n": 1.0, "r": [0.5, 0.82], "metal": 0.0, "gain": 1.8, "pose": 1 },
	"tuile": { "tex": "tuile", "m": 1.5, "n": 1.0, "r": [0.74, 0.9], "metal": 0.0, "gain": 1.8, "pose": 1 },
	"chaume": { "tex": "chaume", "m": 1.7, "n": 1.0, "r": [0.86, 0.97], "metal": 0.0, "gain": 1.8, "pose": 1 },
	"toile": { "tex": "toile", "m": 0.4, "n": 0.8, "r": [0.82, 0.95], "metal": 0.0, "gain": 1.6, "pose": 1 },
	"iron": { "tex": "metal", "m": 1.1, "n": 0.7, "r": [0.32, 0.55], "metal": 0.8, "gain": 1.45 },
	"gold": { "tex": "metal", "m": 1.1, "n": 0.5, "r": [0.28, 0.5], "metal": 0.85, "gain": 1.4 },
	"snow": { "tex": "neige", "m": 3.4, "n": 0.55, "r": [0.68, 0.84], "metal": 0.0, "gain": 1.36 },
	"doux": { "tex": "enduit", "m": 1.9, "n": 0.8, "r": [0.8, 0.93], "metal": 0.0, "gain": 1.38 },
}
## Patine des biomes. haut : dépôt sur les faces tournées vers le ciel ; bas : salissure des creux et coulures.
const BIOMES := {
	&"neige": { "haut": Color(0.70, 0.76, 0.85), "h": 0.62, "bas": Color(0.17, 0.2, 0.25), "b": 0.34, "humide": 0.35, "fissures": 0.35 },
	&"interieur": { "haut": Color(0.42, 0.40, 0.37), "h": 0.16, "bas": Color(0.09, 0.085, 0.08), "b": 0.42, "humide": 0.15, "fissures": 0.3 },
	&"mines": { "haut": Color(0.31, 0.27, 0.22), "h": 0.34, "bas": Color(0.085, 0.08, 0.075), "b": 0.45, "humide": 0.5, "fissures": 0.45 },
	&"lave": { "haut": Color(0.25, 0.235, 0.23), "h": 0.42, "bas": Color(0.045, 0.036, 0.034), "b": 0.62, "humide": 0.0, "fissures": 0.7, "braise": Color(1.0, 0.30, 0.05) },
	&"crypte": { "haut": Color(0.13, 0.21, 0.18), "h": 0.34, "bas": Color(0.05, 0.075, 0.08), "b": 0.6, "humide": 0.8, "fissures": 0.4 },
	&"ruines": { "haut": Color(0.17, 0.23, 0.09), "h": 0.5, "bas": Color(0.13, 0.13, 0.085), "b": 0.45, "humide": 0.1, "fissures": 0.6 },
	&"fantome": { "haut": Color(0.12, 0.17, 0.11), "h": 0.46, "bas": Color(0.05, 0.06, 0.055), "b": 0.6, "humide": 0.6, "fissures": 0.5 },
	&"celeste": { "haut": Color(0.62, 0.54, 0.42), "h": 0.24, "bas": Color(0.15, 0.27, 0.24), "b": 0.34, "humide": 0.0, "fissures": 0.25 },
}
const PLACES := {
	&"cathedrale": &"interieur", &"tour_balise": &"interieur", &"porte_statues": &"neige", &"crypte": &"crypte", &"ruines": &"ruines", &"forteresse": &"lave",
	&"cite_neige": &"neige", &"mines": &"mines", &"cite_lave": &"lave", &"hameau": &"fantome", &"port": &"celeste", &"grand_pont": &"celeste", &"citadelle_celeste": &"celeste",
}
## Personnages. tex : usure peinte et relief ; force : du relief ; m : motifs par mètre ; r, metal : -1 garde la valeur du modèle.
const BODY := {
	"tissu": { "tex": "tissu", "force": 1.0, "r": 0.86 }, "cuir": { "tex": "cuir", "force": 1.0, "r": 0.72 },
	"chair": { "tex": "peau", "force": 0.7, "r": 0.60, "peau": true }, "peau": { "tex": "peau", "force": 0.9, "r": 0.66, "peau": true },
	"poil": { "tex": "tissu", "force": 0.3, "r": 0.8 }, "os": { "tex": "os", "force": 0.9, "r": 0.68 }, "bois": { "tex": "poutre", "force": 1.0, "r": 0.82 },
	"acier": { "tex": "acier", "force": 0.8, "r": 0.5, "metal": 0.75, "usure": true }, "fer": { "tex": "acier", "force": 1.0, "r": 0.55, "metal": 0.7, "usure": true },
	"maille": { "tex": "maille", "force": 1.2, "r": 0.42, "metal": 0.7 },
	"laiton": { "tex": "acier", "force": 0.6, "r": 0.4, "metal": 0.8, "usure": true },
}

## Les neuf matières de Vaelen, dans l'ordre du modèle. Son acier garde le brillant réglé dans le modèle.
const HERO := { "vaelen0": "acier", "vaelen1": "fer", "vaelen2": "cuir", "vaelen3": "tissu", "vaelen4": "cuir", "vaelen6": "laiton", "vaelen7": "tissu", "vaelen8": "acier" }

static var _made := {}
## Reliefs des personnages, à réajuster quand le profil graphique change : [matière, force].
static var _reliefs: Array = []


static var _pictures := {}
## Rendu logiciel (captures sans carte graphique) : textures décompressées, bien plus rapides à lire.
static var unpacked := false


static func texture(file: String) -> Texture2D:
	if not _pictures.has(file):
		var t := load("res://textures/%s.webp" % file) as Texture2D
		if unpacked:
			var image := t.get_image()
			image.decompress()
			t = ImageTexture.create_from_image(image)
		_pictures[file] = t
	return _pictures[file]


static func decor(family: String, biome: StringName = &"neige", tint := Color.WHITE, anchored := false) -> ShaderMaterial:
	var key := "%s|%s|%s|%s" % [family, biome, tint.to_html(), anchored]
	if _made.has(key):
		return _made[key]
	var f: Dictionary = FAMILIES[family]
	var b: Dictionary = BIOMES[biome]
	var m := ShaderMaterial.new()
	m.resource_name = "decor_%s_%s" % [family, biome]
	m.shader = DECOR_LITE if quality() < 2 else DECOR
	var loose := 0.35 if family in ["wood", "planche", "iron", "gold", "toile"] else 0.6 if family in ["ardoise", "tuile", "chaume", "crepi"] else 1.0 # le bois et le métal se salissent moins
	var clean := family == "snow"
	for q: Array in [
		["surface", texture(f["tex"])], ["relief", texture(f["tex"] + "_n")], ["masks", texture("masques")],
		["metres", f["m"]], ["normal_power", f["n"]], ["gain", f["gain"]], ["rough_low", f["r"][0]], ["rough_high", f["r"][1]], ["metal", f["metal"]],
		["tint", tint], ["anchored", anchored], ["laying", f.get("pose", 0)],
		["top_color", b["haut"]], ["top_amount", 0.0 if clean else b["h"] * (0.6 if family in ["iron", "gold"] else 1.0)],
		["low_color", b["bas"]], ["low_amount", 0.0 if clean else b["b"] * loose], ["damp", b["humide"]],
		["cracks", b["fissures"] if family in ["mur", "moellon", "stone", "roche"] else 0.0],
		["crack_glow", (b.get("braise", Color.BLACK) as Color) if family in ["stone", "roche"] else Color.BLACK],
	]:
		m.set_shader_parameter(q[0], q[1])
	_made[key] = m
	return m


static func spirit(aura: Color, body: float, glow := 0.0, pivot := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SPIRIT
	for q: Array in [["aura", aura], ["body", body], ["glow", glow], ["pivot", pivot], ["masks", texture("masques")]]:
		m.set_shader_parameter(q[0], q[1])
	return m


## Nappe de brume : une image plane qui défile et s'efface aux bords.
static func mist(color: Color, strength: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = MIST
	m.set_shader_parameter("masks", texture("masques"))
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("strength", strength)
	return m


static func lava() -> ShaderMaterial:
	if not _made.has("lave"):
		var m := ShaderMaterial.new()
		m.shader = LAVA
		m.set_shader_parameter("masks", texture("masques"))
		_made["lave"] = m
	return _made["lave"]


## Matière de personnage à partir de l'emplacement nommé dans le modèle. clear : éclaircit les couleurs peintes.
static func body(source: StandardMaterial3D, clear := 0.95, triplanar := false) -> StandardMaterial3D:
	var slot := source.resource_name
	var key := "corps|%s|%s|%s" % [slot, clear, triplanar]
	if _made.has(key):
		return _made[key]
	var m := source.duplicate() as StandardMaterial3D
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(clear, clear, clear)
	m.metallic_specular = 0.4
	if slot == "lueur":
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(clear * 1.75, clear * 1.45, clear * 1.2)
	elif BODY.has(HERO.get(slot, slot)):
		slot = HERO.get(slot, slot)
		var p: Dictionary = BODY[slot]
		m.roughness = p["r"]
		m.metallic = p.get("metal", 0.0)
		m.normal_enabled = quality() > 0
		m.normal_texture = texture(p["tex"] + "_n")
		m.albedo_texture = texture(p["tex"] if p["tex"] == "poutre" else p["tex"] + "_c")
		m.albedo_color = Color(clear, clear, clear) * 1.32
		m.albedo_color.a = 1.0
		m.uv1_triplanar = triplanar
		if triplanar:
			m.uv1_scale = Vector3.ONE * 3.2
		if p.get("usure", false):
			m.roughness_texture = texture("acier_r")
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			m.roughness = float(p["r"]) * 1.35
			if source.resource_name == "acier":
				m.albedo_color = Color(1.5, 1.5, 1.53)
		if HERO.has(source.resource_name) and p.get("usure", false): # son acier noirci
			m.albedo_color = Color(0.62, 0.62, 0.64)
		if slot == "maille":
			m.albedo_color = Color(0.55, 0.55, 0.58)
		if p.get("peau", false): # diffusion simulée : le sang passe à contre-jour, le bord s'adoucit
			m.albedo_color = Color(clear * 1.2, clear * 1.1, clear * 1.0)
			m.rim_enabled = true
			m.rim = 0.22
			m.rim_tint = 0.8
			m.backlight_enabled = true
			m.backlight = Color(0.2, 0.05, 0.03)
			m.subsurf_scatter_enabled = quality() >= 3
			m.subsurf_scatter_strength = 0.22
			m.subsurf_scatter_skin_mode = true
		_reliefs.append([m, float(p["force"])])
		m.normal_scale = float(p["force"]) * relief_factor()
	_made[key] = m
	return m


## Profil courant (0 à 3), 3 dans l'éditeur.
static func quality() -> int:
	var tree := Engine.get_main_loop() as SceneTree
	var manager := tree.root.get_node_or_null("MobileGraphicsManager") if tree and not Engine.is_editor_hint() else null
	return manager.get("tier") if manager else 3


static func relief_factor() -> float:
	return [0.0, 0.6, 0.85, 1.0][quality()]


## Reprend les matières déjà posées quand le joueur change de profil.
static func refresh() -> void:
	for key: String in _made:
		var m: Material = _made[key]
		if m is ShaderMaterial and (m as ShaderMaterial).shader in [DECOR, DECOR_LITE]:
			(m as ShaderMaterial).shader = DECOR_LITE if quality() < 2 else DECOR
	for q: Array in _reliefs:
		var m := q[0] as StandardMaterial3D
		m.normal_enabled = quality() > 0
		m.normal_scale = float(q[1]) * relief_factor()
		if m.backlight_enabled:
			m.subsurf_scatter_enabled = quality() >= 3
