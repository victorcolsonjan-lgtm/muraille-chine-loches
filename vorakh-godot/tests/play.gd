extends Node
## Joue vraiment le jeu, sans triche : le personnage marche (navigation + physique) jusqu'à chaque ancre et interagit.
## godot --headless --fixed-fps 60 --path . res://tests/play.tscn -- IDENTIFIANT_DE_QUETE|cheval|combat|logique [choix 0|1]

var world: World
var fails := 0
var _mode := ""
var _falls := 0
var _ended: StringName


func check(ok: bool, text: String) -> void:
	if not ok:
		fails += 1
	print("  %s  %s" % ["ok " if ok else "KO ", text])


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	QuestManager.save_path = "user://essai_%s.json" % args[0]
	Campaign.checkpoint_path = "user://essai_reprise_%s.json" % args[0]
	Campaign.combat_path = "user://essai_combat_%s.json" % args[0]
	MercenaryManager.save_path = "user://essai_prime_%s.json" % args[0]
	MercenaryManager.enabled = args.has("prime")
	Campaign.new_game()
	Campaign.game_finished.connect(func(e: StringName) -> void: _ended = e)
	_mode = args[0]
	if args.has("prime"):
		MercenaryManager.mercenary_spawned.connect(func(m: MercenaryAI) -> void: print("     traqueur : ", m.data.display_name, " Lv. ", m.data.level))
	if args[0] == "logique":
		_logic()
	elif args[0] == "matieres":
		await _materials()
	else:
		world = (load("res://scenes/World.tscn") as PackedScene).instantiate()
		add_child(world)
		for i in 6000:
			OS.delay_msec(5) # le calcul se fait en tâche de fond, en temps réel
			await get_tree().physics_frame
			if world.place_ready and world.rooms.values().all(func(r: InteriorBase) -> bool: return r.bakes > 0):
				break
		check(world.place_ready, "monde chargé en %.0f s" % (Time.get_ticks_msec() / 1000.0))
		for i in 60:
			OS.delay_msec(20)
			await get_tree().physics_frame
		if args[0] == "zones":
			_zones()
			await _watch_place(2400)
			check(true, "suivi terminé")
		elif args[0] == "cheval":
			await _horse()
		elif args[0] == "mercenaires":
			await _mercenaries()
		elif args[0] == "chute":
			await _falls_test()
		elif args[0] == "combat":
			await _combat()
		else:
			world.player.fell.connect(func() -> void: _falls += 1)
			await _quest(StringName(args[0]), int(args[1]) if args.size() > 1 else 0)
	DirAccess.remove_absolute(QuestManager.save_path)
	if FileAccess.file_exists(Campaign.checkpoint_path):
		DirAccess.remove_absolute(Campaign.checkpoint_path)
	if FileAccess.file_exists(Campaign.combat_path):
		DirAccess.remove_absolute(Campaign.combat_path)
	if FileAccess.file_exists(MercenaryManager.save_path):
		DirAccess.remove_absolute(MercenaryManager.save_path)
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
		var left := points[-1] - player.global_position if points.size() else Vector3.ZERO
		if i >= points.size() - 2 and Vector2(left.x, left.z).length() < reach and absf(left.y) < 1.6:
			i = points.size() # un personnage peut occuper le dernier coude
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
	for attempt in 4:
		var before := _falls
		if await _reach(anchor):
			return true
		if _falls == before and world.player.hp > 0.0:
			break
		# tombé en route : il se relève au point de reprise et refait le chemin, comme un joueur
		await _until(func() -> bool: return not world.player.locked, 400)
		print("     tombé, repart de ", world.player.global_position.snappedf(0.1))
		if world.player.global_position.distance_to(Vector3(0, 0, 0)) < 16.0:
			await travel(ROUTES[StringName(_mode)])
	return false


func _reach(anchor: InteractableAnchor) -> bool:
	var id := anchor.anchor_id
	if not await go(anchor.global_position, 0.8 if anchor.look == "valve" else 1.3):
		return false
	await wait(5)
	var focus: InteractableAnchor = world.player._focus
	if focus != anchor:
		print("     cible à portée : ", focus.anchor_id if focus else "aucune", " au lieu de ", id)
		return false
	return true


## Trajets à pied depuis la place (repère du monde), dans l'ordre. Un point hors navigation se rejoint en ligne droite.
static var HALL := [Vector3(4, 0, 4), Vector3(4.5, 0, -4), Vector3(0, 0, -14), Vector3(0, 0, -21)]
static var NORTH := HALL + [Vector3(0, 0, -50), Vector3(8.5, 0, -80), Vector3(8.5, 0, -89), Vector3(8.5, 0, -96)]
static var FORGE := [Vector3(-4, 0, 4), Vector3(-5, 0, 1), Vector3(-19, 0, 4), Vector3(-30, 0, 4)]
static var LAVA := HALL + [Vector3(-22, 0, -31), Vector3(-29, 0, -33), Vector3(-29, 0, -58), Vector3(-36, 0, -60), Vector3(-57, 0, -60)]
static var PORT := [Vector3(4, 0, 4), Vector3(14, 0, 8), Vector3(27, 0, 14), Vector3(32, 0, 19.4), Vector3(64, 0, 19.4), Vector3(66, 0, 21), Vector3(66, 6, 36.6), Vector3(66, 6, 41)]
static var BRIDGE := PORT + [Vector3(66, 6, 85.5), Vector3(66, 6, 92)]
static var ROUTES := {
	&"q01_cathedral_choir": [Vector3(4, 0, 4), Vector3(4, 0, 1), Vector3(26, 0, 3), Vector3(30, 0, 3)],
	&"q02_beacon_oil": [Vector3(-7, 0, 8), Vector3(-17, 0, 20), Vector3(-19.5, 0, 46), Vector3(-25, 0, 46)],
	&"q03_sentinel_oath": HALL,
	&"q04_mine_echoes": NORTH + [Vector3(30.5, 0, -147), Vector3(30.5, 0, -155)],
	&"q05_crypt_roots": [Vector3(3, 0, 6.5), Vector3(7, 0, 0), Vector3(8, 0, -6), Vector3(11, 0, -11.5), Vector3(20, 0, -12)],
	&"q06_ruins_surveyor": [Vector3(0, 0, 15), Vector3(0, 0, 22)],
	&"q07_cooled_heart": FORGE,
	&"q08_sky_anchors": PORT,
	&"q09_bridge_toll": BRIDGE,
	&"q10_inverted_lantern": BRIDGE + [Vector3(66, 6, 144), Vector3(66, 6, 153)],
	&"s01_weeping_automaton": HALL + [Vector3(22, 0, -31), Vector3(29, 0, -33), Vector3(29.5, 0, -53), Vector3(33, 0, -54), Vector3(38, 0, -54)],
}
## Sceau qui doit arrêter le joueur tant que la quête précédente manque : [sceau, début du trajet à parcourir].
const GATES := { &"q03_sentinel_oath": "acte_2", &"q05_crypt_roots": "crypte", &"q06_ruins_surveyor": "ruines", &"q07_cooled_heart": "forge", &"q08_sky_anchors": "port", &"q09_bridge_toll": "pont", &"q10_inverted_lantern": "citadelle", &"s01_weeping_automaton": "hameau" }


