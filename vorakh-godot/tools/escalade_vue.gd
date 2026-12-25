extends Node
## L'escalade et la caméra telles qu'on les voit en jeu. -- sortie.png
func _ready() -> void:
	MaterialLibrary.unpacked = true
	MobileInputComponent.save_path = "user://vue.cfg"
	QuestManager.save_path = "user://vue_q.json"
	Campaign.checkpoint_path = "user://vue_r.json"
	var zone: TestZone = (load("res://scenes/TestZone.tscn") as PackedScene).instantiate()
	add_child(zone)
	var p := zone.player
	var t := TouchPad.new()
	t.player = p
	p.hud.touch = t
	p.hud.add_child(t)
	var shots: Array[Image] = []
	var snap := func() -> void:
		RenderingServer.render_loop_enabled = true
		for k in 3: await get_tree().process_frame
		print("VUE ", Time.get_ticks_msec())
		shots.append(get_viewport().get_texture().get_image())
		RenderingServer.render_loop_enabled = false
	RenderingServer.render_loop_enabled = false
	for i in 40: await get_tree().physics_frame
	await snap.call()
	p.global_position = Vector3(-32, 0.03, -4.9)
	for i in 30: await get_tree().physics_frame
	p.combat.climb.grab(p.combat.climb.near())
	p.touch_move = Vector2(0, -0.9)
	for n: int in [45, 20, 20]:
		for i in n: await get_tree().physics_frame
		await snap.call()
	print("VUE accroché ", p.combat.climb.on())
	for i in 300:
		if p.combat.climb._crest >= 0.0: break
		await get_tree().physics_frame
	for n: int in [11, 9, 20]:
		for i in n: await get_tree().physics_frame
		await snap.call()
	p.touch_move = Vector2.ZERO
	p.global_position = Vector3(-35, 0.03, 14)
	p.rotation.y = 0
	for i in 60: await get_tree().physics_frame
	await snap.call()
	var c := shots[0].get_size()
	var out := Image.create(c.x * 4, c.y * 2, false, shots[0].get_format())
	for i in shots.size(): out.blit_rect(shots[i], Rect2i(Vector2i.ZERO, c), Vector2i(c.x * (i % 4), c.y * (i / 4)))
	out.save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
