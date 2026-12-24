class_name Mission
extends Node3D
## Une mission vivante, enfant de son lieu : offre, filature ou escorte, écoute, repli (poursuite, combat, reprise), décision.
## Tout le contenu vient de data/missions.json.

enum State { OFF, OFFER, TAIL, LISTEN, CHASE, FIGHT, WALK, AMBUSH, DECIDE, OVER }

var id := ""
var data: Dictionary
var room: InteriorBase
var state := State.OFF
var heard := 0
var total := 0
var outcome := "ecoute"
## Secondes avant de perdre la cible, 0 si tout va bien.
var losing := 0.0
var walker: MissionWalker
var giver: MissionWalker
var other: MissionWalker

var _talk: MissionAnchor
var _clues: Array[MissionAnchor] = []
var _crowds: Array[MissionCrowd] = []
var _foes: Array[Ghost] = []
var _hushed: Array[Ghost] = []
var _high: Node3D
var _line := 0
var _line_in := 0.0
var _last := 0
var _tick := 0.0
var _busy := false


static func attach(place: InteriorBase) -> void:
	for key: String in MissionManager.sheet["missions"]:
		if MissionManager.sheet["missions"][key]["lieu"] == place.monument_id:
			var m := Mission.new()
			m.id = key
			m.data = MissionManager.sheet["missions"][key]
			m.room = place
			m.name = key
			place.add_child(m)


func _ready() -> void:
	add_to_group(&"missions")


static func at(q: Array) -> Vector3:
	return Vector3(q[0], q[1], q[2])


func contains(p: Vector3) -> bool:
	return room.plan.bounds().grow(6.0).has_point(room.to_local(p))


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


# ---------------- lecture pour les personnages et l'affichage

func steps() -> int:
	return data["etapes"].size() + (1 if data.has("rencontre") else 0)


func step_data(i: int) -> Dictionary:
	return data["etapes"][i] if i < data["etapes"].size() else data["rencontre"]


func point(i: int) -> Vector3:
	return to_global(at(step_data(i)["pos"]))


func listening() -> bool:
	return state == State.LISTEN


func running() -> bool:
	return not state in [State.OFF, State.OFFER, State.OVER]


func giver_position() -> Vector3:
	return to_global(at(data["donneur"]["pos"]))


func goal() -> Vector3:
	if _talk and state == State.DECIDE:
		return _talk.global_position
	return walker.global_position if is_instance_valid(walker) else giver_position()


func in_crowd(p: Vector3) -> bool:
	return _crowds.any(func(c: MissionCrowd) -> bool: return c.holds(p))


func distance() -> float:
	return walker.global_position.distance_to(player().global_position) if is_instance_valid(walker) and player() else 0.0


func in_sight() -> bool:
	return is_instance_valid(walker) and player() != null and walker._sees(player())


func order() -> String:
	match state:
		State.TAIL: return data["consigne"]
		State.LISTEN: return data["rencontre"]["consigne"]
		State.CHASE: return "Rattrape %s" % data["cible"]["nom"]
		State.FIGHT: return "Désarme %s" % data["cible"]["nom"]
		State.WALK: return data["consigne"]
		State.AMBUSH: return "Protège Isaure"
		State.DECIDE: return "Décide"
	return ""


# ---------------- déroulement

func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.5
		if state == State.OFF and MissionManager.offered(id) and MissionManager.active == null and _close(70.0):
			_offer()
		elif state == State.OFFER and (not MissionManager.offered(id) or not _close(85.0)):
			_clear()
			_set_state(State.OFF)
		elif running() and not _close(40.0):
			QuestManager.message.emit("Tu t'es éloigné. %s t'attend." % data["donneur"]["nom"])
			abort()
	match state:
		State.TAIL: _follow(delta)
		State.LISTEN: _listen(delta)
		State.CHASE: _chase(delta)
		State.WALK: _escort()
		State.AMBUSH: _ambush(delta)


func _close(margin: float) -> bool:
	var p := player()
	return p != null and p.is_inside_tree() and room.plan.bounds().grow(margin).has_point(room.to_local(p.global_position))


func _set_state(s: State) -> void:
	state = s
	losing = 0.0
	MissionManager.mission_changed.emit(self)