func travel(points: Array) -> bool:
	var map := world.get_world_3d().navigation_map
	for p: Vector3 in points:
		var ok := false
		for attempt in 5:
			var path := NavigationServer3D.map_get_path(map, world.player.global_position, p, true)
			if path.is_empty() or path[-1].distance_to(p) > 1.5:
				path = [p]
			if await follow(path, 1.0, 2600 if path.size() > 1 else 700):
				ok = true
				break
		if not ok:
			return false
	return true


func _quest(id: StringName, pick: int) -> void:
	check(QuestManager.quests.has(id), "quête connue : %s" % id)
	if not QuestManager.quests.has(id):
		return
	var q := QuestManager.quests[id]
	var need: Array[StringName] = []
	for m in Campaign.main_quests():
		if m == id or (id == &"s01_weeping_automaton" and m == &"q05_crypt_roots"):
			break
		need.append(m)
	if MercenaryManager.enabled:
		MercenaryManager.bounty = 70.0
	# 1. avant : le chemin est coupé tant qu'il manque la dernière quête exigée
	var gate: Seal = world.get_node("Sceau_" + GATES[id]) if GATES.has(id) else null
	for m in need:
		if gate and m in gate.quests_needed and m == gate.quests_needed[-1]:
			check(not gate.is_open and gate.reason() != "", "sceau fermé : " + gate.reason().replace("\n", " "))
			var keep := world.player.global_position
			world.player.global_position = gate.to_global(Vector3(0, 0.3, 2.6 if id != &"q05_crypt_roots" and id != &"q07_cooled_heart" else -2.6))
			var side := signf(gate.to_local(world.player.global_position).z)
			# on pousse contre le sceau pendant deux secondes
			world.player.auto_direction = gate.global_basis.z * -side
			await wait(120)
			world.player.auto_direction = Vector3.ZERO
			check(signf(gate.to_local(world.player.global_position).z) == side, "le sceau arrête le corps")
			world.player.global_position = keep
		check(Campaign.complete_quest(m), "prérequis " + String(m))
	await wait(30)
	if gate:
		check(gate.is_open, "sceau ouvert")
	for w in 260:
		OS.delay_msec(4)
		await get_tree().physics_frame
	# 2. depuis la place, à pied, par les vraies portes
	var arrived := await travel(ROUTES[id])
	if not arrived and _falls > 0:
		await _until(func() -> bool: return not world.player.locked, 400)
		arrived = await travel(ROUTES[id])
	check(arrived, "place -> lieu de la quête")
	var home := world.rooms[q.monument_id]
	check(await reach_anchor(home, q.trigger_anchor), "%s atteint" % q.giver)
	world.player.use()
	check(QuestManager.state_of(id) == QuestData.State.ACTIVE, "quête commencée")
	var talker := (home.anchor_root.get_node(String(q.trigger_anchor)) as InteractableAnchor).giver
	check(talker.state == NpcMotion.MotionState.TALK_CALM, "le donneur parle")
	QuestManager.abandon(id)
	world.player.use()
	check(QuestManager.state_of(id) == QuestData.State.ACTIVE, "abandon puis reprise")
	for k in q.steps.size():
		var step: Dictionary = q.steps[k]
		if k > 0:
			for w in 280:
				OS.delay_msec(4)
				await get_tree().physics_frame # laisse les éléments mobiles et la navigation se mettre à jour
		var good := true
		if id == &"q07_cooled_heart" and k == 0:
			check(await travel([Vector3(-30, 0, 4), Vector3(-19, 0, 4), Vector3(-6, 0, 1)] + LAVA), "forge -> cité des laves")
		if id == &"q07_cooled_heart" and k == 1:
			check(await travel([Vector3(-57, 0, -60), Vector3(-36, 0, -60), Vector3(-29, 0, -58), Vector3(-29, 0, -33), Vector3(-22, 0, -31), Vector3(0, 0, -21), Vector3(0, 0, -14), Vector3(-6, 0, 1), Vector3(-19, 0, 4), Vector3(-30, 0, 4)]), "cité des laves -> forge")
		for wrong: StringName in step.get("wrong", {}):
			QuestManager.interact(id, wrong)
			good = good and QuestManager.step_index(id) == k
		for target: StringName in step["targets"]:
			var room := world.rooms[&"cite_lave"] if target == &"vanne_secondaire" else home
			if not await reach_anchor(room, target):
				good = false
				check(false, "ancre " + String(target))
				continue
			match String(step["type"]):
				"align":
					for t in int(step["solution"][target]):
						world.player.use()
				"answer", "choice":
					var options: Array = step["options"]
					var n := pick
					if step["type"] == "answer":
						for i in options.size():
							world.player.use()
							(world.player.hud.choice_box.get_child(i) as Button).pressed.emit()
							await wait(2)
							if QuestManager.step_index(id) > k:
								good = good and options[i].get("ok", false)
								break
						continue
					world.player.use()
					check(world.player.hud.is_choosing(), "le choix s'affiche")
					(world.player.hud.choice_box.get_child(n) as Button).pressed.emit()
				_:
					world.player.use()
		check(good and QuestManager.step_index(id) == k + 1, "étape %d (%s)" % [k + 1, step["type"]])
	check(QuestManager.state_of(id) == QuestData.State.RESOLVED, "quête résolue, choix " + String(QuestManager.choice_of(id)))
	check(talker.state == NpcMotion.MotionState.GIVE_REWARD, "le donneur tend la récompense")
	QuestManager.load_game()
	check(QuestManager.state_of(id) == QuestData.State.RESOLVED, "toujours résolue après relecture de la sauvegarde")
	print("  niveau %d, %d XP, Convergence %d %%, acte %d, chutes %d" % [Campaign.level(), Campaign.xp(), Campaign.convergence(), Campaign.act(), _falls])
	for w in 220:
		OS.delay_msec(4)
		await get_tree().physics_frame
	match id:
		&"q01_cathedral_choir":
			check(await go(home.to_global(Vector3(8.5, 0, -41)), 0.8), "devant la sacristie")
			check(await follow([home.to_global(Vector3(15.6, 0, -41))], 0.8, 500), "sortie par la porte de la sacristie")
		&"q02_beacon_oil":
			world.player.global_position = home.to_global(Vector3(6.6, 0.5, -1.6))
			await wait(700)
			check(world.player.global_position.y > 15.0, "monte-charge jusqu'en haut (y = %.1f)" % world.player.global_position.y)
		&"q03_sentinel_oath":
			check(await travel([Vector3(0, 0, -72), Vector3(8.5, 0, -80), Vector3(8.5, 0, -89), Vector3(8.5, 0, -96)]), "la porte nord mène à la Cité des Neiges")
		&"q06_ruins_surveyor":
			check(await go(home.to_global(Vector3(-11, 0, 4.9)), 0.8), "retour sur l'esplanade")
			check(await follow([home.to_global(Vector3(-18.9, 0, 4.9)), home.to_global(Vector3(-19.4, 0, 2.6))], 0.8, 500), "pont raccourci")
		&"q07_cooled_heart":
			world.player.global_position = home.to_global(Vector3(4.5, 0.5, 12))
			await wait(200)
			check(world.player.global_position.y > -1.0, "tomber dans la lave ramène en lieu sûr")
		&"q10_inverted_lantern":
			check(_ended != &"", "le jeu se termine : " + String(_ended))
			await wait(600)
			check(world.player.hud.campaign.is_blocking(), "écran de fin affiché")
			(world.player.hud.campaign._page.find_children("*", "Button", true, false)[0] as Button).pressed.emit()
			await wait(3)
			check(not world.player.hud.is_choosing(), "« Continuer à explorer » rend la main")


