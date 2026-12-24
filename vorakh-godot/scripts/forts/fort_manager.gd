extends Node
## Autoload FortManager : fiche des forts (data/forts.json), perception commune, bruits, cachettes, butin, sauvegarde.
## Tous les lieux partagent cette logique ; en ajouter un ne demande qu'une entrée dans le JSON.
## Rien ici ne bloque l'histoire : un fort donne de l'expérience, du butin et des voyages, jamais une clé.

signal fort_changed(fort: Fort)
signal fort_freed(fort: Fort, xp: int)
signal alarm_raised(fort: Fort)
signal loot_changed

enum Suspicion { NEUTRE, CURIEUX, SOUPCONNE, HOSTILE, CHASSE }

const SHEET := "res://data/forts.json"
const NAMES := ["Neutre", "Curieux", "Soupçonné", "Hostile", "Chasse"]
const MAX_VIALS := 3
const MAX_LURES := 6

var save_path := "user://forts.json"
## Coupé par les essais qui n'en veulent pas.
var enabled := true
var sheet: Dictionary = {}
var see: Dictionary = {}
var hear: Dictionary = {}
var doubt: Dictionary = {}
var hiding: Dictionary = {}

## Butin porté par Vaelen, et état de chaque lieu.
var vials := 1
var lures := 3
var shards: Array = []
var places: Dictionary = {}

## Vaelen est-il introuvable, et à quel point est-il éclairé (0 à 1) ?
var concealed := false
var light := 1.0
var malus := 0.0

var _unseen := 9.0
var _slow := 0.0


func _ready() -> void:
	sheet = JSON.parse_string(FileAccess.get_file_as_string(SHEET))
	see = sheet["reglages"]["vue"]
	hear = sheet["reglages"]["bruit"]
	doubt = sheet["reglages"]["suspicion"]
	hiding = sheet["reglages"]["cachettes"]
	load_game()


func rules(part: String) -> Dictionary:
	return sheet["reglages"][part]


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func forts() -> Array[Fort]:
	var out: Array[Fort] = []
	out.assign(get_tree().get_nodes_in_group(&"forts"))
	return out


func fort_at(at: Vector3, margin := 0.0) -> Fort:
	for f in forts():
		if f.contains(at, margin):
			return f
	return null


func _process(delta: float) -> void:
	malus = maxf(0.0, malus - delta)
	_slow -= delta
	_unseen += delta
	var p := player()
	if p == null or not p.is_inside_tree():
		return
	if _slow <= 0.0:
		_slow = 0.2
		light = light_at(p.global_position) if p.is_inside_tree() else 1.0
		for g: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
			if g.hunting() and g.is_physics_processing() and g.global_position.distance_to(p.global_position) < 22.0 and g._sees(p):
				_unseen = 0.0
				break
	concealed = (p.stash != null or p.crouched and spot_at(p.global_position) != null or MissionManager.blended(p)) and _unseen >= float(hiding["delai_sans_etre_vu_s"])


# ---------------- perception

static func rank(value: float, chasing := false) -> Suspicion:
	var d := FortManager.doubt
	if value >= d["hostile"]:
		return Suspicion.HOSTILE
	if chasing:
		return Suspicion.CHASSE
	if value >= d["soupconne"]:
		return Suspicion.SOUPCONNE
	return Suspicion.CURIEUX if value >= d["curieux"] else Suspicion.NEUTRE


## Part de montée du doute, 0 = invisible. facing : cosinus entre le regard et le joueur ; rise : hauteur du joueur au-dessus.
func visibility(distance: float, reach: float, facing: float, rise: float, crouched: bool, speed: float, lit: float) -> float:
	reach *= pressure()
	if distance > reach or facing < float(see["cotes"]) or rise > float(see["hauteur_aveugle"]) or rise < -float(see["hauteur_aveugle"]):
		return 0.0
	var out := clampf(1.15 - pow(distance / reach, 0.8), 0.05, 1.0)
	if distance < reach * 0.35: # à cette distance, on ne se demande pas longtemps
		out *= 1.6
	if facing < float(see["face"]):
		out *= float(see["facteur_cotes"])
	out *= lerpf(see["ombre"], see["pleine_lumiere"], lit)
	if crouched:
		out *= float(see["accroupi"])
	if speed > 5.5:
		out *= float(see["course"])
	elif speed < 0.3:
		out *= float(see["immobile"])
	if rise > float(see["hauteur_genee"]):
		out *= float(see["facteur_hauteur"])
	elif rise < -float(see["hauteur_genee"]):
		out *= float(see["facteur_contrebas"])
	return out * pressure()


