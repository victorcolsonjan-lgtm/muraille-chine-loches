extends Node3D
## Planche des gestes de Vaelen. -- fichier.png clip début fin nombre


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.3, 0.33, 0.38)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 1.2
	add_child(env)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-40, 30, 0)
	add_child(l)
	var row := 0
	for q in a.slice(1):
		var v := q.split(",")
		var n := int(v[3])
		for i in n:
			var k := Knight.new()
			add_child(k)
			k.position = Vector3((i - (n - 1) / 2.0) * 1.7, -row * 2.5, 0)
			k.rotation.y = 0.7
			k.set_process(false)
			k._sword.visible = true
			k._anim.play(v[0])
			k._anim.seek(lerpf(float(v[1]), float(v[2]), float(i) / (n - 1)), true)
			k._anim.pause()
		row += 1
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = row * 2.5 + 0.3
	cam.position = Vector3(0, 1.1 - (row - 1) * 1.25, 12)
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