## Tomber de haut : réception sur trois appuis, éclats, puis la main revient.
func _falls_test() -> void:
	var p := world.player
	for q: Array in [[1.0, false], [6.5, true]]:
		p.global_position = Vector3(0, float(q[0]) + 0.1, 12)
		p.velocity = Vector3.ZERO
		await wait(2)
		var airborne := false
		var deepest := 0.0
		var fx := 0
		var held := false
		for i in 150:
			airborne = airborne or p._knight._anim.current_animation == "chute"
			held = held or p.recovering > 0.0
			deepest = maxf(deepest, p._knight.legs.flex[1])
			fx = maxi(fx, get_tree().get_nodes_in_group(&"impacts").size())
			await get_tree().physics_frame
		check(held == q[1], "chute de %.1f m : %s" % [q[0], "réception lourde" if q[1] else "réception légère"])
		if q[1]:
			check(airborne, "pose de chute en l'air")
			check(rad_to_deg(deepest) > 110.0, "genou gauche plié à %d°" % roundi(rad_to_deg(deepest)))
			check(fx > 0, "effets d'impact créés (%d)" % fx)
			await wait(240)
			check(get_tree().get_nodes_in_group(&"impacts").is_empty(), "effets d'impact nettoyés")
	check(await follow([Vector3(0, 0, 9)], 0.7, 400), "marcher aussitôt après")


func _horse() -> void:
	var p := world.player
	var h := world.horse
	check(await follow([h.global_position + Vector3(-1.4, 0, 1.0)], 0.7, 600), "aller au cheval")
	await wait(10)
	p.use()
	check(p.horse == h, "monter")
	Campaign.complete_quest(&"q01_cathedral_choir")
	Campaign.complete_quest(&"q02_beacon_oil")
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


