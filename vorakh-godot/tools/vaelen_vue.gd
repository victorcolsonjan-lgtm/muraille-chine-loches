extends Node3D
## Vue rapprochée de Vaelen. -- fichier.png clip instant cap camx camy camz lookx looky lookz fov


func _ready() -> void:
	MaterialLibrary.unpacked = true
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
	var k := Knight.new()
	add_child(k)
	k._anim.play(a[1])
	k._anim.seek(float(a[2]), true)
	k._anim.pause()
	k.rotation.y = float(a[3])
	k.set_process(false)
	k._sword.visible = a[1] == "atterrit"
	if k._sword.visible:
		k._sword.transform = Knight._held(Knight.FLAT_GRIP)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = float(a[10])
	cam.look_at_from_position(Vector3(float(a[4]), float(a[5]), float(a[6])), Vector3(float(a[7]), float(a[8]), float(a[9])))
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
