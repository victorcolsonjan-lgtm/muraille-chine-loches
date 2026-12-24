extends Node
## Photos de la zone d'essai avec les commandes tactiles. -- dossier vue vue ... (tactile, reglages, colosse, roulade, charge, pente)


func _ready() -> void:
	MaterialLibrary.unpacked = true
	get_viewport().anisotropic_filtering_level = Viewport.ANISOTROPY_DISABLED
	var a := OS.get_cmdline_user_args()
	for id in ["QuestManager", "MercenaryManager", "MissionManager", "FortManager"]:
		get_node("/root/" + id).save_path = "user://vz_%s.json" % id
	Campaign.checkpoint_path = "user://vz_r.json"
	Campaign.combat_path = "user://vz_c.json"
	MobileInputComponent.save_path = "user://vz_t.cfg"
	Campaign.new_game()
	var zone := (load("res://scenes/TestZone.tscn") as PackedScene).instantiate() as TestZone
	add_child(zone)
	var p := zone.player
	var pad := TouchPad.new()
	pad.player = p
	p.hud.touch = pad
	p.hud.add_child(pad)
	await _steps(20)
	p.hud.campaign._cards.clear()
	p.hud.campaign._hold = 0.0
	for v in a.slice(1):
		p.combat.reset()
		p.touch_move = Vector2.ZERO
		zone.summon(0)
		p.velocity = Vector3.ZERO
		p.global_position = Vector3(0, 0.02, 4)
		p.rotation.y = 0.0
		p.head.rotation.x = -0.12
		p._knight.rotation.y = PI
		await _steps(12)
		match v:
			"tactile":
				zone.summon(2)
				p.lock_target()
				p.touch_move = Vector2(0.7, -0.2)
				pad._move_id = 9
				pad._origin = Vector2(190, 540)
				pad._raw = Vector2(0.7, -0.2)
				pad._on[7] = "Esquive"
				pad._glow["Esquive"] = 1.0
				await _steps(26)
			"reglages":
				p.hud.open_settings()
				await _steps(4)
			"colosse":
				var g := zone.summon(3)[0]
				g._spot()
				await _steps(50)
				p.lock_target()
				await _steps(70)
				p.press_heavy()
				await _steps(45)
			"roulade":
				p.rotation.y = 0.9
				p.touch_move = Vector2(1, -0.3)
				p.press_dodge()
				await _steps(22)
			"pente":
				p.global_position = Vector3(-13.0, 1.75, -19.5)
				p.rotation.y = PI / 2.0 + 0.5
				p._knight.global_position = p.global_position
				p._knight.rotation.y = -PI / 2.0
				p.head.rotation.x = -0.25
				await _steps(40)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/z_%s.png" % [a[0], v])
		if v == "reglages":
			p.hud.settings.close()
		p.combat.dodger.release()
		p.combat.release_heavy()
	get_tree().quit()


## La physique avance d'un pas par image, quelle que soit la lenteur du rendu.
func _steps(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
