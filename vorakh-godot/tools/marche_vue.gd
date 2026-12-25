extends Node3D
## La démarche, image par image, de profil et de face. -- sortie.png [clip durée]
func _ready() -> void:
	MaterialLibrary.unpacked = true
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.2, 0.22, 0.26)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.85, 0.95)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.light_energy = 2.0
	add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.3
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.0, 5), Vector3(0, 1.0, 0))
	var k := Knight.new()
	add_child(k)
	var w := StrideWarp.new()
	var f := GroundFeet.new()
	k.warp_with(w, f)
	f.weight = 0.0
	k.two_hands = false
	var a := OS.get_cmdline_user_args()
	var clip: StringName = StringName(a[1]) if a.size() > 1 else &"marche"
	var long := float(a[2]) if a.size() > 2 else 1.133
	if clip != &"marche":
		k.stow()
	k.play(clip)
	var s := k._skeleton
	var row: Array[Image] = []
	for yaw: float in [90.0, 0.0 if clip == &"marche" else 200.0]:
		k.rotation_degrees.y = yaw
		for i in 7:
			k._anim.speed_scale = 0.0
			k._anim.seek(i / 7.0 * long, true)
			w.swagger = 1.0 if clip == &"marche" else 0.0
			w.phase = i / 7.0
			for n in 3: await get_tree().process_frame
			row.append(get_viewport().get_texture().get_image())
	var c := row[0].get_size()
	var out := Image.create(c.x * 7, c.y * 2, false, row[0].get_format())
	for i in row.size(): out.blit_rect(row[i], Rect2i(Vector2i.ZERO, c), Vector2i(c.x * (i % 7), c.y * (i / 7)))
	out.save_png(OS.get_cmdline_user_args()[0])
	if clip != &"marche":
		get_tree().quit()
		return
	# glissement du pied au sol : vitesse arrière du pied d'appui, à cadence 1
	k.rotation = Vector3.ZERO
	for sw: float in [0.0, 1.0]:
		w.swagger = sw
		var back: Array = []
		var last := {}
		var feet := {}
		var read := func() -> void:
			for b: String in ["piedD", "piedG"]: feet[b] = s.get_bone_global_pose(s.find_bone(b)).origin
		f.modification_processed.connect(read)
		for i in 60:
			k._anim.seek(i / 60.0 * 1.133, true)
			w.phase = i / 60.0
			await get_tree().process_frame
			await get_tree().process_frame
			var low := ""
			var y := 9.0
			for b: String in ["piedD", "piedG"]:
				var p := (feet[b] as Vector3)
				if p.y < y:
					y = p.y
					low = b
			for b: String in ["piedD", "piedG"]:
				var p := (feet[b] as Vector3)
				if b == low and last.has(b): back.append((last[b] - p.z) / (1.133 / 60.0))
				last[b] = p.z
		back.sort()
		f.modification_processed.disconnect(read)
		print("MARCHE ", sw, " vitesse du pied d'appui ", back[back.size() / 2])
	get_tree().quit()
