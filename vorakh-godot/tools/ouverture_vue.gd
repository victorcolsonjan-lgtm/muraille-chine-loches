extends Node
## Planche des plans de l'ouverture, puis l'écran de jeu. -- sortie.png [premier plan, dernier plan]
func _ready() -> void:
	MaterialLibrary.unpacked = true
	QuestManager.save_path = "user://vue_q.json"
	Campaign.checkpoint_path = "user://vue_r.json"
	Narrator.save_path = "user://vue_v.json"
	Campaign.combat_path = "user://vue_c.json"
	FortManager.save_path = "user://vue_f.json"
	MissionManager.save_path = "user://vue_m.json"
	Campaign.new_game()
	MercenaryManager.enabled = false
	World.skip_title = true
	get_viewport().anisotropic_filtering_level = Viewport.ANISOTROPY_DISABLED
	RenderingServer.render_loop_enabled = false
	var world: World = (load("res://scenes/World.tscn") as PackedScene).instantiate()
	add_child(world)
	while not world.place_ready: await get_tree().physics_frame
	MobileGraphicsManager._shift(1)
	for i in 30: await get_tree().physics_frame
	var p := world.player
	p.hud.campaign.prologue(func() -> void: pass)
	var film := p.hud.campaign._page as Prologue
	film._sound.stop()
	film.set_process(false)
	var args := OS.get_cmdline_user_args()
	var shots: Array[Image] = []
	for i in range(int(args[1]), int(args[2]) + 1):
		if i >= film._shots.size():
			film.end()
			for k in 30: await get_tree().physics_frame
		elif film._shots[i].get("noir", false):
			continue
		else:
			var stop: float = film._shots[i + 1]["a"] if i + 1 < film._shots.size() else float(film._sheet["duree"]) - 1.6
			film.time = lerpf(film._shots[i]["a"], stop, 0.55)
			film._process(0.0)
			for k in 3: await get_tree().physics_frame
		RenderingServer.render_loop_enabled = true
		for k in 3: await get_tree().process_frame
		print("VUE %d %d s" % [i, Time.get_ticks_msec() / 1000])
		shots.append(get_viewport().get_texture().get_image())
		RenderingServer.render_loop_enabled = false
	var c := shots[0].get_size()
	var out := Image.create(c.x * 2, c.y * ((shots.size() + 1) / 2), false, shots[0].get_format())
	for i in shots.size(): out.blit_rect(shots[i], Rect2i(Vector2i.ZERO, c), Vector2i(c.x * (i % 2), c.y * (i / 2)))
	out.save_png(args[0])
	get_tree().quit()
