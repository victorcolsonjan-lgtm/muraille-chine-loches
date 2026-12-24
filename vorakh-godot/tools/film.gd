extends Node
## Images du jeu réel, vues par la caméra du joueur. -- dossier  pied|cheval


func _ready() -> void:
	QuestManager.save_path = "user://photo.json"
	QuestManager.reset_all()
	var args := OS.get_cmdline_user_args()
	var world: World = (load("res://scenes/World.tscn") as PackedScene).instantiate()
	add_child(world)
	var p := world.player
	for i in 30:
		await get_tree().physics_frame
	if args[1] == "cheval":
		world.horse.global_position = Vector3(-3, 0.05, 9)
		p.mount(world.horse)
		await _run(p, Vector3(-9, 0, 0), 45)
		await _run(p, Vector3(-4, 0, -9), 45)
		p.set_yaw(PI * 0.32)
		await _run(p, Vector3(0, 0, -14.5), 30)
		await _shot("%s/g1.png" % args[0])
		p.set_yaw(PI * 0.9)
		await _run(p, Vector3(4, 0, -30), 24)
		await _shot("%s/g2.png" % args[0])
	else:
		p.set_yaw(-0.8)
		await _run(p, Vector3(3.2, 0, 11.4), 25)
		for i in 20:
			await get_tree().physics_frame
		await _shot("%s/g3.png" % args[0])
		p.global_position = world.rooms[&"cathedrale"].to_global(Vector3(0, 0.1, -9))
		p.set_yaw(-PI / 2)
		await _run(p, world.rooms[&"cathedrale"].to_global(Vector3(0, 0, -30)), 50)
		await _shot("%s/g4.png" % args[0])
	get_tree().quit()


func _run(p: Player, to: Vector3, frames: int) -> void:
	for i in frames:
		var d := to - p.global_position
		p.auto_direction = Vector3(d.x, 0, d.z).normalized()
		await get_tree().physics_frame
	p.auto_direction = Vector3.ZERO


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