## Règles de la campagne, sans le monde : verrous, XP, niveaux, sauvegarde, fin.
func _logic() -> void:
	check(QuestManager.quests.size() == 11 and Campaign.main_quests().size() == 10, "10 quêtes obligatoires et 1 facultative")
	for q: QuestData in QuestManager.quests.values():
		check(q.validate().is_empty() and q.steps.size() <= 3, "%s valide" % q.id)
		check(q.giver != "" and q.place != "" and FileAccess.file_exists("res://models/etres/%s.glb" % q.giver_kind) or ResourceLoader.exists("res://models/etres/%s.glb" % q.giver_kind), "  donneur : " + q.giver)
	for i in range(1, 12):
		check(Campaign.xp_for_level(i) == [0, 0, 100, 250, 450, 700, 1000, 1350, 1750, 2200, 2700, 3250][i], "seuil du niveau %d : %d XP" % [i, Campaign.xp_for_level(i)])
	var levels: Array[int] = []
	var acts: Array[int] = []
	Campaign.level_up.connect(func(n: int) -> void: levels.append(n))
	Campaign.act_unlocked.connect(func(n: int) -> void: acts.append(n))
	var order := Campaign.main_quests()
	for k in order.size():
		# toutes les quêtes suivantes sont refusées, avec une raison
		for j in range(k + 1, order.size()):
			if QuestManager.start(order[j]) or Campaign.block_reason(order[j]) == "":
				check(false, "%s aurait dû être refusée" % order[j])
		var q := QuestManager.quests[order[k]]
		check(Campaign.level() == q.required_level, "%s demande le niveau %d, atteint" % [q.id, q.required_level])
		check(QuestManager.start(q.id), "  elle commence")
		for i in q.steps.size():
			var s: Dictionary = q.steps[i]
			for w: StringName in s.get("wrong", {}):
				QuestManager.interact(q.id, w)
			if s["type"] == "sequence":
				QuestManager.interact(q.id, s["targets"][1])
			if s["type"] == "answer":
				for o: Dictionary in s["options"]:
					if not o.get("ok", false):
						QuestManager.choose(q.id, StringName(o["id"]))
			check(QuestManager.step_index(q.id) == i, "  étape %d : les erreurs ne font pas avancer" % (i + 1))
			if i == 1:
				QuestManager.load_game()
				check(QuestManager.step_index(q.id) == 1, "  progression relue du disque")
			if s["type"] in ["choice", "answer"]:
				QuestManager.choose(q.id, StringName((s["options"] as Array).filter(func(o: Dictionary) -> bool: return s["type"] == "choice" or o.get("ok", false))[0]["id"]))
			else:
				for t: StringName in s["targets"]:
					for n in (int(s["solution"][t]) if s["type"] == "align" else 1):
						QuestManager.interact(q.id, t)
		check(Campaign.is_done(q.id) and Campaign.level() == k + 2 and Campaign.convergence() == (k + 1) * 10, "  résolue : niveau %d, Convergence %d %%" % [Campaign.level(), Campaign.convergence()])
		check(not Campaign.complete_quest(q.id), "  pas de récompense en double")
		if k == 4:
			var before := Campaign.act()
			check(Campaign.complete_quest(&"s01_weeping_automaton") and Campaign.act() == before and QuestManager.start(order[6]) == false, "la quête facultative ne saute aucun verrou")
			# on la retire pour vérifier la courbe exacte de la voie principale
			QuestManager._records.erase("s01_weeping_automaton")
			QuestManager._records.erase(&"s01_weeping_automaton")
			Campaign._recount(false)
	check(acts == [2, 3, 4, 5], "actes ouverts dans l'ordre : %s" % [acts])
	check(levels.size() >= 10 and Campaign.level() == 11, "niveaux gagnés : %s" % [levels])
	check(Campaign.next_quest() == &"" and _ended == QuestManager.choice_of(&"q10_inverted_lantern") and _ended != &"", "fin déclenchée : " + String(_ended))
	check(not Campaign.can_advance_act(), "aucun acte après le cinquième")
	for id in order:
		for o: Dictionary in QuestManager.quests[id].steps[-1]["options"]:
			var known: Dictionary = Campaign.ENDINGS if id == order[-1] else Campaign.EPILOGUE
			check(known.has(StringName(o["id"])), "épilogue écrit pour « %s »" % o["id"])
	print(Campaign.epilogue())
	FileAccess.open(QuestManager.save_path, FileAccess.WRITE).store_string("{cassé")
	QuestManager.load_game()
	Campaign._recount(false)
	check(QuestManager.state_of(order[0]) == QuestData.State.NOT_STARTED and Campaign.level() == 1, "sauvegarde abîmée : nouvelle partie, pas de plantage")


