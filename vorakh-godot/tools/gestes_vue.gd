extends Node3D
## Planche de gestes de Vaelen : une image par « clip:instant[:deux] ». -- dossier nom colonnes cap clip:t clip:t ...


func _ready() -> void:
	MaterialLibrary.unpacked = true
	var a := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.2, 0.22, 0.26)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.78, 0.9)
	env.environment.ambient_light_energy = 1.1
	add_child(env)
	for q: Array in [[Vector3(-35, 40, 0), 2.4], [Vector3(-20, 200, 0), 1.6]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = q[0]
		l.light_energy = q[1]
		add_child(l)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	(floor_.mesh as PlaneMesh).size = Vector2(8, 8)
	add_child(floor_)
	var k := Knight.new()
	add_child(k)
	k.set_process(false)
	k.rotation.y = float(a[3])
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 38
	cam.look_at_from_position(Vector3(0, 1.3, 4.6), Vector3(0, 0.95, 0))
	var cols := int(a[2])
	var shots: Array[Image] = []
	for q in a.slice(4):
		var w := q.split(":")
		k.two_hands = w[0].ends_with("2") or w.size() > 2
		k._anim.play(w[0], 0.0)
		k._anim.seek(float(w[1]), true)
		k._anim.pause()
		k._drawn = 5.0
		for i in 12:
			k._hold_sword(0.2)
		k.hold.plant = false
		k.hold.reset_feet()
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		shots.append(get_viewport().get_texture().get_image())
	var s := shots[0].get_size()
	var out := Image.create_empty(s.x * mini(cols, shots.size()), s.y * ceili(shots.size() / float(cols)), false, shots[0].get_format())
	for i in shots.size():
		out.blit_rect(shots[i], Rect2i(Vector2i.ZERO, s), Vector2i(i % cols * s.x, i / cols * s.y))
	out.save_jpg("%s/%s.jpg" % [a[0], a[1]], 0.88)
	get_tree().quit()
