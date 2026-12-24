extends Node3D
## Banc photo des créatures. -- fichier.png nom,nom,...  [azimut] [geste] [temps]


func _ready() -> void:
	MaterialLibrary.unpacked = true
	var a := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	var e := Environment.new()
	InteriorBase.configure_environment(e, { "sky": Color(0.05, 0.055, 0.065), "ambient": Color(0.55, 0.6, 0.72), "ambient_energy": 0.55, "fog": Color(0.1, 0.12, 0.15), "fog_density": 0.002, "exposure": 1.25 })
	env.environment = e
	add_child(env)
	for q: Array in [[Vector3(-38, 35, 0), 1.0, Color(1, 0.94, 0.86)], [Vector3(-20, 200, 0), 1.3, Color(0.6, 0.75, 1.0)]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = q[0]
		l.light_energy = q[1]
		l.light_color = q[2]
		l.shadow_enabled = q[1] < 1.05
		add_child(l)
	var b := InteriorBuilder.new(4)
	add_child(b)
	b.floor_rect(-9, 9, -4, 4, 0.0, "dark", 0.9)
	b.finish()
	var names := a[1].split(",")
	for i in names.size():
		var being: Being = MercenaryBody.new() if ResourceLoader.exists("res://models/mercs/%s.glb" % names[i]) else Being.new()
		being.kind = names[i]
		being.position = Vector3((i - (names.size() - 1) / 2.0) * (1.35 if names.size() > 3 else 1.1), 0.1, 0)
		being.rotation.y = deg_to_rad(float(a[2]) if a.size() > 2 else 0.0)
		add_child(being)
		if a.size() > 3:
			if being is MercenaryBody:
				(being as MercenaryBody).strike_clip = [&"leger1", &"lourd", &"vise", &"leger3", &"leger2", &"lance"][i % 6]
			being.gesture(a[3])
	var cam := Camera3D.new()
	cam.fov = 30
	add_child(cam)
	cam.position = Vector3(0, 1.35, (2.6 + names.size() * 0.80) if names.size() > 3 else 4.0)
	cam.look_at(Vector3(0, 1.12, 0))
	for i in 12 + int(float(a[4]) * 60 if a.size() > 4 else 0.0):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