func _cast(sheet: Dictionary, friend: bool, where: Vector3) -> MissionWalker:
	var w := MissionWalker.new()
	w.mission = self
	w.data = sheet
	w.friend = friend
	w.route = [where] as Array[Vector3]
	w.region_level = maxi(1, Campaign.level())
	add_child(w)
	return w


func _yaw(from: Vector3, look: Array) -> float:
	var d := to_global(Vector3(look[0], from.y, look[1])) - to_global(from)
	return atan2(d.x, d.z)


func _offer() -> void:
	var g: Dictionary = data["donneur"]
	giver = _cast(g, true, at(g["pos"]))
	giver.stand(_yaw(at(g["pos"]), g["regard"]))
	giver.global_rotation.y = giver._stand_yaw
	_talk = _anchor(at(g["pos"]), "Parler à %s" % g["nom"], begin)
	_set_state(State.OFFER)


func _anchor(pos: Vector3, text: String, act: Callable, clue := {}) -> MissionAnchor:
	var a := MissionAnchor.new()
	a.act = act
	a.clue = clue
	a.label = text
	a.position = pos
	add_child(a)
	return a


## Le joueur accepte : la mission commence là où il se trouve, sans écran ni chargement.
func begin() -> void:
	if state != State.OFFER or MissionManager.active != null:
		return
	MissionManager.active = self
	_drop_talk()
	say(data["donneur"]["nom"], data["offre"])
	outcome = "ecoute"
	heard = 0
	total = data["rencontre"]["paroles"].size() if data.has("rencontre") else 0
	_dress()
	var first := at(data["etapes"][0]["pos"])
	if data["genre"] == "escorte":
		walker = giver
		giver = null
		walker.data = data["cible"]
	else:
		walker = _cast(data["cible"], false, first)
		walker.global_rotation.y = _yaw(first, [data["etapes"][1]["pos"][0], data["etapes"][1]["pos"][2]])
		if data["repli"] == "combat" and data.has("gardes"):
			pass
	walker.walk_from(0)
	_last = 0
	if data.has("hauts"):
		QuestManager.message.emit(data["hauts"]["texte"])
	_set_state(State.WALK if data["genre"] == "escorte" else State.TAIL)


## Foule, indices, passerelles ; les spectres du lieu se taisent le temps de la mission.
func _dress() -> void:
	for q: Dictionary in data.get("foule", []):
		var c := MissionCrowd.new()
		c.people = q["gens"]
		c.from = at(q["pos"])
		if q.has("vers"):
			c.to = at(q["vers"])
		add_child(c)
		_crowds.append(c)
	for q: Dictionary in data.get("indices", []):
		var key := "%s/%s" % [id, q["id"]]
		var a := _anchor(at(q["pos"]), "" if key in MissionManager.clues else "Examiner", Callable(), q)
		a.act = _read.bind(a, key)
		_clues.append(a)
	if data.has("hauts"):
		_high = Node3D.new()
		add_child(_high)
		_scaffold(data["hauts"])
	for g in room.ghosts:
		if is_instance_valid(g) and g.alive():
			g.forget()
			g.visible = false
			g.process_mode = Node.PROCESS_MODE_DISABLED
			g.remove_from_group(&"ghosts")
			_hushed.append(g)


