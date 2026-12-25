extends Node3D
## Sortir et ranger, image par image. -- dossier nom cap largeur "geste:arme:avancement[:clip:instant]" …
## geste : range, sort, rentre, passe (change d'arme vers celle-ci) ; arme : 1 (hanche), 2 (espadon) ou 3 (hache). Affiche écart de la main et hauteur des pointes.


func _ready() -> void:
	MaterialLibrary.unpacked = true
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var a := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.16, 0.18, 0.21)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.78, 0.9)
	env.environment.ambient_light_energy = 0.9
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(env)
	for q: Array in [[Vector3(-35, 40, 0), 2.2], [Vector3(-20, 200, 0), 1.6], [Vector3(-10, -70, 0), 0.8]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = q[0]
		l.light_energy = q[1]
		add_child(l)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 38
	cam.look_at_from_position(Vector3(0, 1.4, 4.4), Vector3(0, 1.08, 0))
	var shots: Array[Image] = []
	for q in a.slice(4):
		var w := q.split(":")
		var k := Knight.new()
		add_child(k)
		k.set_process(false)
		k.rotation.y = deg_to_rad(float(a[2]))
		k.two_hands = w[1] != "1"
		k.sheath.carry(w[1] == "3" or w[0] == "passe")
		var arm := "2" if k.two_hands else "1"
		k._anim.play(w[3] if w.size() > 3 else "garde" + arm if w[0] != "range" else "repos", 0.0)
		k._anim.seek(float(w[4]) if w.size() > 4 else 0.3, true)
		k._anim.pause()
		if w[0] == "rentre":
			k._drawn = 1.0
			k.sheath.force()
			for i in 12:
				k._hold_sword(0.1)
			k._drawn = 0.0
			k._hold_sword(0.0)
		elif w[0] == "passe":
			k.two_hands = not k.two_hands
			k._drawn = 9.0
			k.sheath.force()
			for i in 12:
				k._hold_sword(0.1)
			k.stance(not k.two_hands)
		elif w[0] == "sort":
			k._drawn = 1.0
			k._hold_sword(0.0)
		var whole := float((SwordSheath.DRAW_TIME if w[0] == "sort" else SwordSheath.SHEATHE_TIME)[int(k.two_hands)]) * float(w[2])
		if w[0] == "passe":
			whole = 0.55 * float(w[2])
		while whole > 0.0:
			k._hold_sword(minf(0.02, whole))
			whole -= 0.02
			await get_tree().process_frame
		await get_tree().process_frame
		k._hold_sword(0.0)
		k.sheath.riding = w.size() > 3 and w[3] == "selle"
		k.sheath.rolling = w.size() > 3 and w[3] == "roulade"
		for i in 60:
			k.sheath._swing(0.02)
		k.hold.plant = false
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		shots.append(get_viewport().get_texture().get_image())
		print("FOURREAU %s main %.0f mm, pointe dos %.2f m, hanche %.2f m, inclinaisons %.0f et %.0f" % [q, k.hold.stow_gap * 1000.0 if k.hold.stow > 0.99 else 0.0, k.sheath.tip_height(1), k.sheath.tip_height(0), k.sheath._cant[1], k.sheath._cant[0]])
		k.queue_free()
		await get_tree().process_frame
	var cols := int(a[3])
	var s := shots[0].get_size()
	var out := Image.create_empty(s.x * mini(cols, shots.size()), s.y * ceili(shots.size() / float(cols)), false, shots[0].get_format())
	for i in shots.size():
		out.blit_rect(shots[i], Rect2i(Vector2i.ZERO, s), Vector2i(i % cols * s.x, i / cols * s.y))
	out.save_jpg("%s/%s.jpg" % [a[0], a[1]], 0.9)
	get_tree().quit()