## Après une alarme, la garnison garde les yeux ouverts un moment.
func pressure() -> float:
	return float(rules("alarme")["malus_vue"]) if malus > 0.0 else 1.0


## Lumière reçue à cet endroit : ciel, ambiance, feux et lanternes proches.
func light_at(at: Vector3) -> float:
	var out := 0.16
	var world := get_tree().get_first_node_in_group(&"world") as World
	if world:
		out += float(world._mood["ambient_energy"]) * 0.16 + world.sky.sun_power * (0.12 if world._sheltered else 0.5)
	for l: OmniLight3D in get_tree().get_nodes_in_group(&"feux"):
		if l.is_visible_in_tree():
			var near := 1.0 - l.global_position.distance_to(at) / l.omni_range
			if near > 0.0:
				out += near * near * minf(l.light_energy, 4.0) * 0.45
	var p := player()
	if p and not p.crouched: # sa lanterne le trahit ; accroupi, il l'étouffe
		out += 0.14
	return clampf(out, 0.0, 1.0)


## Un bruit part d'ici. Un mur entre les deux le divise.
func noise(at: Vector3, radius: float) -> void:
	if radius <= 0.0:
		return
	for g: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
		var d := g.global_position.distance_to(at)
		if d > radius or not g.is_physics_processing():
			continue
		if d > radius * float(hear["mur"]):
			var ray := PhysicsRayQueryParameters3D.create(g.global_position + Vector3(0, 1.4, 0), at + Vector3(0, 1.0, 0), 1)
			if not g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				continue
		g.hear(at)


func spot_at(at: Vector3) -> FortProp:
	for s: FortProp in get_tree().get_nodes_in_group(&"cachettes"):
		if s.kind == &"buisson" and s.global_position.distance_to(at) < float(hiding["rayon"]):
			return s
	return null


# ---------------- butin et voyages

func add_loot(new_vials: int, new_lures: int, shard := "") -> void:
	vials = clampi(vials + new_vials, 0, MAX_VIALS)
	lures = clampi(lures + new_lures, 0, MAX_LURES)
	if shard != "" and not shard in shards:
		shards.append(shard)
	save_game()
	loot_changed.emit()


func bonus_health() -> float:
	return shards.size() * float(sheet["recompenses"]["vie_par_eclat"])


func can_travel() -> bool:
	return ACQuestDirector.hunters() == 0 and malus <= 0.0


func destinations(from: Fort) -> Array[Fort]:
	return forts().filter(func(f: Fort) -> bool: return f != from and f.state == Fort.State.LIBERE)


func freed(id: StringName) -> bool:
	return bool(places.get(String(id), {}).get("libre", false))


# ---------------- sauvegarde

func record(id: StringName) -> Dictionary:
	return places.get_or_add(String(id), { "connu": false, "observe": false, "capitaine": false, "alarme": false, "prisonnier": false, "libre": false, "lieutenants": [], "coffres": [], "documents": [] })


func save_game() -> void:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({ "version": 1, "fioles": vials, "appats": lures, "eclats": shards, "lieux": places }))


func load_game() -> void:
	vials = 1
	lures = 3
	shards = []
	places = {}
	if not FileAccess.file_exists(save_path):
		return
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not v is Dictionary:
		return
	vials = clampi(int(v.get("fioles", 1)), 0, MAX_VIALS)
	lures = clampi(int(v.get("appats", 3)), 0, MAX_LURES)
	var known: Array = (sheet["forts"] as Dictionary).values().map(func(f: Dictionary) -> String: return f["eclat"])
	if v.get("eclats") is Array:
		for s: Variant in v["eclats"]:
			if s in known and not s in shards:
				shards.append(s)
	if v.get("lieux") is Dictionary:
		for id: String in v["lieux"]:
			if not sheet["forts"].has(id) or not v["lieux"][id] is Dictionary:
				continue
			var mine := record(StringName(id))
			for key: String in mine:
				var said: Variant = v["lieux"][id].get(key)
				if mine[key] is bool and said is bool:
					mine[key] = said
				elif mine[key] is Array and said is Array:
					mine[key] = said.filter(func(n: Variant) -> bool: return n is float or n is int).map(func(n: Variant) -> int: return int(n))


func clear_all() -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	malus = 0.0
	load_game()
	loot_changed.emit()
