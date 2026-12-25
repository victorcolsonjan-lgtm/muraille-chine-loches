class_name Sfx
extends RefCounted
## Les bruitages (audio/sons, faits par tools/voix/faire_sons.py). Chaque son a plusieurs prises : jamais deux fois la même à la suite.

## Décibels de chaque son.
const LEVELS := {
	&"lame": -7.0, &"hache": -3.0, &"touche": 1.0, &"blesse": 1.0, &"garde": -3.0, &"parade": -1.0, &"brise": 1.0, &"degaine": -6.0, &"rengaine": -7.0,
	&"choc_chair": 1.0, &"choc_cuir": 0.0, &"choc_maille": -1.0, &"choc_plaque": 0.0, &"choc_pierre": -1.0, &"choc_spectre": -2.0, &"arme": -10.0,
	&"alerte": -3.0, &"aigle": -4.0, &"plainte": -6.0, &"dissout": -4.0, &"esquive": -7.0, &"roulade": -4.0, &"parfaite": -3.0, &"charge": -6.0, &"verrou": -12.0,
	&"pas_neige": -8.0, &"pas_pierre": -9.0, &"pas_bois": -8.0, &"armure": -17.0,
	&"clic": -8.0, &"etape": -6.0, &"quete": -3.0, &"erreur": -7.0, &"niveau": -6.0, &"sceau": 0.0,
}
const TAKES := {
	&"pas_neige": 5, &"pas_pierre": 5, &"pas_bois": 4, &"armure": 5, &"lame": 4, &"hache": 3, &"touche": 4, &"blesse": 2, &"garde": 3, &"parade": 3, &"brise": 2, &"degaine": 2, &"rengaine": 2,
	&"choc_chair": 3, &"choc_cuir": 2, &"choc_maille": 2, &"choc_plaque": 3, &"choc_pierre": 3, &"choc_spectre": 2, &"arme": 3, &"esquive": 2, &"roulade": 2, &"plainte": 3, &"dissout": 2,
}

## Ce qu'on a sous les pieds : neige, pierre ou bois.
static var ground := &"neige"
static var played := {} ## combien de fois chaque son a été demandé
static var _last := {}
static var _cache := {}


static func play(at: Node3D, id: StringName) -> void:
	var soft := 0.0
	if id == &"pas" or id == &"pas_bas":
		soft = -11.0 if id == &"pas_bas" else 0.0
		id = StringName("pas_" + ground)
	played[id] = int(played.get(id, 0)) + 1
	if DisplayServer.get_name() == "headless" or not at.is_inside_tree():
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = take(id)
	p.volume_db = LEVELS[id] + soft + randf_range(-1.2, 0.6)
	p.pitch_scale = randf_range(0.95, 1.06)
	p.max_distance = 40.0
	p.bus = &"Effets"
	at.get_tree().current_scene.add_child(p)
	p.global_position = at.global_position
	p.finished.connect(p.queue_free)
	p.play()


## Un son du jeu lui-même, sans lieu : clic, étape franchie, sceau brisé.
static func ui(tree: SceneTree, id: StringName) -> void:
	played[id] = int(played.get(id, 0)) + 1
	if DisplayServer.get_name() == "headless":
		return
	var p := AudioStreamPlayer.new()
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.stream = take(id)
	p.volume_db = LEVELS[id]
	p.bus = &"Effets"
	tree.root.get_node(^"MusicManager").add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


static func take(id: StringName) -> AudioStream:
	var n: int = TAKES.get(id, 1)
	var k := randi() % n
	if n > 1 and k == int(_last.get(id, -1)):
		k = (k + 1) % n
	_last[id] = k
	var path := "res://audio/sons/%s_%d.ogg" % [id, k]
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]
