class_name MobileInputComponent
extends Node
## Réglages des commandes tactiles et forme du manche. Gardés dans user://commandes.cfg.

signal changed

## Places depuis le coin bas droit (y négatif) ou haut droit (y positif). Les touches forment un arc serré sous le pouce ;
## Saut est contre le bord, hors du chemin du regard.
const BASE := { "Lame": Vector2(-100, -100), "Esquive": Vector2(-250, -66), "Lourd": Vector2(-222, -190), "Garde": Vector2(-358, -60), "Agir": Vector2(-334, -174), "Saut": Vector2(-62, -250), "Cible": Vector2(-158, -290), "Épée": Vector2(-262, -298),
	"Plus": Vector2(-60, 54), "Fiole": Vector2(-156, 54), "Bas": Vector2(-252, 54), "Place": Vector2(-348, 54), "Réglages": Vector2(-444, 54), "Aigle": Vector2(-540, 54), "Appât": Vector2(-636, 54), "Dos": Vector2(-732, 54) }
const SIZES := { "Lame": 70.0, "Esquive": 54.0, "Lourd": 50.0, "Garde": 48.0, "Agir": 50.0, "Saut": 46.0, "Cible": 43.0, "Épée": 43.0 }
static var DEFAULTS := _with_profile(0, { "zone_morte": 0.12, "sensibilite": 1.0, "taille": 1.0, "opacite": 0.6, "vibrations": 0.6, "camera": 1.0, "musique": 0.8, "voix": 1.0, "effets": 1.0 })
static var LIMITS := _with_profile(1, { "zone_morte": Vector2(0.0, 0.4), "sensibilite": Vector2(0.5, 2.0), "taille": Vector2(0.8, 1.4), "opacite": Vector2(0.15, 0.9), "vibrations": Vector2(0.0, 1.0), "camera": Vector2(0.0, 1.0), "musique": Vector2(0.0, 1.0), "voix": Vector2(0.0, 1.0), "effets": Vector2(0.0, 1.0) })
const SMALL_RADIUS := 42.0

## Les places enregistrées avant cette disposition ne valent plus rien : on les oublie.
const LAYOUT := 3

static var save_path := "user://commandes.cfg"
var values := DEFAULTS.duplicate()
## Places choisies par le joueur : décalage depuis la place d'origine.
var moved := {}
## Arme portée au dos : hache, ou espadon.
var back_axe := true
## Dernière vibration demandée, en millisecondes (pour les essais : rien ne vibre sur un ordinateur).
var last_buzz := 0


## Ajoute les réglages de caméra de data/camera_mobile.json. what : 0 valeurs d'origine, 1 bornes.
static func _with_profile(what: int, own: Dictionary) -> Dictionary:
	var q := CameraProfile.of("reglages")
	for id: String in q:
		own[id] = float(q[id]["defaut"]) if what == 0 else Vector2(q[id]["min"], q[id]["max"])
	return own


func _ready() -> void:
	load_settings()


func load_settings() -> void:
	var f := ConfigFile.new()
	values = DEFAULTS.duplicate()
	moved = {}
	if f.load(save_path) != OK:
		return
	back_axe = bool(f.get_value("armes", "hache_au_dos", true))
	for id: String in DEFAULTS:
		var v: Variant = f.get_value("reglages", id, DEFAULTS[id])
		if v is float or v is int:
			values[id] = clampf(float(v), LIMITS[id].x, LIMITS[id].y)
	var age := int(f.get_value("version", "touches", 1))
	if age == 2: # l'ancien curseur unique devient deux vitesses
		for id: String in ["regard_x", "regard_y"]:
			values[id] = clampf(DEFAULTS[id] * float(f.get_value("reglages", "regard", 1.0)), LIMITS[id].x, LIMITS[id].y)
	if age < 2:
		values["opacite"] = DEFAULTS["opacite"]
		return
	for id: String in BASE:
		var p: Variant = f.get_value("places", id, Vector2.INF)
		if p is Vector2 and (p as Vector2).is_finite():
			moved[id] = p


func save() -> void:
	var f := ConfigFile.new()
	for id: String in values:
		f.set_value("reglages", id, values[id])
	for id: String in moved:
		f.set_value("places", id, moved[id])
	f.set_value("armes", "hache_au_dos", back_axe)
	f.set_value("version", "touches", LAYOUT)
	f.save(save_path)


func put(id: String, v: float) -> void:
	values[id] = clampf(v, LIMITS[id].x, LIMITS[id].y)
	changed.emit()


func reset_all() -> void:
	values = DEFAULTS.duplicate()
	moved = {}
	save()
	changed.emit()


## Manche brut (-1..1) -> manche utile : zone morte ronde, puis réponse progressive jusqu'au bord.
func shape(raw: Vector2) -> Vector2:
	var dead: float = values["zone_morte"]
	var l := raw.length()
	if l <= dead or l < 0.001:
		return Vector2.ZERO
	var k := clampf((l - dead) / (1.0 - dead) * float(values["sensibilite"]), 0.0, 1.0)
	return raw / l * k


func radius(id: String) -> float:
	return float(SIZES.get(id, SMALL_RADIUS)) * float(values["taille"])


## Place d'un bouton à l'écran, toujours entière dans la zone sûre (encoche, coins arrondis).
func spot(id: String, area: Rect2) -> Vector2:
	var b: Vector2 = BASE[id] * float(values["taille"])
	var p := Vector2(area.end.x + b.x, (area.position.y if b.y > 0.0 else area.end.y) + b.y) + (moved.get(id, Vector2.ZERO) as Vector2)
	var r := radius(id)
	return p.clamp(area.position + Vector2(r, r), area.end - Vector2(r, r))


## Déplace un bouton jusqu'à ce point.
func move_to(id: String, at: Vector2, area: Rect2) -> void:
	var before: Vector2 = moved.get(id, Vector2.ZERO)
	moved.erase(id)
	var home := spot(id, area)
	moved[id] = at - home if at.is_finite() else before
	changed.emit()


## Boutons qui se chevauchent, pour prévenir le joueur.
func overlaps(area: Rect2) -> Array:
	var out := []
	var ids := BASE.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			if spot(ids[i], area).distance_to(spot(ids[j], area)) < (radius(ids[i]) + radius(ids[j])) * 0.86:
				out.append([ids[i], ids[j]])
	return out


func buzz(ms: int, strength := 1.0) -> void:
	var s := strength * float(values["vibrations"])
	last_buzz = ms if s > 0.01 else 0
	if s > 0.01 and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms, clampf(s, 0.0, 1.0))