## Voie haute : escaliers de charpentier et planches, posés le temps de la mission.
func _scaffold(h: Dictionary) -> void:
	var b := InteriorBuilder.new(31)
	_high.add_child(b)
	b.biome = MaterialLibrary.PLACES.get(StringName(room.monument_id), &"neige")
	for s: Array in h["marches"]:
		b.stairs(at(s[0]), at(s[1]), 1.5, "wood", true)
	for s: Array in h["planches"]:
		var a := at(s[0])
		var c := at(s[1])
		var way := (c - a).normalized()
		var side := way.cross(Vector3.UP)
		var yaw := atan2(way.x, way.z)
		var long := a.distance_to(c)
		b.collide((a + c) / 2.0 - Vector3(0, 0.12, 0), Vector3(1.7, 0.24, long + 0.04), Vector3(0, yaw, 0))
		var n := int(long / 0.34)
		for i in n + 1: # planches inégales, posées en travers
			b.box(a.lerp(c, float(i) / n) - Vector3(0, 0.05, 0), Vector3(b.rng.randf_range(1.55, 1.85), 0.09, 0.3), "wood", false, Vector3(b.rng.randf_range(-0.02, 0.02), yaw + b.rng.randf_range(-0.05, 0.05), 0))
		for e: float in [-1.0, 1.0]:
			b.beam(a + side * e * 0.72 - Vector3(0, 0.2, 0), c + side * e * 0.72 - Vector3(0, 0.2, 0), 0.16)
		var posts := maxi(1, int(long / 3.2))
		for i in posts + 1:
			var p := a.lerp(c, float(i) / posts)
			for e: float in [-1.0, 1.0]:
				var top := p + side * e * 0.78
				b.beam(top - Vector3(0, minf(top.y, 7.0), 0), top + Vector3(0, 0.95 if e > 0.0 else 0.0, 0), 0.15)
			b.beam(p + side * 0.78 - Vector3(0, 1.6, 0), p - side * 0.78 - Vector3(0, 0.3, 0), 0.1)
		b.beam(a + side * 0.78 + Vector3(0, 0.9, 0), c + side * 0.78 + Vector3(0, 0.9, 0), 0.08)
	b.finish()


func _read(a: MissionAnchor, key: String) -> void:
	a.label = ""
	if not key in MissionManager.clues:
		MissionManager.clues.append(key)
		MissionManager.save_game()
	Sfx.play(a, &"aigle")
	say(a.clue["titre"], a.clue["texte"])


func say(who: String, text: String, clear := true) -> void:
	MissionManager.line_spoken.emit(who, text, clear)


## Peut-on entendre ce que dit la cible d'ici ? Un mur divise la portée.
func within_ear(speaker: Node3D) -> bool:
	var reach: float = MissionManager.rules["ecoute_m"]
	var p := player()
	var d := speaker.global_position.distance_to(p.global_position)
	if d > reach:
		return false
	var ray := PhysicsRayQueryParameters3D.create(speaker.global_position + Vector3(0, 1.5, 0), p.global_position + Vector3(0, 1.4, 0), 1)
	return d < reach * 0.6 or get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


# ---- étapes du marcheur

func reached(i: int) -> void:
	_last = i
	if i >= data["etapes"].size():
		_meet()
		return
	var e := step_data(i)
	if e.has("dit"):
		var clear := state == State.WALK or within_ear(walker)
		say(walker.data["nom"], e["dit"], clear)
	if e.has("embuscade"):
		_spring(e["embuscade"])
	if e.has("question") and not MissionManager.choices.has("%s/%d" % [id, i]):
		_ask_on_the_way(i, e["question"])


func left(i: int) -> void:
	if state == State.WALK and i == data["etapes"].size() - 1:
		_decide()


func _ask_on_the_way(i: int, q: Dictionary) -> void:
	walker.held_back = true
	var options := []
	for o: Dictionary in q["options"]:
		options.append([o["texte"], func() -> void:
			if state != State.WALK or MissionManager.choices.has("%s/%d" % [id, i]):
				return
			MissionManager.record("%s/%d" % [id, i], o)
			walker.held_back = false
			say(walker.data["nom"], o["suite"])])
	QuestManager.message.emit(q["invite"])
	player().hud.ask(options)
	_talk = _anchor(to_local(walker.global_position), "Répondre à %s" % walker.data["nom"], func() -> void: player().hud.ask(options))


# ---- filature

func _follow(delta: float) -> void:
	var r := MissionManager.rules
	var d := distance()
	if d > float(r["perdue_m"]) or not in_sight() and d > float(r["ideal_max_m"]):
		losing += delta
		if losing > float(r["perdue_s"]):
			lost()
	else:
		losing = maxf(0.0, losing - delta * 2.5)


func _meet() -> void:
	var m: Dictionary = data["rencontre"]
	other = _cast(m["autre"], true, at(m["autre"]["pos"]))
	walker.stand(0)
	walker.look_at_point = other.global_position
	other.look_at_point = walker.global_position
	_line = 0
	_line_in = 1.6
	_set_state(State.LISTEN)


