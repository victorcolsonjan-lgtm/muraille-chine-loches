class_name TestZone
extends Node3D
## Zone d'essai du déplacement et du combat : pentes, marches, murets, piliers, adversaires de toutes tailles.
## Se lance seule (res://scenes/TestZone.tscn), au clavier, à la manette ou au doigt. 1 à 5 font venir des adversaires, 0 les renvoie.

const PACKS := {
	1: ["Un spectre", [["neige", 1.0]]], 2: ["Trois spectres", [["neige", 1.0], ["banshee", 1.0], ["mineur", 1.0]]],
	3: ["Un colosse de 4,3 m", [["revenant", 2.4]]], 4: ["Colosse et deux spectres", [["revenant", 2.4], ["neige", 1.0], ["banshee", 1.0]]], 5: ["Mannequin immobile", [["mineur", 1.0]]],
}

var player: Player
var _panel := Label.new()


func _ready() -> void:
	# une partie à part : rien ici ne touche à la sauvegarde
	if get_parent() == get_tree().root:
		QuestManager.save_path = "user://zone_quetes.json"
		Campaign.checkpoint_path = "user://zone_reprise.json"
		Campaign.combat_path = "user://zone_combat.json"
		MercenaryManager.save_path = "user://zone_prime.json"
		MissionManager.save_path = "user://zone_missions.json"
		FortManager.save_path = "user://zone_forts.json"
		Campaign.new_game()
	MercenaryManager.enabled = false
	FortManager.enabled = false
	MissionManager.enabled = false
	_light()
	var stone := _mat(Color(0.30, 0.31, 0.34))
	var warm := _mat(Color(0.42, 0.34, 0.26))
	_block(Vector3(0, -0.5, 0), Vector3(90, 1, 90), _grid())
	# pentes de 15, 25 et 35 degrés, avec palier
	for i in 3:
		var a := deg_to_rad([15.0, 25.0, 35.0][i])
		var x := -18.0 + i * 5.0
		var run := 7.0
		var up := run * tan(a)
		_block(Vector3(x, up / 2.0 - 0.25 * cos(a), -16.0 - run / 2.0 + 0.25 * sin(a) * -1.0), Vector3(4, 0.5, run / cos(a) + 0.1), stone, a)
		_block(Vector3(x, up / 2.0, -16.0 - run - 2.0), Vector3(4, up, 4), stone)
		_sign("%d°" % [15, 25, 35][i], Vector3(x, 1.9, -15.4))
	# marches de 20 et 30 cm, murets de 0,5, 0,7, 1,5 et 3 m
	for i in 6:
		_block(Vector3(4, 0.1 + i * 0.1, -17.0 - i * 0.6), Vector3(4, 0.2 + i * 0.2, 0.6), stone)
	_block(Vector3(4, 0.6, -22.5), Vector3(4, 1.2, 4.4), stone)
	for i in 4:
		var h: float = [0.5, 0.7, 1.5, 3.0][i]
		_block(Vector3(10.0 + i * 4.5, h / 2.0, -17), Vector3(3.6, h, 1.4), warm)
		_sign("%.1f m" % h, Vector3(10.0 + i * 4.5, h + 0.5, -16.2))
	# gravats sous les pieds
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 40:
		_block(Vector3(rng.randf_range(-24, -14), rng.randf_range(-0.05, 0.02), rng.randf_range(6, 16)), Vector3(rng.randf_range(0.5, 1.3), rng.randf_range(0.14, 0.3), rng.randf_range(0.5, 1.3)), warm, 0.0, rng.randf() * TAU)
	_sign("gravats", Vector3(-19, 1.6, 5.4))
	# paroi à grimper, 5 m, dos aux pentes ; couloir de 2,4 m
	_block(Vector3(-32, 2.5, -8), Vector3(6, 5, 4), stone)
	_sign("escalade", Vector3(-32, 5.6, -6))
	var relief := InteriorBuilder.new()
	relief.biome = &"ruines"
	var route := ClimbRoute.new()
	route.furnish(relief, Vector3(-32, 0, -5.55), PI, 5.0)
	add_child(relief)
	relief.finish()
	add_child(route)
	for x: float in [-36.7, -33.3]:
		_block(Vector3(x, 2, 12), Vector3(1, 4, 14), stone)
	_sign("couloir", Vector3(-35, 4.4, 5))
	# piliers : la caméra ne passe pas au travers
	for i in 6:
		_block(Vector3(16 + (i % 3) * 4.0, 2.5, 6 + (i / 3) * 4.0), Vector3(1.1, 5, 1.1), stone)
	_block(Vector3(0, 1.5, 45), Vector3(90, 3, 1), stone)
	_block(Vector3(0, 1.5, -45), Vector3(90, 3, 1), stone)
	_block(Vector3(45, 1.5, 0), Vector3(1, 3, 90), stone)
	_block(Vector3(-45, 1.5, 0), Vector3(1, 3, 90), stone)
	player = (load("res://scenes/Player.tscn") as PackedScene).instantiate()
	add_child(player)
	player.global_position = Vector3(0, 0.1, 4)
	player.checkpoint = Vector3(0, 0, 4)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_panel.position = Vector2(28, 250)
	_panel.add_theme_font_size_override(&"font_size", 15)
	_panel.add_theme_constant_override(&"outline_size", 5)
	_panel.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.8))
	layer.add_child(_panel)
	if DisplayServer.is_touchscreen_available():
		var row := HBoxContainer.new()
		row.position = Vector2(28, 390)
		for n in [1, 2, 3, 4, 5, 0]:
			var b := Button.new()
			b.text = str(n)
			b.custom_minimum_size = Vector2(58, 52)
			b.pressed.connect(summon.bind(n))
			row.add_child(b)
		layer.add_child(row)


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k and k.pressed and not k.echo and k.keycode >= KEY_0 and k.keycode <= KEY_5:
		summon(k.keycode - KEY_0)