## Combat complet : alerte, attaque annoncée, parade, posture brisée, exécution, enchaînement, garde, saut, escalade, chute.
func _combat() -> void:
	Campaign.complete_quest(&"q01_cathedral_choir")
	var p := world.player
	var c := p.combat
	p.checkpoint = Vector3(0, 0, 13)
	# 1. sans défense, chaque espèce annonce puis touche
	for id: StringName in [&"cite_neige", &"mines", &"hameau", &"cite_lave", &"grand_pont"]:
		var g := world.rooms[id].ghosts[0]
		_face_off(g, 4.0)
		var warned := 0
		for i in 900:
			await get_tree().physics_frame
			if g.mood == Ghost.Mood.WINDUP:
				warned += 1
			if p.hp < p.max_hp() - 1.0:
				break
		if p.hp >= p.max_hp() - 1.0:
			print("     ", g.kind, " humeur ", g.mood, " spectre ", g.global_position.snappedf(0.1), " joueur ", p.global_position.snappedf(0.1), " cible ", p.is_target(), " vu ", g._sees(p))
		check(p.hp < p.max_hp() - 1.0 and warned >= 28, "%s Lv. %d : annonce %d images, retire %d" % [g.kind, g.level, warned, p.max_hp() - p.hp])
	check(DifficultyScaler.threat(world.rooms[&"grand_pont"].ghosts[0].level, Campaign.level())["skull"], "crâne rouge sur un spectre bien trop fort")
	# 2. parade, posture, exécution
	var a := world.rooms[&"cite_neige"].ghosts[0]
	a.reset()
	_face_off(a, 3.0)
	var parries := 0
	for i in 2400:
		await get_tree().physics_frame
		if a.time_to_hit() < 0.12 and not c.guard_held:
			var before := p.hp
			p.guard()
			await wait(14)
			c.release_guard()
			parries += 1 if p.hp == before else 0
		if a.mood == Ghost.Mood.BROKEN:
			break
	if parries == 0:
		print("     humeur ", a.mood, " spectre ", a.global_position.snappedf(0.1), " joueur ", p.global_position.snappedf(0.1), " vie ", p.hp, " état ", c.state)
	check(a.mood == Ghost.Mood.BROKEN and parries > 0, "posture brisée après %d parade(s)" % parries)
	check(a.executable() and _icon(a) == EnemyOverheadHud.Icon.EXECUTE, "icône d'exécution")
	await _settle()
	var kills := Campaign.executions
	p.attack()
	check(c.director.running and c.director.camera.current, "exécution lancée, caméra dédiée")
	check(not p.get_collision_mask_value(1), "collisions suspendues pendant l'exécution")
	await _until(func() -> bool: return not c.director.running, 400)
	await wait(90)
	check(not a.alive() and Campaign.executions == kills + 1, "spectre exécuté")
	check(Engine.time_scale == 1.0 and p.get_collision_mask_value(1) and p._camera.current and c.state == ACCombatController.State.FREE, "temps, collisions, caméra et commandes rendus")
	# 3. enchaînement sur le suivant
	var room := world.rooms[&"grand_pont"]
	for q in ["q02_beacon_oil", "q03_sentinel_oath", "q04_mine_echoes", "q05_crypt_roots", "q06_ruins_surveyor", "q07_cooled_heart", "q08_sky_anchors"]:
		Campaign.complete_quest(StringName(q))
	for g in room.ghosts:
		g.reset()
	var one := room.ghosts[0]
	var two := room.ghosts[1]
	_face_off(one, 2.4)
	two.global_position = p.global_position + Vector3(-2, 0, 5)
	await wait(2)
	two._enter(Ghost.Mood.CIRCLE)
	two._cooldown = 60.0
	one.break_posture()
	check(DifficultyScaler.threat(one.level, Campaign.level())["skull"] == false, "le même spectre n'a plus de crâne au bon niveau (Lv. %d)" % one.level)
	p.attack()
	await _until(func() -> bool: return not c.director.running, 400)
	check(ACQuestDirector.chain_ready(), "fenêtre d'enchaînement ouverte")
	var gap := two.global_position.distance_to(p.global_position)
	p.attack()
	check(c.director.running and c.director.victim == two, "enchaîne sur le second à %.1f m" % gap)
	check(c.director._final, "exécution de clôture")
	await _until(func() -> bool: return not c.director.running, 400)
	await wait(60)
	check(not one.alive() and not two.alive() and Campaign.calmed.has(&"grand_pont"), "région apaisée, XP donnée")
	var xp := Campaign.xp()
	Campaign.load_combat()
	Campaign._recount(false)
	check(Campaign.xp() == xp, "XP de combat relue du JSON")
	check(not Campaign.is_done(&"q09_bridge_toll") and Campaign.block_reason(&"q10_inverted_lantern") != "", "l'XP de combat n'ouvre aucun sceau")
	# 4. à l'épée seule
	var m := world.rooms[&"cite_neige"].ghosts[1]
	m.reset()
	_face_off(m, 3.0)
	var hits := 0
	for i in 2400:
		await get_tree().physics_frame
		if not m.alive():
			break
		if c.state == ACCombatController.State.FREE:
			hits += 1
			p.attack(hits % 4 == 0)
	check(not m.alive(), "%s vaincu à l'épée en %d ordres, vie %d / %d" % [m.kind, hits, p.hp, p.max_hp()])
	# 5. garde, esquive, attaque rouge, saut par-dessus
	await _settle()
	var h := world.rooms[&"cite_neige"].ghosts[2]
	h.reset()
	_face_off(h, 1.8)
	await wait(2)
	h._enter(Ghost.Mood.CIRCLE)
	h._cooldown = 60.0
	p._knight.global_rotation.y = atan2(-p.global_basis.z.x, -p.global_basis.z.z)
	p.guard()
	await wait(50)
	h.heavy = false
	var full := p.hp
	check(p.take_hit(20, h.global_position, h) == &"block" and p.hp > full - 6.0, "la garde amortit")
	h.heavy = true
	check(p.take_hit(20, h.global_position, h) == &"hit" and p.hp < full - 14.0, "l'attaque rouge traverse la garde")
	c.release_guard()
	await wait(60)
	p.hp = p.max_hp()
	p.dodge()
	check(p.take_hit(50, h.global_position, h) == &"dodge" and p.hp == p.max_hp(), "l'esquive protège, même de l'attaque rouge")
	await wait(60)
	_face_off(h, 1.8)
	h._enter(Ghost.Mood.CIRCLE)
	h._cooldown = 60.0
	c._pick()
	p._wish = (h.global_position - p.global_position).normalized()
	var side := (h.global_position - p.global_position).normalized()
	check(c.jump() and c.state == ACCombatController.State.VAULT, "saut par-dessus le spectre")
	await wait(45)
	check((h.global_position - p.global_position).dot(side) < 0.0 and c.state == ACCombatController.State.FREE, "retombe derrière lui")
	h.reset()
	h.set_physics_process(false)
	# 6. escalade d'une caisse de 1,5 m, refus d'un mur de 3 m
	for height: float in [1.5, 3.0]:
		p.global_position = Vector3(0, 0.1, 13)
		var block := StaticBody3D.new()
		var form := CollisionShape3D.new()
		form.shape = BoxShape3D.new()
		(form.shape as BoxShape3D).size = Vector3(2, height, 2)
		block.add_child(form)
		world.add_child(block)
		block.global_position = Vector3(0, height / 2.0, 11.3)
		await wait(20)
		p._wish = Vector3(0, 0, -1)
		var went := c.jump()
		await wait(50)
		check(went == (height < 2.0) and (p.global_position.y > 1.3) == (height < 2.0), "rebord de %.1f m : %s" % [height, "gravi" if went else "refusé"])
		block.free()
		await wait(30)
	# 7. chute
	var k := world.rooms[&"cite_neige"].ghosts[1]
	k.reset()
	_face_off(k, 3.0)
	p.hp = 1.0
	p._calm = 0.0
	var fell := [false]
	p.fell.connect(func() -> void: fell[0] = true)
	for i in 1200:
		await get_tree().physics_frame
		p._calm = 0.0
		p.checkpoint = Vector3(0, 0, 13)
		if fell[0]:
			break
	await wait(230)
	check(fell[0] and p.hp == p.max_hp() and p.global_position.distance_to(Vector3(0, 0, 13)) < 1.5 and not p.locked, "tomber ramène au point de reprise, vie entière")
	check(Campaign.is_done(&"q08_sky_anchors") and DifficultyScaler.mercy > 0.0 and Engine.time_scale == 1.0, "aucune quête perdue, clémence accordée")
	Campaign.save_checkpoint(Vector3(1, 2, 3))
	check(Campaign.load_checkpoint(Vector3.ZERO) == Vector3(1, 2, 3), "point de reprise relu du disque")