func _listen(delta: float) -> void:
	_line_in -= delta
	if _line_in > 0.0:
		return
	var lines: Array = data["rencontre"]["paroles"]
	if _line >= lines.size():
		if heard >= 2:
			outcome = "ecoute"
			_decide()
		else: # trop loin pour comprendre : ils se répètent, la filature n'est pas perdue
			QuestManager.message.emit("Trop loin, tu n'as saisi que des bribes. Approche-toi.")
			_line = 0
			heard = 0
			_line_in = 3.0
		return
	var who: String = lines[_line][0]
	var speaker := walker if (walker.data["nom"] as String).ends_with(who) else other
	var clear := within_ear(speaker)
	heard += 1 if clear else 0
	say(speaker.data["nom"], lines[_line][1], clear)
	_line += 1
	_line_in = 2.0 + String(lines[_line - 1][1]).length() * 0.05


# ---- repli : la cible a vu Vaelen

func spotted() -> void:
	if not state in [State.TAIL, State.LISTEN]:
		return
	if other:
		other.stand(other.global_rotation.y)
	if data["repli"] == "poursuite":
		say(walker.data["nom"], "Toi ! Laisse-moi passer !")
		var way := []
		for q: Array in data["fuite"]:
			way.append(at(q))
		while way.size() > 2 and walker.position.distance_to(way[1]) < way[0].distance_to(way[1]):
			way.remove_at(0) # il ne revient pas sur ses pas
		walker.flee(way)
		_set_state(State.CHASE)
		return
	say(walker.data["nom"], "Je savais que ce n'était pas dans ma tête.")
	walker.fight()
	for q: Array in data["gardes"]:
		_foe("mineur", at(q))
	_set_state(State.FIGHT)


func _foe(kind: String, where: Vector3) -> void:
	var g := Ghost.new()
	g.kind = kind
	g.region_level = maxi(1, Campaign.level() - 1)
	g.route = [where, where + Vector3(1, 0, 0)] as Array[Vector3]
	add_child(g)
	g._stimulus = player().global_position
	g._enter(Ghost.Mood.ALERT)
	_foes.append(g)


func _chase(delta: float) -> void:
	var d := distance()
	if d < 1.7:
		caught()
	elif d > 34.0:
		losing += delta
		if losing > 3.0:
			lost()


func caught() -> void:
	if not state in [State.CHASE, State.FIGHT]:
		return
	outcome = "attrape"
	walker.yield_down()
	player().shake(0.25)
	Sfx.play(walker, &"brise")
	_dismiss_foes()
	_decide()


func escaped() -> void:
	lost()


func killed() -> void:
	if not running() or state == State.DECIDE:
		return
	outcome = "mort"
	_dismiss_foes()
	_decide()


## Perdu de vue, ou échappé : on reprend au dernier arrêt, sans rechargement et sans rien perdre d'autre.
func lost() -> void:
	if not running() or state == State.DECIDE or _busy:
		return
	_busy = true
	QuestManager.message.emit("%s t'a échappé. Tu retrouves sa trace." % data["cible"]["nom"])
	var p := player()
	p.hud.flash()
	_dismiss_foes()
	if other:
		other.queue_free()
		other = null
	var back := clampi(_last, 0, data["etapes"].size() - 1)
	walker.queue_free()
	walker = _cast(data["cible"], false, at(data["etapes"][back]["pos"]))
	walker.walk_from(mini(back + 1, steps() - 1))
	walker.pause = 3.0
	walker.step -= 1
	heard = 0
	var behind := at(data["etapes"][back - 1]["pos"]) if back > 0 else at(data["donneur"]["pos"])
	p.velocity = Vector3.ZERO
	p.global_position = to_global(behind) + Vector3(0, 0.15, 0)
	_set_state(State.TAIL)
	_busy = false


func _dismiss_foes() -> void:
	for g in _foes:
		if is_instance_valid(g):
			g.queue_free()
	_foes.clear()


# ---- escorte

func _escort() -> void:
	if walker.held_back and _talk:
		return
	if _talk: # la réponse est donnée
		_drop_talk()
	walker.held_back = distance() > float(MissionManager.rules["attente_escorte_m"])


func _spring(list: Array) -> void:
	for q: Array in list:
		_foe(q[0], at(q[1]))
	walker.held_back = true
	walker._being.gesture(&"guard")
	_line_in = 3.0
	_set_state(State.AMBUSH)


