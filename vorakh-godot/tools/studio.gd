extends Node3D
## Banc photo du cheval et du cavalier. -- fichier.png anim temps azimut distance [cavalier|debout]


func man_wanted(mode: String) -> bool:
	return mode != ""


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.13, 0.155, 0.19)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.85)
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.25
	e.ssao_enabled = true
	env.environment = e
	add_child(env)
	for q: Array in [[Vector3(-40, 60, 0), 1.7, Color(1, 0.94, 0.86)], [Vector3(-25, -140, 0), 0.9, Color(0.8, 0.88, 1.0)]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = q[0]
		l.light_energy = q[1]
		l.light_color = q[2]
		l.shadow_enabled = q[1] > 2.0
		add_child(l)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	floor_mesh.mesh = plane
	floor_mesh.material_override = InteriorBuilder.plain_material(Color(0.12, 0.1, 0.08))
	add_child(floor_mesh)
	var horse := (load("res://models/cheval.glb") as PackedScene).instantiate()
	add_child(horse)
	Horse.dress(horse)
	var ap := horse.find_child("AnimationPlayer") as AnimationPlayer
	ap.play(a[1])
	ap.seek(float(a[2]), true)
	ap.pause()
	var mode := a[5] if a.size() > 5 else ""
	(horse.find_child("Selle") as Node3D).visible = mode == "cavalier"
	if man_wanted(mode):
		var man := Knight.new()
		if mode == "cavalier":
			var at := BoneAttachment3D.new()
			horse.find_child("Skeleton3D").add_child(at)
			at.bone_name = "dos"
			at.add_child(man)
			man.position = Vector3(0, -0.73, 0.06)
			man.play(&"selle")
			man.match_speed(1.0 if a[1] == "galop" else 0.2)
		else:
			add_child(man)
			man.position = Vector3(1.2, 0, 1.0)
			man.play(&"repos")
	var cam := Camera3D.new()
	cam.fov = 32
	add_child(cam)
	var az := deg_to_rad(float(a[3]))
	var d := float(a[4])
	var target := Vector3(0, 1.1 if mode == "" else 1.3, 0.2)
	if d < 3.0:
		target = Vector3(0, 1.85, 1.15)
	cam.position = target + Vector3(sin(az), 0.22, cos(az)) * d
	cam.look_at(target)
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