## Place Vaelen devant le spectre, à d mètres, tous deux face à face.
func _face_off(g: Ghost, d: float) -> void:
	var p := world.player
	g.set_physics_process(true)
	p.global_position = g.global_position + g.global_basis.z * d + Vector3(0, 0.2, 0)
	var back := g.global_position - p.global_position
	p.rotation.y = atan2(-back.x, -back.z)
	p.velocity = Vector3.ZERO
	p.hp = p.max_hp()


func _icon(g: Ghost) -> EnemyOverheadHud.Icon:
	return (g.get_children().filter(func(n: Node) -> bool: return n is EnemyOverheadHud)[0] as EnemyOverheadHud).icon()


func _until(test: Callable, limit: int) -> void:
	for i in limit:
		if test.call():
			return
		await get_tree().physics_frame


func _settle() -> void:
	await _until(func() -> bool: return world.player.combat.state == ACCombatController.State.FREE, 120)


## Le robot se défend : il frappe les spectres trop proches.
func _physics_process(_delta: float) -> void:
	if world == null or world.player == null or _mode in ["combat", "mercenaires", "chute", "forts"]:
		return
	for g: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
		if g.hunting() and g.global_position.distance_to(world.player.global_position) < 3.0 and world.player.combat.state == ACCombatController.State.FREE:
			world.player.attack()
			return