## Isaure ne reste pas spectatrice : elle use la garde de l'adversaire le plus proche d'elle.
func _ambush(delta: float) -> void:
	_foes = _foes.filter(func(g: Variant) -> bool: return is_instance_valid(g) and g.alive())
	if _foes.is_empty():
		walker._being.gesture(&"hover_drift")
		walker.held_back = false
		say(walker.data["nom"], "Ils ne venaient pas pour moi. Tu l'as remarqué ?")
		_set_state(State.WALK)
		return
	_line_in -= delta
	if _line_in <= 0.0:
		_line_in = 4.0
		_foes.sort_custom(func(a: Ghost, b: Ghost) -> bool: return a.global_position.distance_to(walker.global_position) < b.global_position.distance_to(walker.global_position))
		var g := _foes[0]
		if g.global_position.distance_to(walker.global_position) < 9.0 and g.hunting():
			(walker._being as MercenaryBody).strike_clip = &"leger1"
			walker._being.gesture(&"attack")
			walker._face(g.global_position - walker.global_position, 1.0)
			g.posture = minf(g.max_posture - 1.0, g.posture + 16.0)
	if player().hp <= 0.0: # Vaelen tombe : on reprend juste avant l'embuscade
		_dismiss_foes()
		walker.held_back = false
		walker._being.gesture(&"hover_drift")
		walker.pause = 0.0
		walker.step = _last
		walker.turning = -1.0
		walker.position = at(data["etapes"][maxi(0, _last - 1)]["pos"])
		player().checkpoint = to_global(at(data["etapes"][maxi(0, _last - 1)]["pos"]))
		_set_state(State.WALK)


# ---- décision

func options() -> Array:
	return (data["decision"]["options"] as Array).filter(func(o: Dictionary) -> bool:
		if outcome in o.get("sauf", []):
			return false
		if o.has("indice") and not "%s/%s" % [id, o["indice"]] in MissionManager.clues:
			return false
		return not o.has("paroles") or outcome != "ecoute" or heard >= int(o["paroles"]))


func _decide() -> void:
	_drop_talk()
	if state == State.WALK:
		walker.stand(walker.global_rotation.y)
	_set_state(State.DECIDE)
	say("", data["decision"].get(outcome, data["decision"]["ecoute"]))
	# la décision se prend sur place ; fermer le panneau ne perd rien
	var p := player()
	var where := to_local(walker.global_position) if outcome != "ecoute" or data["genre"] == "escorte" else to_local(p.global_position)
	_talk = _anchor(where, "Décider", _open_decision)
	get_tree().create_timer(1.8).timeout.connect(func() -> void:
		if state == State.DECIDE and is_instance_valid(p) and p.hp > 0.0:
			_open_decision())


func _open_decision() -> void:
	if state != State.DECIDE or player().hud.is_choosing():
		return
	var list := []
	for o: Dictionary in options():
		list.append([o["texte"], finish.bind(o)])
	player().hud.ask(list)


func finish(option: Dictionary) -> void:
	if state != State.DECIDE:
		return
	MissionManager.active = null
	MissionManager.record(id, option)
	Campaign.grant("mission_" + id, int(MissionManager.rules["xp"]))
	say("", option["suite"])
	_drop_talk()
	_set_state(State.OVER)
	MissionManager.mission_ended.emit(self, option)
	get_tree().create_timer(9.0).timeout.connect(_clear)


## Abandon propre : tout ce que la mission a posé disparaît, le lieu reprend sa vie.
func abort() -> void:
	if running() and player() and player().hud.panel.visible:
		player().hud._close()
	if MissionManager.active == self:
		MissionManager.active = null
	_clear()
	_set_state(State.OFF)


func _drop_talk() -> void:
	if _talk:
		_talk.label = ""
		_talk.queue_free()
		_talk = null


func _clear() -> void:
	_drop_talk()
	_dismiss_foes()
	for w: Node in [walker, giver, other, _high]:
		if is_instance_valid(w):
			w.queue_free()
	walker = null
	giver = null
	other = null
	_high = null
	for a: Node in _clues + _crowds:
		a.queue_free()
	_clues.clear()
	_crowds.clear()
	for g in _hushed:
		if is_instance_valid(g):
			g.process_mode = Node.PROCESS_MODE_INHERIT
			g.add_to_group(&"ghosts")
			g.reset()
	_hushed.clear()