func foes() -> Array[Ghost]:
	var out: Array[Ghost] = []
	for g in get_children():
		if g is Ghost and not g.is_queued_for_deletion():
			out.append(g)
	return out


## Fait venir un groupe devant Vaelen ; 0 renvoie tout le monde.
func summon(n: int) -> Array[Ghost]:
	for g in foes():
		remove_child(g)
		g.queue_free()
	var out: Array[Ghost] = []
	if not PACKS.has(n):
		return out
	var list: Array = PACKS[n][1]
	for i in list.size():
		var at := player.global_position + player.aim_direction().rotated(Vector3.UP, (i - (list.size() - 1) / 2.0) * 0.7) * (6.0 + float(list[i][1]))
		at = at.clamp(Vector3(-40, 0, -40), Vector3(40, 0, 40))
		at.y = 0.05
		out.append(place(list[i][0], at, list[i][1], n != 5))
	return out


func place(kind: String, at: Vector3, stature := 1.0, thinks := true) -> Ghost:
	var g := Ghost.new()
	g.kind = kind
	g.stature = stature
	g.route = [at, at + Vector3(2, 0, 0)] as Array[Vector3]
	add_child(g)
	var to := player.global_position - at
	g.rotation.y = atan2(to.x, to.z)
	if not thinks:
		g._enter(Ghost.Mood.CIRCLE)
		g._cooldown = 1e9
		g.rooted = true
	return g


func _process(_delta: float) -> void:
	var c := player.combat
	_panel.text = "Allure : %s   %.1f m/s\nCombat : %s   enchaînement %d%s\nEsquive : %s%s\nCible : %s\n%d images/s   profil %s" % [
		MovementComponent.Gait.keys()[player.mover.gait], player.velocity.slide(Vector3.UP).length(),
		ACCombatController.State.keys()[c.state], c._combo, "   (%s)" % c.move if c.move != "" else "",
		DodgeComponent.Kind.keys()[c.dodger.kind], "   CONTRE" if c.dodger.counter_left > 0.0 else "",
		"%s %.1f m" % [c.lock_on.target.kind, c.to_target().length()] if c.lock_on.on() else "libre", Engine.get_frames_per_second(), MobileGraphicsManager.NAMES[MobileGraphicsManager.tier]]


func _light() -> void:
	var w := WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_COLOR
	w.environment.background_color = Color(0.13, 0.15, 0.2)
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	w.environment.ambient_light_color = Color(0.6, 0.68, 0.85)
	w.environment.ambient_light_energy = 0.45
	w.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(w)
	MobileGraphicsManager.tune(w.environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.light_color = Color(1.0, 0.9, 0.76)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	add_child(sun)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m


## Sol quadrillé au mètre : on lit les distances d'un coup d'œil.
func _grid() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial; varying vec3 w; void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; } void fragment(){ vec2 f=abs(fract(w.xz-0.5)-0.5)/fwidth(w.xz); float l=1.0-min(min(f.x,f.y),1.0); vec2 g=abs(fract(w.xz/5.0-0.5)-0.5)/fwidth(w.xz/5.0); float b=1.0-min(min(g.x,g.y),1.0); ALBEDO=mix(vec3(0.17,0.18,0.2),vec3(0.34,0.36,0.4),max(l*0.4,b)); ROUGHNESS=0.95; }"
	return m


func _block(at: Vector3, size: Vector3, mat: Material, pitch := 0.0, yaw := 0.0) -> void:
	var body := StaticBody3D.new()
	var form := CollisionShape3D.new()
	form.shape = BoxShape3D.new()
	(form.shape as BoxShape3D).size = size
	body.add_child(form)
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	(mesh.mesh as BoxMesh).size = size
	mesh.material_override = mat
	body.add_child(mesh)
	body.position = at
	body.rotation = Vector3(pitch, yaw, 0)
	add_child(body)


func _sign(text: String, at: Vector3) -> void:
	var l := Label3D.new()
	l.text = text
	l.position = at
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.pixel_size = 0.008
	add_child(l)
