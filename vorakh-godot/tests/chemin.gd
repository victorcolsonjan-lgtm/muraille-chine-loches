extends Node
## Le jeu sait-il mener partout ? Chemin de navigation de chaque lieu de quête au suivant, une fois la quête d'avant finie.
func _ready() -> void:
	for a in ["QuestManager", "MercenaryManager", "FortManager", "MissionManager", "Narrator"]: get_node("/root/" + a).set("save_path", "user://ch_%s.json" % a)
	Campaign.checkpoint_path = "user://ch_r.json"
	Campaign.combat_path = "user://ch_c.json"
	Campaign.new_game()
	MercenaryManager.enabled = false
	World.skip_title = true
	var w: World = (load("res://scenes/World.tscn") as PackedScene).instantiate()
	add_child(w)
	while not w.place_ready: await get_tree().physics_frame
	for i in 200: await get_tree().physics_frame
	var map := w.get_world_3d().navigation_map
	# toute l'histoire, étape par étape : la traînée doit mener à chaque chose à toucher
	var g := w.guide
	var here := w.player.global_position
	var bad := 0
	var all := 0
	for q in Campaign.main_quests():
		for k in 12:
			var ids := ObjectiveMark.anchors(q)
			for i in 45: await get_tree().physics_frame
			g.sew()
			for i in 6: await get_tree().physics_frame
			var last := here
			for id in ids:
				for a: InteractableAnchor in get_tree().get_nodes_in_group(&"interactables"):
					if a.quest_id == q and a.anchor_id == id:
						var p := g.path(here, a.global_position)
						for wait in 12:
							if GuidePath.reaches(p, a.global_position): break
							for i in 60:
								OS.delay_msec(2)
								await get_tree().physics_frame
							g.sew()
							for i in 6: await get_tree().physics_frame
							p = g.path(here, a.global_position)
						all += 1
						last = a.global_position
						if not GuidePath.reaches(p, a.global_position):
							bad += 1
							print("PERDU %s/%s de %s a %s, fin %s" % [q, id, here.snappedf(0.1), a.global_position.snappedf(0.1), p[-1].snappedf(0.1) if p.size() else null])
						else:
							print("mene %s/%s %d m" % [q, id, GuidePath.measure(p)])
			here = last
			if QuestManager.state_of(q) != QuestData.State.ACTIVE:
				QuestManager.interact(q, QuestManager.quests[q].trigger_anchor)
				if QuestManager.state_of(q) != QuestData.State.ACTIVE: print("PAS COMMENCEE ", q); break
				continue
			if QuestManager.step_index(q) >= QuestManager.quests[q].steps.size() - 1: break
			QuestManager.call("_advance", q)
		QuestManager.force_resolve(q, 0)
	print("CHEMINS %d sur %d" % [all - bad, all])
	get_tree().quit()
