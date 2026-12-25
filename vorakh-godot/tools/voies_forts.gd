extends Node
## Cherche où un mur se laisse grimper entre deux sols que l'histoire ouvre déjà. Entrée : paires.json ; sortie : voies.json.
## godot --headless --path . res://tools/voies_forts.tscn -- paires.json voies.json


func _ready() -> void:
	MercenaryManager.enabled = false
	Campaign.checkpoint_path = "user://essai_voies.json"
	var world: World = (load("res://scenes/World.tscn") as PackedScene).instantiate()
	add_child(world)
	while not world.place_ready:
		await get_tree().physics_frame
	for i in 30:
		await get_tree().physics_frame
	var space := world.get_world_3d().direct_space_state
	var pairs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var out := {}
	for id: String in pairs:
		var room := world.rooms[StringName(id)]
		var found: Array = []
		for q: Array in pairs[id]:
			var low := room.to_global(Vector3(q[0][0], q[0][1], q[0][2]))
			var top := room.to_global(Vector3(q[1][0], q[1][1], q[1][2]))
			var flat := (top - low).slide(Vector3.UP).normalized()
			for turn in 8: # parois droites seulement
				var dir := room.global_basis * Vector3(0, 0, 1).rotated(Vector3.UP, TAU * turn / 8)
				if dir.dot(flat) < 0.7:
					continue
				var r := ClimbComponent.survey(space, low, dir, [])
				var deep := 0.0
				if r.is_empty():
					r = _pile(space, low, top, dir)
					deep = r.get("fond", 0.0)
				if r.is_empty() or absf(r["sol"] - top.y) > 0.6:
					continue
				var foot := room.to_local(r["pied"])
				if found.any(func(f: Array) -> bool: return Vector2(f[0] - foot.x, f[2] - foot.z).length() < 9.0):
					continue
				found.append([snappedf(foot.x, 0.01), snappedf(foot.y, 0.01), snappedf(foot.z, 0.01), snappedf(wrapf(atan2(dir.x, dir.z) - room.global_rotation.y, -PI, PI), 0.01), snappedf(r["haut"] - r["pied"].y, 0.01), snappedf(r["pas"], 0.01), snappedf(deep, 0.01), q[2]])
				break
		out[id] = found
		print("VOIES ", id, " ", found)
	FileAccess.open(OS.get_cmdline_user_args()[1], FileAccess.WRITE).store_string(JSON.stringify(out))
	get_tree().quit()


## Pas de mur net : un contrefort de pierre adossé au rebord ferait-il l'affaire ? fond : son épaisseur.
func _pile(space: PhysicsDirectSpaceState3D, low: Vector3, top: Vector3, dir: Vector3) -> Dictionary:
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(low + Vector3.UP * 0.4, low + Vector3.DOWN, 1))
	if ground.is_empty() or ground["normal"].y < 0.99:
		return {}
	var foot: Vector3 = ground["position"]
	# le bord du sol d'en haut, en avançant
	var edge := -1.0
	var high := 0.0
	for i in 34:
		var d := 0.4 + i * 0.05
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(foot.x, top.y + 1.5, foot.z) + dir * d, Vector3(foot.x, top.y - 0.6, foot.z) + dir * d, 1))
		if h:
			if h["normal"].y < 0.95:
				return {}
			edge = d
			high = h["position"].y
			break
	if edge < 0.75: # il faut au moins 30 cm de pierre
		return {}
	var body := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.5, high - foot.y + 1.9, 0.85) # le couloir du grimpeur, dégagé jusqu'au-dessus du rebord
	body.shape = box
	body.transform = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)), foot + Vector3(0, box.size.y / 2.0 + 0.08, 0))
	if not space.intersect_shape(body, 1).is_empty():
		return {}
	var land := ClimbComponent.landing(space, foot, dir, high, [])
	if land.is_empty() or land["haut"] > high + 0.3 or land["haut"] < high - 0.05:
		return {}
	for x: float in [-0.5, 0.5]: # le sol porte toute la largeur du pilier
		var at := foot + dir * 0.6 + dir.cross(Vector3.UP) * x
		var g := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.4, at + Vector3.DOWN * 0.3, 1))
		if g.is_empty() or absf(g["position"].y - foot.y) > 0.1:
			return {}
	return { "pied": foot, "haut": land["haut"], "pas": land["pas"], "sol": land["sol"], "fond": edge - 0.45 + 0.02 }
