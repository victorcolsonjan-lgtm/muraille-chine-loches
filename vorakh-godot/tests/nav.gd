extends Node
## Vérifie que chaque ancre est reliée au seuil par la navigation (portes de quête ouvertes ou non).


func _ready() -> void:
	QuestManager.save_path = "user://essai_nav.json"
	QuestManager.reset_all()
	Campaign.checkpoint_path = "user://essai_nav_reprise.json"
	var world: World = (load("res://scenes/World.tscn") as PackedScene).instantiate()
	add_child(world)
	for i in 4000:
		OS.delay_msec(5)
		await get_tree().physics_frame
		if world.rooms.values().all(func(r: InteriorBase) -> bool: return r.bakes > 0) and NavigationServer3D.map_get_iteration_id(world.get_world_3d().navigation_map) > 2:
			break
	for i in 60:
		OS.delay_msec(20)
		await get_tree().physics_frame
	var map := world.get_world_3d().navigation_map
	for room: InteriorBase in world.rooms.values():
		var from := room.to_global(room.plan.spawn()["pos"])
		for a: Node3D in room.anchor_root.get_children():
			var path := NavigationServer3D.map_get_path(map, from, a.global_position, true)
			var end := room.to_local(path[-1]) if path.size() else Vector3.ZERO
			var gap := end.distance_to(a.position)
			if gap > 1.9:
				print(room.monument_id, " ", a.name, " but ", a.position.snappedf(0.1), " fin ", end.snappedf(0.1))
	print("fini")
	get_tree().quit()
