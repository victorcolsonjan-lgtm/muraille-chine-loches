extends Node
## Chaque paroi des forts est gravie pour de vrai, du pied au sommet, par les commandes du joueur.
## godot --headless --fixed-fps 60 --path . res://tests/voies.tscn


func _ready() -> void:
	MercenaryManager.enabled = false
	QuestManager.save_path = "user://vq.json"
	Campaign.checkpoint_path = "user://vr.json"
	FortManager.save_path = "user://vf.json"
	Campaign.new_game()
	var world: World = (load("res://scenes/World.tscn") as PackedScene).instantiate()
	add_child(world)
	while not world.place_ready:
		await get_tree().physics_frame
	for i in 20:
		await get_tree().physics_frame
	for g in get_tree().get_nodes_in_group(&"ghosts"):
		(g as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var p := world.player
	p.locked = false
	var bad := 0
	for r: ClimbRoute in get_tree().get_nodes_in_group(&"climb_routes"):
		p.velocity = Vector3.ZERO
		p.global_position = r.global_position + Vector3(0, 0.05, 0) - r.toward() * 0.35
		p.rotation.y = atan2(-r.toward().x, -r.toward().z)
		p.touch_move = Vector2.ZERO
		for i in 15:
			await get_tree().physics_frame
		p.combat.climb.grab(p.combat.climb.near())
		var on := p.combat.climb.on()
		p.touch_move = Vector2(0, -0.9)
		var n := 0
		while p.combat.climb.on() and n < 900:
			n += 1
			await get_tree().physics_frame
		p.touch_move = Vector2.ZERO
		for i in 40:
			await get_tree().physics_frame
		var rise := p.global_position.y - r.global_position.y
		var ok := on and p.is_on_floor() and rise > r.height - 1.4 and rise > 1.8
		bad += int(not ok)
		print("  %s  %s, paroi de %.1f m : %s, arrivé à %.1f m en %.1f s" % ["ok " if ok else "KO ", r.get_parent().get_parent().name, r.height, "accroché" if on else "refusé", rise, n / 60.0])
	print("== voies : ", "TOUT PASSE" if bad == 0 else "%d ECHEC(S)" % bad)
	get_tree().quit()