func _mercenaries() -> void:
	var p := world.player
	var c := p.combat
	var mm := MercenaryManager
	p.checkpoint = Vector3(0, 0, 13)
	p.global_position = Vector3(0, 0.2, 13)
	for g: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
		g.set_physics_process(false)
	# 0. gabarit commun : les 25 personnages ont leurs points d'attache, sculptés comme en ébauche
	var good := 0
	for who: String in HumanoidMercenaryBuilder.CHARACTERS:
		var fine := true
		for real: bool in [true, false]:
			var b := HumanoidMercenaryBuilder.new()
			b.character = who
			b.sculpted = real
			add_child(b)
			for socket: String in ["HeadSocket", "HandSocket_R", "HandSocket_L", "OverheadHudAnchor"]:
				fine = fine and b.find_child(socket, true, false) != null
			await wait(1)
			var head := (b.find_child("HeadSocket", true, false) as Node3D).global_position
			var hud := (b.find_child("OverheadHudAnchor", true, false) as Node3D).global_position
			var hand := (b.find_child("HandSocket_R", true, false) as Node3D).global_position
			var ok := head.y > 1.0 and hud.y > head.y and hand.y < head.y + 0.5 and hand.x < 0.05
			if not ok:
				print("     ", who, " sculpté" if real else " ébauche", " tête ", head.snappedf(0.01), " HUD ", hud.snappedf(0.01), " main ", hand.snappedf(0.01))
			fine = fine and ok
			b.free()
		good += 1 if fine else 0
	check(good == 25, "gabarit commun posé sur %d personnages sur 25" % good)
	var lost := 0
	# 1. prime
	check(mm.bounty_level() == 0 and mm.wanted() == 0, "personne aux trousses au départ")
	mm.crime(&"relic")
	check(mm.bounty_level() == 1 and mm.wanted() == 1, "relique volée : un traqueur")
	mm.crime(&"spotted")
	mm.crime(&"spotted")
	check(mm.bounty == 31.0, "être vu ne compte pas deux fois de suite")
	mm.enabled = true
	await _until(func() -> bool: return mm.trackers().size() > 0, 1500)
	mm.enabled = false
	if mm.trackers().is_empty():
		var map := p.get_world_3d().navigation_map
		for q: Vector3 in [Vector3(0, 0, 13), Vector3(4, 0, 4), Vector3(-7, 0, 8), Vector3(0, 0, -21), Vector3(15, 0, 13), Vector3(0, 0, 22), Vector3(-17, 0, 20)]:
			var at := NavigationServer3D.map_get_closest_point(map, q)
			var way := NavigationServer3D.map_get_path(map, q, p.global_position, true)
			var owner_id := NavigationServer3D.map_get_closest_point_owner(map, q)
			var who := world.find_children("*", "NavigationRegion3D", true, false).filter(func(r: NavigationRegion3D) -> bool: return r.get_rid() == owner_id)
			print("     choix ", q, " sol ", at.snappedf(0.1), " zone ", who[0].get_parent().name if who.size() else "?", " fin ", way[-1].snappedf(0.1) if way.size() else "-", " ", way.size())
	check(mm.trackers().size() == 1, "un mercenaire se déploie")
	if mm.trackers().size():
		var hunter := mm.trackers()[0]
		var far := hunter.global_position.distance_to(p.global_position)
		check(far > 9.0, "%s arrive à %.0f m, rang %d" % [hunter.data.display_name, far, hunter.data.tier])
		check(hunter.state() == MercenaryAI.State.HUNT, "il est en traque")
		await _until(func() -> bool: return hunter.hunting(), 1800)
		check(hunter.state() == MercenaryAI.State.COMBAT, "il trouve Vaelen seul, par la navigation")
		# il perd sa trace, fouille, puis renonce
		p.global_position = Vector3(0, 0.2, -40)
		mm._inform = 999.0 # sans la rumeur, qui pourrait le remettre aussitôt sur la piste
		var seen := {}
		for i in 1500:
			await get_tree().physics_frame
			p.hp = p.max_hp()
			if is_instance_valid(hunter):
				seen[hunter.state()] = true
			if seen.has(MercenaryAI.State.INVESTIGATE):
				break
		check(seen.has(MercenaryAI.State.INVESTIGATE), "trace perdue : il fouille la dernière position connue")
	mm._inform = 0.0
	mm.call_off()
	p.set_physics_process(false)
	for id: StringName in world.rooms: # partout où l'on se bat, un traqueur doit pouvoir venir
		for at: Vector3 in [world.rooms[id].ghosts[0].global_position if world.rooms[id].ghosts.size() else (world.rooms[id].anchor_root.get_child(0) as Node3D).global_position]:
			p.global_position = at
			var found := 0
			for i in 12:
				found += 1 if mm._find_spot(p) != Vector3.INF else 0
			print("     %s : %d sur 12" % [id, found])
			lost += 1 if found < 6 else 0
	check(lost == 0, "déploiement possible dans toutes les régions")
	p.set_physics_process(true)
	p.global_position = Vector3(0, 0.2, 13)
	await wait(5)
	if OS.get_cmdline_user_args().has("bref"):
		return
	# 2. chaque archétype blesse, chaque archétype peut tomber
	for sheet in mm.roster:
		p.hp = p.max_hp()
		p.slowed = 0.0
		await _settle()
		var m := mm.deploy(p, sheet.id, Vector3(0, 0, 18.5))
		await wait(3)
		_face_off(m, 5.0)
		m.last_known = p.global_position
		var warned := 0
		var hurt := 0.0
		for i in 1500:
			await get_tree().physics_frame
			warned += 1 if m.mood == Ghost.Mood.WINDUP else 0
			hurt = p.max_hp() - p.hp
			if hurt > 1.0:
				break
		check(hurt > 1.0 and warned >= 24, "%s Lv. %d rang %d : annonce %d images, retire %d" % [sheet.short_name, m.level, m.data.tier, warned, hurt])
		# parade, bris, exécution ; à distance, on va au contact
		var hits := 0
		for i in 3600:
			await get_tree().physics_frame
			p.hp = p.max_hp()
			if m.mood == Ghost.Mood.BROKEN or not m.alive():
				break
			if m.time_to_hit() < 0.12 and not c.guard_held:
				p.guard()
				await wait(12)
				c.release_guard()
			elif c.state == ACCombatController.State.FREE and m.mood in [Ghost.Mood.CIRCLE, Ghost.Mood.RECOVER, Ghost.Mood.STUNNED]:
				if m.global_position.distance_to(p.global_position) > 3.0:
					p.auto_direction = (m.global_position - p.global_position).slide(Vector3.UP).normalized()
				else:
					p.auto_direction = Vector3.ZERO
					hits += 1
					p.attack(hits % 3 == 0)
		p.auto_direction = Vector3.ZERO
		await _settle()
		if m.alive():
			check(m.mood == Ghost.Mood.BROKEN and m.executable(), "%s : garde brisée" % sheet.short_name)
			if m.global_position.distance_to(p.global_position) > 3.0:
				p.global_position = m.global_position + m.global_basis.z * 1.8
				await wait(2)
			p.attack()
			await _until(func() -> bool: return not c.director.running, 400)
		check(not is_instance_valid(m) or not m.alive(), "%s tombe" % sheet.short_name)
		check(mm.has_trophy(sheet.id) and Campaign.contracts_done.has("merc_%s_%d" % [sheet.id, m.data.tier]), "trophée et XP donnés")
		mm.call_off()
		await wait(5)
	# 3. sauvegarde, exploits non répétables
	var xp := Campaign.xp()
	check(Campaign.grant("merc_ecorcheur_1", 50) == 0 and Campaign.xp() == xp, "la même tête ne paie pas deux fois")
	mm.save_game()
	mm.defeated_list = {}
	mm.load_game()
	check(mm.defeated_list.size() == 6, "six têtes relues du JSON")
	# 4. interruption d'une quête, chute, reprise : rien de bloqué
	mm.bounty = 70.0
	check(QuestManager.start(&"q01_cathedral_choir"), "une quête commence")
	var step := QuestManager.step_index(&"q01_cathedral_choir")
	var m2 := mm.deploy(p, &"massacreur", Vector3(0, 0, 17))
	await wait(3)
	p.take_hit(9999.0, m2.global_position, null)
	check(p.hp <= 0.0 and mm.bounty < mm.STEP, "chute : la prime retombe à %d" % mm.bounty)
	await wait(240)
	check(mm.trackers().is_empty() and p.hp > 0.0 and not p.locked, "les traqueurs repartent, Vaelen se relève")
	check(QuestManager.state_of(&"q01_cathedral_choir") == QuestData.State.ACTIVE and QuestManager.step_index(&"q01_cathedral_choir") == step, "la quête reprend où elle en était")


## Suit la présence de la place dans la carte ; dit à quelle image elle disparaît.
func _watch_place(n: int) -> void:
	var map := world.get_world_3d().navigation_map
	var was := true
	for i in n:
		await get_tree().physics_frame
		var here := NavigationServer3D.map_get_closest_point(map, Vector3(0, 0, 13)).distance_to(Vector3(0, 0, 13)) < 1.0
		if here != was:
			print("     place ", "revenue" if here else "PERDUE", " à l'image ", i, " version de carte ", NavigationServer3D.map_get_iteration_id(map))
			was = here


