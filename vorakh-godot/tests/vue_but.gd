extends Node
## Images de la traînée dorée et du but : -- sortie.png n (n = quêtes déjà finies)
func _ready() -> void:
	var out := OS.get_cmdline_user_args()
	MaterialLibrary.unpacked = true
	get_viewport().anisotropic_filtering_level = Viewport.ANISOTROPY_DISABLED
	get_viewport().disable_3d = true
	Engine.max_physics_steps_per_frame = 8
	for a in ["QuestManager", "MercenaryManager", "FortManager", "MissionManager", "Narrator"]: get_node("/root/" + a).set("save_path", "user://vb_%s_%s.json" % [a, out[1]])
	Campaign.checkpoint_path = "user://vb_r%s.json" % out[1]
	Campaign.combat_path = "user://vb_c%s.json" % out[1]
	Campaign.new_game()
	MercenaryManager.enabled = false
	World.skip_title = true
	var w: World = (load("res://scenes/World.tscn") as PackedScene).instantiate()
	add_child(w)
	for q in Campaign.main_quests().slice(0, int(out[1])): QuestManager.force_resolve(q, 0)
	Narrator.hush()
	print("A ", Time.get_ticks_msec())
	while not w.place_ready: await get_tree().physics_frame
	for i in 150: await get_tree().physics_frame
	w.player.locked = false
	print("B ", Time.get_ticks_msec())
	if out.size() > 2 and out[2] != "-":
		var v := out[2].split(",")
		w.player.global_position = Vector3(float(v[0]), float(v[1]), float(v[2]))
		for i in 60: await get_tree().physics_frame
	var to := w.guide.ahead(5.0) - w.player.global_position
	w.player.set_yaw(atan2(-to.x, -to.z) + (0.0 if out.size() < 4 else float(out[3])))
	for i in 60: await get_tree().physics_frame
	print("C ", Time.get_ticks_msec())
	get_viewport().disable_3d = false
	for i in 14: await get_tree().process_frame
	print("VUE traits %d force %.2f %s poursuivants %d" % [w.guide._dots.multimesh.visible_instance_count, w.guide._show, w.guide._spots[0].origin if w.guide._spots else null, ACQuestDirector.hunters()])
	print("VUE longueur %.0f but %s | %s" % [w.guide.length, w.player.hud.campaign._goal.text, w.player.hud.campaign._where.text])
	get_viewport().get_texture().get_image().save_png(out[0])
	get_tree().quit()
