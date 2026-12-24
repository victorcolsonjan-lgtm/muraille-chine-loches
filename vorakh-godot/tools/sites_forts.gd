extends Node
## Mesure le sol atteignable de chaque lieu et l'écrit en JSON, pour choisir où poser la garnison.
## godot --headless --path . res://tools/sites_forts.tscn -- sortie.json [part sur 4]


func _ready() -> void:
	MercenaryManager.enabled = false
	Campaign.checkpoint_path = "user://essai_sites.json"
	var world: World = (load("res://scenes/World.tscn") as PackedScene).instantiate()
	add_child(world)
	while not (world.place_ready and world.rooms.values().all(func(r: InteriorBase) -> bool: return r.bakes > 0)):
		OS.delay_msec(5)
		await get_tree().physics_frame
	for i in 40:
		OS.delay_msec(10)
		await get_tree().physics_frame
	var map := world.get_world_3d().navigation_map
	var space := world.get_world_3d().direct_space_state
	var out := {}
	var part := int(OS.get_cmdline_user_args()[1])
	for id: StringName in world.rooms:
		if world.rooms.keys().find(id) % 4 != part:
			continue
		var room := world.rooms[id]
		var mesh := room.region.navigation_mesh
		var verts := mesh.get_vertices()
		var start := room.to_global(room.plan.spawn()["pos"])
		var seen := {}
		var list: Array = []
		for k in mesh.get_polygon_count():
			var poly := mesh.get_polygon(k)
			for t in poly.size() - 2:
				var a := verts[poly[0]]
				var b := verts[poly[t + 1]]
				var c := verts[poly[t + 2]]
				var n := maxi(1, ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), a.distance_to(c))) / 0.8))
				for i in n + 1:
					for j in n + 1 - i:
						var p := a + (b - a) * i / n + (c - a) * j / n
						var key := Vector3i((p / Vector3(1.5, 1.0, 1.5)).round())
						if seen.has(key):
							continue
						seen[key] = true
						var g := room.to_global(p)
						var path := NavigationServer3D.map_get_path(map, start, g, true)
						if path.is_empty() or path[-1].distance_to(g) > 0.6:
							continue
						var length := 0.0
						for q in path.size() - 1:
							length += path[q].distance_to(path[q + 1])
						# dégagement : distance au bord du sol praticable, et au mur
						var clear := 4.0
						var wall := 8.0
						var yaw := 0.0
						var rays: Array[float] = []
						var steep := 0.0
						for d in 8:
							var dir := Vector3(cos(TAU * d / 8), 0, sin(TAU * d / 8))
							for r: float in [0.6, 1.2, 2.0, 3.0]:
								if r >= clear:
									break
								var near := NavigationServer3D.map_get_closest_point(map, g + dir * r)
								if Vector2(near.x - g.x - dir.x * r, near.z - g.z - dir.z * r).length() > 0.25 or absf(near.y - g.y) > 1.2:
									clear = r
									break
							var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3(0, 0.7, 0), g + Vector3(0, 0.7, 0) + dir * 8.0, 1))
							rays.append(hit["position"].distance_to(g + Vector3(0, 0.7, 0)) if hit else 8.0)
							var beside := NavigationServer3D.map_get_closest_point(map, g + dir * 1.1)
							if Vector2(beside.x - g.x, beside.z - g.z).length() > 0.7:
								steep = maxf(steep, absf(beside.y - g.y))
							if hit and hit["position"].distance_to(g + Vector3(0, 0.7, 0)) < wall:
								wall = hit["position"].distance_to(g + Vector3(0, 0.7, 0))
								yaw = wrapf(atan2(-dir.x, -dir.z) - room.global_rotation.y, -PI, PI) # dos au mur
						var roof := space.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3(0, 1.0, 0), g + Vector3(0, 40, 0), 1))
						var trip: Array = []
						for w in path:
							var lw := room.to_local(w)
							trip.append([snappedf(lw.x, 0.01), snappedf(lw.y, 0.01), snappedf(lw.z, 0.01)])
						list.append([snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01), snappedf(length, 0.1), clear, snappedf(wall, 0.01), 0 if roof.is_empty() else 1, snappedf(yaw, 0.01), snappedf(range(4).map(func(k: int) -> float: return rays[k] + rays[k + 4]).min(), 0.01), snappedf(steep, 0.01), trip])
		var avoid: Array = []
		for d in room.plan.anchors():
			avoid.append([d["pos"].x, d["pos"].y, d["pos"].z, 2.6])
		for g2 in room.plan.ghosts():
			for r: Vector3 in g2["route"]:
				avoid.append([r.x, r.y, r.z, 1.6])
		var e := room.plan.exit_position()
		avoid.append([e.x, e.y, e.z, 4.0])
		var road: Array = [] # premier trajet vers le point le plus lointain : sert à trouver un passage étroit
		var far: Array = list[0] if list.size() else []
		for q: Array in list:
			if q[3] > far[3]:
				far = q
		if far.size():
			for w in NavigationServer3D.map_get_path(map, start, room.to_global(Vector3(far[0], far[1], far[2])), true):
				var l := room.to_local(w)
				road.append([snappedf(l.x, 0.01), snappedf(l.y, 0.01), snappedf(l.z, 0.01)])
		var roads: Array = [] # trajets de l'histoire : rien ne doit s'y poser
		for d in room.plan.anchors():
			var trail: Array = []
			for w in NavigationServer3D.map_get_path(map, start, room.to_global(d["pos"]), true):
				var l := room.to_local(w)
				trail.append([snappedf(l.x, 0.01), snappedf(l.y, 0.01), snappedf(l.z, 0.01)])
			roads.append(trail)
		var s: Vector3 = room.plan.spawn()["pos"]
		var bo := room.plan.bounds()
		out[id] = { "spawn": [s.x, s.y, s.z], "bounds": [bo.position.x, bo.position.y, bo.position.z, bo.end.x, bo.end.y, bo.end.z], "avoid": avoid, "road": road, "roads": roads, "points": list }
		print(id, " ", list.size(), " points, y ", list.map(func(q: Array) -> float: return q[1]).min(), " à ", list.map(func(q: Array) -> float: return q[1]).max(), ", plus long trajet ", far[3])
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(JSON.stringify(out))
	get_tree().quit()
