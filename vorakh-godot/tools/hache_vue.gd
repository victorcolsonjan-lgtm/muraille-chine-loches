extends Node3D
## La hache seule, comme sur sa planche. -- dossier nom


func _ready() -> void:
	MaterialLibrary.unpacked = true
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var a := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.07, 0.09, 0.11)
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	(sky.sky_material as ProceduralSkyMaterial).sky_top_color = Color(0.75, 0.8, 0.9)
	(sky.sky_material as ProceduralSkyMaterial).ground_bottom_color = Color(0.1, 0.1, 0.12)
	env.environment.sky = sky
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(env)
	for q: Array in [[Vector3(-35, 35, 0), 1.8], [Vector3(-15, -60, 0), 0.7]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = q[0]
		l.light_energy = q[1]
		add_child(l)
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.8
	cam.look_at_from_position(Vector3(0, 0.075, 2), Vector3(0, 0.075, 0))
	# face, tranche, dos, trois quarts, puis LOD1 et LOD2
	for i in 6:
		var axe := WarAxe.new()
		add_child(axe)
		var turn: float = [0.0, 90.0, 180.0, 28.0, 0.0, 0.0][i]
		axe.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(turn)) * Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 1, 0)), Vector3(-0.56 + i * 0.235, 0, 0))
		for l in 3:
			var m := axe.get_child(l) as MeshInstance3D
			m.visible = l == maxi(0, i - 3)
			m.visibility_range_begin = 0.0
			m.visibility_range_end = 0.0
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], a[1]])
	get_tree().quit()
