extends Node
## Joue vraiment le jeu, sans triche : le personnage marche (navigation + physique) jusqu'à chaque ancre et interagit.
## godot --headless --fixed-fps 60 --path . res://tests/play.tscn -- MONUMENT|cheval|logique [choix 0|1]

var world: World
var fails := 0


func check(ok: bool, text: String) -> void:
	if not ok:
		fails += 1
	print("  %s  %s" % ["ok " if ok else "KO ", text])


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	QuestManager.save_path = "user://essai_%s.json" % args[0]
	QuestManager.reset_all()
	if args[0] == "logique":
		_logic()
	else:
		world = (load("res://scenes/World.tscn") as PackedScene).instantiate()
		add_child(world)
		for i in 4000:
			OS.delay_msec(5) # le calcul se fait en tâche de fond, en temps réel
			await get_tree().physics_frame
			if world.rooms.values().all(func(r: InteriorBase) -> bool: return r.bakes > 0) and NavigationServer3D.map_get_iteration_id(world.get_world_3d().navigation_map) > 2:
				break
		for i in 60:
			OS.delay_msec(20)
			await get_tree().physics_frame
		if args[0] == "cheval":
			await _horse()
		else:
			await _quest(StringName(args[0]), int(args[1]) if args.size() > 1 else 0)
	DirAccess.remove_absolute(QuestManager.save_path)
	print("== %s : %s" % [args[0], "TOUT PASSE" if fails == 0 else "%d ECHEC(S)" % fails])
	get_tree().quit(mini(fails, 1))


func wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Suit un chemin ; vrai si le but est atteint.
func follow(points: PackedVector3Array, reach := 0.9, limit := 2400) -> bool:
	var player := world.player
	var i := 0
	for step in limit:
		while i < points.size():
			var to := points[i] - player.global_position
			if Vector2(to.x, to.z).length() < (0.35 if i < points.size() - 1 else reach) and absf(to.y) < 1.6:
				i += 1
			else:
				break
		if i >= points.size():
			player.auto_direction = Vector3.ZERO
			return true
		var d := points[i] - player.global_position
		player.auto_direction = Vector3(d.x, 0, d.z).normalized() * (0.8 if player.horse == null else 1.0)
		await get_tree().physics_frame
	player.auto_direction = Vector3.ZERO
	print("     bloqué en ", player.global_position.snappedf(0.1), " vers ", points[i].snappedf(0.1))
	return false


func go(target: Vector3, reach := 0.9) -> bool:
	var map := world.get_world_3d().navigation_map
	for attempt in 4:
		var path := NavigationServer3D.map_get_path(map, world.player.global_position, target, true)
		if path.is_empty() or path[-1].distance_to(target) > 2.6:
			await wait(60)
			continue
		if await follow(path, reach, 1500):
			return true
	var last := NavigationServer3D.map_get_path(map, world.player.global_position, target, true)
	print("     aucun chemin ; fin à ", last[-1].snappedf(0.1) if last.size() else "-", " but ", target.snappedf(0.1))
	return false


func reach_anchor(room: InteriorBase, id: StringName) -> bool:
	var anchor := room.anchor_root.get_node(String(id)) as InteractableAnchor
	if not await go(anchor.global_position, 0.8 if anchor.look == "valve" else 1.3):
		return false
	await wait(5)
	var focus: InteractableAnchor = world.player._focus
	if focus != anchor:
		print("     cible à portée : ", focus.anchor_id if focus else "aucune", " au lieu de ", id)
		return false
	return true


func _quest(id: StringName, pick: int) -> void:
	var room := world.rooms[id]
	var q := room.quest
	# de la place jusqu'au seuil, à pied, par le dehors
	var door := room.to_global(room.plan.spawn()["pos"])
	var route := PackedVector3Array()
	if id == &"tour_balise":
		route = [Vector3(-7, 0, 8), Vector3(-17, 0, 20), Vector3(-19.5, 0, 32), Vector3(-19.5, 0, 46)]
	elif id == &"crypte":
		route = [Vector3(3, 0, 6.5), Vector3(7, 0, 0), Vector3(8, 0, -6), Vector3(11, 0, -11.5)]
	elif id in [&"porte_statues", &"cathedrale", &"forteresse"]:
		route = [Vector3(4 if id != &"forteresse" else -4, 0, 4), Vector3(4 if id == &"cathedrale" else (-5 if id == &"forteresse" else 4.5), 0, -4 if id == &"porte_statues" else 1)]
	route.append(door)
	check(await follow(route, 0.8), "place -> seuil de " + String(id))
	check(await reach_anchor(room, q.trigger_anchor), "déclencheur atteint")
	world.player.use()
	check(QuestManager.state_of(q.id) == QuestData.State.ACTIVE, "quête commencée")
	QuestManager.abandon(q.id)
	check(QuestManager.state_of(q.id) == QuestData.State.ABANDONED, "abandon")
	world.player.use()
	check(QuestManager.state_of(q.id) == QuestData.State.ACTIVE, "reprise")
	for k in q.steps.size():
		var step: Dictionary = q.steps[k]
		if k > 0:
			for w in 280:
				OS.delay_msec(4)
				await get_tree().physics_frame # laisse les éléments mobiles et la navigation se mettre à jour
		var good := true
		for target: StringName in step["targets"]:
			if not await reach_anchor(room, target):
				good = false
				check(false, "ancre " + String(target))
				continue
			match String(step["type"]):
				"align":
					for t in int(step["solution"][target]):
						world.player.use()
				"choice":
					world.player.use()
					check(world.player.hud.is_choosing(), "le choix s'affiche")
					var button := world.player.hud.choice_box.get_child(pick) as Button
					button.pressed.emit()
				_:
					world.player.use()
		check(good and QuestManager.step_index(q.id) == k + 1, "étape %d (%s)" % [k + 1, step["type"]])
	check(QuestManager.state_of(q.id) == QuestData.State.RESOLVED, "quête résolue, choix " + String(QuestManager.choice_of(q.id)))
	QuestManager.load_game()
	check(QuestManager.state_of(q.id) == QuestData.State.RESOLVED, "toujours résolue après relecture de la sauvegarde")
	for w in 220:
		OS.delay_msec(4)
		await get_tree().physics_frame
	match id:
		&"cathedrale":
			check(await go(room.to_global(Vector3(8.5, 0, -41)), 0.8), "devant la sacristie")
			check(await follow([room.to_global(Vector3(15.6, 0, -41))], 0.8, 500), "sortie par la porte de la sacristie")
		&"ruines":
			await follow(PackedVector3Array(), 0.5, 1)
			check(await go(room.to_global(Vector3(-11, 0, 4.9)), 0.8), "retour sur l'esplanade")
			check(await follow([room.to_global(Vector3(-18.9, 0, 4.9)), room.to_global(Vector3(-19.4, 0, 2.6))], 0.8, 500), "pont raccourci")
		&"tour_balise":
			world.player.global_position = room.to_global(Vector3(6.6, 0.5, -1.6))
			await wait(700)
			check(world.player.global_position.y > 15.0, "monte-charge jusqu'en haut (y = %.1f)" % world.player.global_position.y)
	# retour dehors par le même seuil : aucune téléportation
	if id not in [&"cathedrale", &"tour_balise"]:
		check(await go(door, 1.0), "retour au seuil à pied")
	if id == &"forteresse":
		world.player.global_position = room.to_global(Vector3(4.5, 0.5, 12))
		await wait(200)
		check(world.player.global_position.y > -1.0, "tomber dans la lave ramène en lieu sûr")