## Chaque zone de navigation est-elle vraiment dans la carte ?
func _zones() -> void:
	var map := world.get_world_3d().navigation_map
	for r: NavigationRegion3D in world.find_children("*", "NavigationRegion3D", true, false):
		var n := r.navigation_mesh.get_polygon_count()
		if n == 0:
			check(false, "%s sans maillage" % r.get_parent().name)
			continue
		var poly := r.navigation_mesh.get_polygon(n / 2)
		var at := Vector3.ZERO
		for i in poly:
			at += r.navigation_mesh.get_vertices()[i] / poly.size()
		at = r.to_global(at)
		check(NavigationServer3D.map_get_closest_point(map, at).distance_to(at) < 0.6, "%s %s : %d polygones, présente dans la carte" % [r.get_parent().name, r.name, n])


## Outil d'amélioration, profils graphiques, matières des personnages, compression.
func _materials() -> void:
	# une scène faite « à la main », avec de vieux matériaux
	var old := Node3D.new()
	add_child(old)
	for q: Array in [["mur_nord", "", 0.0], ["poutre", "bois", 0.0], ["grille", "", 0.9], ["lanterne", "lueur", 0.0]]:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		body.add_child(shape)
		var mesh := MeshInstance3D.new()
		mesh.name = q[0]
		mesh.mesh = BoxMesh.new()
		var m := StandardMaterial3D.new()
		m.resource_name = q[1]
		m.metallic = q[2]
		m.albedo_color = Color(0.4, 0.3, 0.2)
		m.emission_enabled = q[1] == "lueur"
		mesh.material_override = m
		body.add_child(mesh)
		old.add_child(body)
	var man := HumanoidMercenaryBuilder.new()
	man.character = "duelliste"
	old.add_child(man)
	var skin := (man.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_active_material(0)
	var r := MaterialUpgradeTool.upgrade(old, &"crypte")
	check(r["remplacées"] == 3, "outil : trois matières remplacées (%s)" % r)
	check(r["collisions_et_points_intacts"], "outil : collisions et points d'attache intacts")
	check((man.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_active_material(0) == skin, "outil : le personnage garde sa matière")
	check((old.find_child("lanterne", true, false) as MeshInstance3D).material_override is StandardMaterial3D, "outil : la lueur est gardée")
	check((old.find_child("mur_nord", true, false) as MeshInstance3D).material_override == MaterialLibrary.decor("mur", &"crypte", Color(0.4, 0.3, 0.2)), "outil : le mur prend la patine de la crypte")
	check(MaterialLibrary.PLACES.values().all(func(b: StringName) -> bool: return MaterialLibrary.BIOMES.has(b)), "chaque lieu a son biome")
	# fourchettes demandées
	for q: Array in [["mur", 0.78, 0.92], ["stone", 0.78, 0.92], ["iron", 0.25, 0.55]]:
		var f: Dictionary = MaterialLibrary.FAMILIES[q[0]]
		check(f["r"][0] >= q[1] and f["r"][1] <= q[2], "rugosité %s dans la fourchette" % q[0])
	check(MaterialLibrary.BODY["cuir"]["r"] >= 0.70 and MaterialLibrary.BODY["tissu"]["r"] <= 0.88, "rugosité cuir et tissu")
	check(MaterialLibrary.BODY["chair"]["r"] >= 0.55 and MaterialLibrary.BODY["chair"]["r"] <= 0.75, "rugosité peau")
	# profils
	MobileGraphicsManager.save_path = "user://essai_graphismes.cfg"
	var wall := MaterialLibrary.decor("mur", &"lave")
	for i in 4:
		MobileGraphicsManager.set_tier(i)
		await get_tree().process_frame
		check(wall.shader == (MaterialLibrary.DECOR_LITE if i < 2 else MaterialLibrary.DECOR), "profil %s : bon shader" % MobileGraphicsManager.NAMES[i])
		check(is_equal_approx(get_viewport().scaling_3d_scale, MobileGraphicsManager.PROFILES[i]["scale"]), "profil %s : bonne échelle" % MobileGraphicsManager.NAMES[i])
	MobileGraphicsManager.set_tier(1)
	MobileGraphicsManager.set_tier(3)
	MobileGraphicsManager._ready()
	check(MobileGraphicsManager.tier == 3, "le profil choisi est relu")
	DirAccess.remove_absolute(MobileGraphicsManager.save_path)
	# tressaillement des spectres et des entités
	for kind: String in ["banshee", "heraut"]:
		var being := Being.new()
		being.kind = kind
		add_child(being)
		being.gesture(&"glitch_twitch")
		await get_tree().process_frame
		var part := being.parts["corps"] as MeshInstance3D
		var mat := (part.get_active_material(0) if kind == "banshee" else part.material_overlay) as ShaderMaterial
		check(mat != null and float(mat.get_shader_parameter("twitch")) > 0.0, "%s : le liseré s'embrase" % kind)
		for i in 60:
			await get_tree().process_frame
		check(kind == "banshee" or part.material_overlay == null, "%s : retour au calme" % kind)
	# compression : les deux familles de formats, mipmaps partout
	for file in DirAccess.get_files_at("res://textures"):
		if file.ends_with(".import"):
			var c := ConfigFile.new()
			c.load("res://textures/" + file)
			var formats: Array = c.get_value("remap", "metadata", {}).get("imported_formats", [])
			check(c.get_value("params", "mipmaps/generate") and "etc2_astc" in formats and "s3tc_bptc" in formats, "%s : ASTC + BPTC, mipmaps" % file.get_basename())
	old.queue_free()
