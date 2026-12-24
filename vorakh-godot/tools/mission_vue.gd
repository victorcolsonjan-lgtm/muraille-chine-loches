extends Node
## Photos d'une mission en cours. photo : NOM, mission, état (suite de secondes), caméra et cible en repère du lieu.
## godot --path . res://tools/mission_vue.tscn -- DOSSIER "nom;mission;étape;joueur x,y,z;caméra x,y,z;cible x,y,z" ...
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	QuestManager.save_path = "user://vue_q.json"
	Campaign.checkpoint_path = "user://vue_r.json"
	Campaign.combat_path = "user://vue_c.json"
	MissionManager.save_path = "user://vue_m.json"
	FortManager.save_path = "user://vue_f.json"
	MercenaryManager.save_path = "user://vue_p.json"
	MercenaryManager.enabled = false
	Campaign.new_game()
	World.skip_title = true
	MaterialLibrary.unpacked = true
	get_viewport().anisotropic_filtering_level = Viewport.ANISOTROPY_DISABLED
	for a in 4:
		for q: StringName in Campaign.ACTS[a]["quests"]:
			Campaign.complete_quest(q)
	MissionManager.choices = { "m1_messager": "prevenir", "m2_marche": "route_mines" }
	var world := (load("res://scenes/World.tscn") as PackedScene).instantiate() as World
	add_child(world)
	while not (world.place_ready and world.rooms.values().all(func(r: InteriorBase) -> bool: return r.bakes > 0)):
		await get_tree().process_frame
	print("t monde ", Time.get_ticks_msec())
	for a in args.slice(1):
		var q := a.split(";")
		var m: Mission
		for n in MissionManager.missions():
			if n.id.begins_with(q[1]):
				m = n
		MissionManager.choices.erase(m.id)
		var p := world.player
		p.hud._queue.clear()
		p.hud.campaign._cards.clear()
		if not m.running():
			p.global_position = m.giver_position() + Vector3(0, 0.1, 1.5)
			if m.state == Mission.State.OFF:
				m._offer()
			m.begin()
		await get_tree().process_frame
		var i := int(q[2])
		m.walker.position = Mission.at(m.step_data(i)["pos"])
		m.walker.walk_from(i)
		var at := Array(q[3].split(",")).map(func(v: String) -> float: return float(v))
		p.velocity = Vector3.ZERO
		p.global_position = m.to_global(Mission.at(at))
		var look := m.walker.global_position - p.global_position
		p.set_yaw(atan2(-look.x, -look.z))
		p.head.rotation.x = -0.12
		p._knight.rotation.y = p.rotation.y * 0.0 + PI
		await get_tree().create_timer(1.6).timeout
		if q.size() > 5:
			var cam := Camera3D.new()
			cam.fov = 60
			add_child(cam)
			cam.global_position = m.to_global(Mission.at(Array(q[4].split(",")).map(func(v: String) -> float: return float(v))))
			cam.look_at(m.to_global(Mission.at(Array(q[5].split(",")).map(func(v: String) -> float: return float(v)))))
			cam.make_current()
			await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args[0], q[0]])
		print("t ", q[0], " ", Time.get_ticks_msec())
		p._camera.make_current()
		m.abort()
		await get_tree().process_frame
	get_tree().quit()
