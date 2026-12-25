extends Node
## Photos du monde. -- dossier  nom,x,y,z,cx,cy,cz  nom,...   (repère du monde ; préfixe id: = repère du monument)


func _ready() -> void:
	QuestManager.save_path = "user://photo.json"
	QuestManager.reset_all()
	World.skip_title = true
	Campaign.checkpoint_path = "user://photo_reprise.json"
	var args := OS.get_cmdline_user_args()
	MaterialLibrary.unpacked = true
	get_viewport().anisotropic_filtering_level = Viewport.ANISOTROPY_DISABLED
	var world: World = (load("res://scenes/World.tscn") as PackedScene).instantiate()
	add_child(world)
	await get_tree().process_frame
	if OS.has_environment("PROFIL"): # 0 à 3
		MobileGraphicsManager._shift(int(OS.get_environment("PROFIL"))) # sans toucher aux réglages enregistrés
	world.player.hud.visible = false
	world.player.set_physics_process(false)
	world.player.set_process(false)
	world.player._knight.visible = false
	world.player.lantern.visible = false
	var cam := Camera3D.new()
	cam.fov = 68
	cam.far = 420
	add_child(cam)
	cam.make_current()
	for a in args.slice(1):
		var q := a.split(",")
		var v := PackedFloat32Array()
		for t in q.slice(1):
			v.append(float(t))
		var from := Vector3(v[0], v[1], v[2])
		var to := Vector3(v[3], v[4], v[5])
		var name_ := q[0]
		if ":" in name_:
			var room := world.rooms[StringName(name_.split(":")[0])]
			from = room.to_global(from)
			to = room.to_global(to)
			name_ = name_.split(":")[1]
		cam.look_at_from_position(from, to)
		world.player.global_position = from - Vector3(0, 1.6, 0)
		world.player._knight.global_position = Vector3(0, -80, 0)
		for i in 14:
			await get_tree().process_frame
			world._process(0.5)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args[0], name_])
		print(name_, " ", MobileGraphicsManager.report(), " appels ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
