extends Node3D
## Photo de la planche des jambes. -- fichier.png [instant après le contact]   (lancer avec --fixed-fps 60)


func _ready() -> void:
	MaterialLibrary.unpacked = true
	var a := OS.get_cmdline_user_args()
	var s := (load("res://scenes/PlancheJambes.tscn") as PackedScene).instantiate()
	add_child(s)
	var views: Array = [get_viewport()] + s.find_children("*", "SubViewport", true, false)
	for v: Viewport in views:
		v.disable_3d = true # on ne dessine que l'instant photographié
	var until := float(a[1]) if a.size() > 1 else 0.19
	while s.clock < until:
		await get_tree().process_frame
	for v: Viewport in views:
		v.disable_3d = false
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