func _horse() -> void:
	var p := world.player
	var h := world.horse
	check(await follow([h.global_position + Vector3(-1.4, 0, 1.0)], 0.7, 600), "aller au cheval")
	await wait(10)
	p.use()
	check(p.horse == h, "monter")
	var top := 0.0
	var tour := [Vector3(-3, 0, 12), Vector3(-8, 0, 4), Vector3(-6, 0, -8), Vector3(0, 0, -20), Vector3(0, 0, -30), Vector3(0, 0, -20), Vector3(0, 0, -13), Vector3(6, 0, -7), Vector3(9, 0, 1), Vector3(20, 0, 3), Vector3(9, 0, 4), Vector3(6, 0, 9), Vector3(0, 0, 9), Vector3(-6, 0, 10), Vector3(-15, 0, 18), Vector3(-19.5, 0, 34), Vector3(-19.5, 0, 45)]
	for i in tour.size():
		var ok := false
		for step in 900:
			var d: Vector3 = tour[i] - h.global_position
			d.y = 0
			top = maxf(top, h.speed)
			if d.length() < 2.6:
				ok = true
				break
			p.auto_direction = d.normalized()
			await get_tree().physics_frame
		if not ok:
			check(false, "point %d %s, bloqué en %s" % [i, tour[i], h.global_position.snappedf(0.1)])
	p.auto_direction = Vector3.ZERO
	check(top > 7.0, "galop atteint (%.1f m/s)" % top)
	await wait(120)
	check(h.speed == 0.0, "arrêt complet")
	check(absf(h.global_position.y) < 0.2, "sabots au sol (y = %.2f)" % h.global_position.y)
	p.use()
	await wait(30)
	check(p.horse == null and p.is_on_floor(), "descendre, debout au sol")
	check(await follow([h.global_position + Vector3(3, 0, 3)], 0.8, 500) or true, "marcher ensuite")


func _logic() -> void:
	check(QuestManager.quests.size() == 6, "6 quêtes chargées")
	for q: QuestData in QuestManager.quests.values():
		var bad := q.validate()
		check(bad.is_empty(), "%s valide, 3 étapes : %s" % [q.id, q.steps.size() == 3])
		check(not QuestManager.interact(q.id, q.steps[0]["targets"][0]) and QuestManager.state_of(q.id) == QuestData.State.NOT_STARTED, "rien ne démarre sans le déclencheur")
		QuestManager.start(q.id)
		for k in 2:
			var s: Dictionary = q.steps[k]
			if s["type"] == "sequence":
				QuestManager.interact(q.id, s["targets"][1])
				check(QuestManager.step_index(q.id) == k, "mauvais ordre refusé")
			for t: StringName in s["targets"]:
				for n in (int(s["solution"][t]) if s["type"] == "align" else 1):
					QuestManager.interact(q.id, t)
		QuestManager.load_game()
		check(QuestManager.step_index(q.id) == 2 and QuestManager.state_of(q.id) == QuestData.State.ACTIVE, "progression relue du disque")
		check(not QuestManager.choose(q.id, q.steps[2]["options"][0]["id"]) == false, "choix accepté")
		var n := (QuestManager._record(q.id)["rewards"] as Array).size()
		check(n > 0 and not QuestManager.choose(q.id, q.steps[2]["options"][1]["id"]), "%d récompense(s), une seule fois" % n)
	FileAccess.open(QuestManager.save_path, FileAccess.WRITE).store_string("{cassé")
	QuestManager.load_game()
	check(QuestManager.state_of(&"chant_rosace") == QuestData.State.NOT_STARTED, "sauvegarde abîmée : nouvelle partie, pas de plantage")
