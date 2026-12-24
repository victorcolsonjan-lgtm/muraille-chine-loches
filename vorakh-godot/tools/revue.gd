extends Node3D
## Photo de la revue. -- fichier.png [ebauche]


func _ready() -> void:
	MaterialLibrary.unpacked = true
	var a := OS.get_cmdline_user_args()
	var s := (load("res://scenes/%s.tscn" % ("Assemblee" if a.has("assemblee") else "Personnages")) as PackedScene).instantiate()
	if not a.has("assemblee"):
		s.set("sculpted", a.size() < 2)
	add_child(s)
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
