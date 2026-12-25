class_name Fort
extends Node3D
## Un lieu fortifié : états, garnison, alarme, objectifs et libération. Tout vient de sa fiche dans data/forts.json.

enum State { INCONNU, DECOUVERT, INFILTRATION, ALERTE, CONFINEMENT, LIBERE, REPLI }

const LABELS := ["Inconnu", "Découvert", "Infiltration", "Alerte", "Confinement", "Libéré", "La garnison se replie"]

var id: StringName
var data: Dictionary
var room: InteriorBase
var save: Dictionary
var state := State.INCONNU
var guards: Array[FortGuard] = []
var props: Array[FortProp] = []
var alarm: FortProp

var _queue: Array[Dictionary] = []
var _present := false
var _quiet := 0.0
var _clock := 0.0
var _run_in := 0.0
var _waves := 0
var _wave_in := 0.0
var _bar: AnimatableBody3D
var _bar_left := 0.0
var _tick := 0.0
## Suspendu par les essais automatiques.
var _watch_off := false


func _init(place: InteriorBase = null) -> void:
	room = place
	if place:
		id = StringName(place.monument_id)
		data = FortManager.sheet["forts"][String(id)]
		save = FortManager.record(id)
		name = "Fort"


static func exists(place: String) -> bool:
	return FortManager.enabled and FortManager.sheet["forts"].has(place) and FortManager.sheet["forts"][place].has("lieux")


static func at(q: Array) -> Vector3:
	return Vector3(q[0], q[1], q[2])


## Pièces fixes des objets : elles rejoignent les lots du décor, et la navigation en tient compte.
func furnish(b: InteriorBuilder) -> void:
	var spots: Dictionary = data["lieux"]
	alarm = _prop(b, StringName(data["alarme"]), spots["alarme"], 0)
	_prop(b, &"guet", spots["guet"], 0)
	_prop(b, StringName(data["prisonnier"]["genre"]), spots["prisonnier"], 0)
	for i in spots["coffres"].size():
		_prop(b, &"coffre", spots["coffres"][i], i)
	for i in spots["documents"].size():
		_prop(b, &"document", spots["documents"][i], i)
	for q: Array in spots.get("voies", []):
		var route := ClimbRoute.new()
		route.furnish(b, at(q), q[3], q[4], q[5], q[6])
		add_child(route)
	var soft := b.biome in [&"neige", &"ruines", &"fantome", &"celeste"]
	for i in spots["cachettes"].size():
		_prop(b, &"buisson" if soft == (i % 3 != 2) else &"malle", spots["cachettes"][i], i)


func _prop(b: InteriorBuilder, kind: StringName, q: Array, index: int) -> FortProp:
	var p := FortProp.new()
	p.kind = kind
	p.index = index
	p.fort = self
	p.biome = b.biome
	p.position = at(q)
	p.rotation.y = q[3] if q.size() > 3 else 0.0
	p.furnish(b)
	add_child(p)
	props.append(p)
	return p


func _ready() -> void:
	add_to_group(&"forts")
	if save["libre"]:
		state = State.LIBERE
	elif save["connu"]:
		state = State.DECOUVERT
	refresh()
	ACQuestDirector.eagle_pulse_triggered.connect(func(origin: Vector3, _c: Color, radius: float) -> void:
		if state == State.INCONNU and _gap(origin) < radius * 0.5:
			discover())


func title() -> String:
	return World.NAMES[String(id)]


func contains(p: Vector3, margin := 0.0) -> bool:
	return room.plan.bounds().grow(margin).has_point(room.to_local(p))


func _gap(p: Vector3) -> float:
	var l := room.to_local(p)
	var b := room.plan.bounds()
	return l.distance_to(l.clamp(b.position, b.end))


func refresh() -> void:
	for p in props:
		p.refresh(false)


func _go(next: State) -> void:
	if state == next:
		return
	state = next
	_clock = 0.0
	refresh()
	FortManager.fort_changed.emit(self)


func discover() -> void:
	save["connu"] = true
	FortManager.save_game()
	_go(State.DECOUVERT)


# ---------------- objectifs

## [{ texte, fait, requis }]
func goals() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var texts := {
		"capitaine": "Éliminer %s" % data["capitaine"]["nom"],
		"alarme": "Neutraliser %s" % ("la cloche" if data["alarme"] == "cloche" else "le brasier"),
		"prisonnier": "Libérer le prisonnier" if data["prisonnier"]["genre"] == "prisonnier" else "Prendre la relique",
	}
	for key: String in data["liberation"]:
		out.append({ "texte": texts[key], "fait": bool(save[key]), "requis": true })
	if not "prisonnier" in data["liberation"]:
		out.append({ "texte": texts["prisonnier"], "fait": bool(save["prisonnier"]), "requis": false })
	for q: Array in [["lieutenants", "Lieutenants"], ["coffres", "Coffres"], ["documents", "Documents"]]:
		var total: int = data["lieux"][q[0]].size()
		out.append({ "texte": "%s %d / %d" % [q[1], save[q[0]].size(), total], "fait": save[q[0]].size() >= total, "requis": false })
	return out


func ready_to_free() -> bool:
	return state != State.LIBERE and data["liberation"].all(func(k: String) -> bool: return save[k])


func weakness_known() -> bool:
	return 0 in save["documents"] or data["lieux"]["documents"].is_empty()


## Un objectif vient d'être rempli.
func mark(key: String, index := -1) -> void:
	if index >= 0:
		if index in save[key]:
			return
		save[key].append(index)
	else:
		save[key] = true
	FortManager.save_game()
	refresh()
	FortManager.fort_changed.emit(self)
	if ready_to_free():
		QuestManager.message.emit("Plus rien ne tient ce lieu. %s." % ("Fais sonner la cloche claire" if data["alarme"] == "cloche" else "Allume la flamme blanche"))


func liberate() -> void:
	if not ready_to_free():
		return
	save["libre"] = true
	save["connu"] = true
	_go(State.LIBERE)
	_lower_bar()
	FortManager.malus = 0.0
	for g in guards:
		if g.alive():
			g.surrender()
	var xp := Campaign.grant("fort_%s" % id, int(FortManager.sheet["recompenses"]["liberation_xp"]))
	MercenaryManager.crime(&"liberation")
	var p := FortManager.player()
	if p:
		p.hp = p.max_hp()
	FortManager.save_game()
	refresh()
	FortManager.fort_freed.emit(self, xp)


# ---------------- vie du fort

func _physics_process(delta: float) -> void:
	var p := FortManager.player()
	if p == null:
		return
	if not p.fell.is_connected(_on_fell):
		p.fell.connect(_on_fell)
	_clock += delta
	_tick -= delta
	if _tick <= 0.0 and not _watch_off:
		_tick = 0.25
		_watch(p)
	if not _queue.is_empty():
		_spawn(_queue.pop_front())
	match state:
		State.ALERTE:
			_alert(p, delta)
		State.CONFINEMENT:
			_lockdown(p, delta)
		State.REPLI:
			if _clock > 6.0:
				_go(State.INFILTRATION if contains(p.global_position) else State.DECOUVERT)
	if _bar_left > 0.0:
		_bar_left -= delta
		if _bar_left <= 0.0:
			_lower_bar()


func _watch(p: Player) -> void:
	var gap := _gap(p.global_position)
	var inside := contains(p.global_position)
	if state == State.LIBERE:
		return
	if state == State.INCONNU and gap < float(FortManager.rules("fort")["decouverte_m"]):
		discover()
	if state == State.DECOUVERT and inside:
		_go(State.INFILTRATION)
	elif state == State.INFILTRATION and gap > 3.0:
		_go(State.DECOUVERT)
	if not _present and gap < float(FortManager.rules("fort")["approche_m"]):
		_present = true
		_call_garrison()
	elif _present and gap > float(FortManager.rules("fort")["oubli_m"]):
		_dismiss()
	elif _present: # ceux qui sont tombés sont remplacés quand il s'éloigne ou après un long calme
		for g in guards.duplicate():
			if not is_instance_valid(g):
				guards.erase(g)
			elif g.mood == Ghost.Mood.GONE and g._clock > 1.6 or g.role == &"renfort" and state in [State.INFILTRATION, State.DECOUVERT] and not g.hunting():
				_drop(g)


func _call_garrison() -> void:
	_queue.clear()
	var spots: Dictionary = data["lieux"]
	if not save["capitaine"]:
		_queue.append({ "role": &"capitaine", "corps": data["capitaine"]["corps"], "route": spots["capitaine"], "index": 0 })
	for i in spots["lieutenants"].size():
		if not i in save["lieutenants"]:
			_queue.append({ "role": &"lieutenant", "corps": data["lieutenants"][i % data["lieutenants"].size()], "route": spots["lieutenants"][i], "index": i })
	for i in spots["gardes"].size():
		_queue.append({ "role": &"garde", "corps": data["gardes"][i % data["gardes"].size()], "route": spots["gardes"][i], "index": i })


func _spawn(q: Dictionary) -> FortGuard:
	var g := FortGuard.new()
	g.fort = self
	g.role = q["role"]
	g.index = q["index"]
	g.body = q["corps"]
	g.title_text = data["capitaine"]["nom"] if g.role == &"capitaine" else ("Lieutenant" if g.role == &"lieutenant" else "")
	g.body_scale = float(data["capitaine"]["echelle"]) if g.role == &"capitaine" else (1.05 if g.role == &"lieutenant" else 1.0)
	for s: Array in q["route"]:
		g.route.append(at(s) + Vector3(0, 0.05, 0))
	g.region_level = InteriorBase.REGION_LEVEL.get(id, 1)
	g.bonus = int(FortManager.sheet["roles"][String(g.role)][5])
	room.add_child(g)
	guards.append(g)
	room.ghosts.append(g)
	return g


func _drop(g: FortGuard) -> void:
	guards.erase(g)
	room.ghosts.erase(g)
	g.queue_free()


func _dismiss() -> void:
	_present = false
	_queue.clear()
	for g in guards.duplicate():
		_drop(g)
	if state in [State.ALERTE, State.CONFINEMENT, State.REPLI]:
		_end_alarm()
		_go(State.DECOUVERT)


func hunters() -> int:
	return guards.filter(func(g: FortGuard) -> bool: return is_instance_valid(g) and g.hunting()).size()


# ---------------- alerte et alarme

## Un garde a vu Vaelen pour de bon.
func spotted(_by: Ghost) -> void:
	_quiet = 0.0
	if state in [State.INCONNU, State.DECOUVERT, State.INFILTRATION, State.REPLI]:
		_run_in = float(FortManager.rules("alarme")["delai_coureur_s"])
		_go(State.ALERTE)


func alarm_works() -> bool:
	return not save["alarme"] and state != State.LIBERE


func _alert(p: Player, delta: float) -> void:
	_quiet = 0.0 if hunters() > 0 else _quiet + delta
	if _quiet > float(FortManager.rules("fort")["calme_s"]):
		_go(State.REPLI)
		return
	if not alarm_works() or guards.any(func(g: FortGuard) -> bool: return g.errand):
		return
	_run_in -= delta
	if _run_in > 0.0:
		return
	_run_in = 0.4
	var runner: FortGuard = null
	for g in guards:
		if g.alive() and g.role != &"capitaine" and g.mood in [Ghost.Mood.CIRCLE, Ghost.Mood.ALERT] and (runner == null or g.global_position.distance_to(alarm.global_position) < runner.global_position.distance_to(alarm.global_position)):
			runner = g
	if runner:
		_run_in = 6.0
		runner.errand = true
		QuestManager.message.emit("Un garde court %s." % ("à la cloche" if data["alarme"] == "cloche" else "au brasier"))
	if p == null:
		return


func raise_alarm() -> void:
	if not alarm_works() or state == State.CONFINEMENT:
		return
	var r := FortManager.rules("alarme")
	_waves = int(r["vagues"])
	_wave_in = 2.5
	_quiet = 0.0
	_go(State.CONFINEMENT)
	FortManager.malus = float(r["duree_s"]) + float(r["malus_s"])
	MercenaryManager.crime(&"alarm")
	var p := FortManager.player()
	FortManager.noise(alarm.global_position, FortManager.hear["alarme"])
	for g in guards:
		if g.alive() and g.mood == Ghost.Mood.PATROL and p:
			g.chase(p.global_position)
	_raise_bar()
	FortManager.alarm_raised.emit(self)


func _lockdown(p: Player, delta: float) -> void:
	var r := FortManager.rules("alarme")
	_wave_in -= delta
	if _waves > 0 and _wave_in <= 0.0:
		_waves -= 1
		_wave_in = float(r["entre_vagues_s"])
		var doors: Array = data["lieux"]["renforts"]
		for i in int(r["par_vague"]):
			var door: Array = doors[i % doors.size()]
			if room.to_global(at(door)).distance_to(p.global_position) < 6.0: # jamais sous ses yeux
				door = data["lieux"]["gardes"][0][0]
			var g := _spawn({ "role": &"renfort", "corps": data["renforts"][i % data["renforts"].size()], "route": [door, data["lieux"]["alarme"]], "index": i })
			g.chase(p.global_position)
	if _clock > float(r["duree_s"]):
		_end_alarm()
		_go(State.ALERTE)


## Éteint par Vaelen, ou de lui-même.
func _end_alarm() -> void:
	_waves = 0
	_quiet = 0.0
	_lower_bar()


func douse() -> void:
	_end_alarm()
	FortManager.malus = minf(FortManager.malus, float(FortManager.rules("alarme")["malus_s"]) * 0.5)
	_go(State.ALERTE)


func _on_fell() -> void:
	if state in [State.ALERTE, State.CONFINEMENT]:
		_end_alarm()
		FortManager.malus = 0.0
		_go(State.REPLI)


# ---------------- herse de pieux à l'entrée

func _raise_bar() -> void:
	var q: Array = data["lieux"]["grille"]
	var p := FortManager.player()
	if q.is_empty() or _bar or p == null or not contains(p.global_position):
		return
	var here := room.to_global(at(q))
	if here.distance_to(p.global_position) < 3.0:
		return
	var space := get_world_3d().direct_space_state
	var side := room.global_basis.x
	var ends: Array[float] = []
	for e: float in [-1.0, 1.0]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(here + Vector3(0, 0.8, 0), here + Vector3(0, 0.8, 0) + side * e * 6.5, 1))
		ends.append(e * (6.5 if hit.is_empty() else hit["position"].distance_to(here + Vector3(0, 0.8, 0))))
	var wide := ends[1] - ends[0]
	_bar = AnimatableBody3D.new()
	_bar.sync_to_physics = false
	var col := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = Vector3(wide, 3.0, 0.3)
	col.shape = form
	col.position.y = 1.5
	_bar.add_child(col)
	var iron := MaterialLibrary.decor("iron", room.builder.biome, Color(0.16, 0.15, 0.16), true)
	var n := maxi(3, int(wide / 0.42))
	for i in n + 1:
		var m := MeshInstance3D.new()
		m.mesh = InteriorBuilder.unit_mesh("spire")
		m.scale = Vector3(0.16, 3.1 + 0.25 * (i % 2), 0.16)
		m.position = Vector3(-wide / 2 + wide * i / n, m.scale.y / 2, 0.0)
		m.material_override = iron
		_bar.add_child(m)
	for y: float in [0.7, 1.9]:
		var rail := MeshInstance3D.new()
		rail.mesh = InteriorBuilder.unit_mesh("box")
		rail.scale = Vector3(wide, 0.14, 0.12)
		rail.position.y = y
		rail.material_override = iron
		_bar.add_child(rail)
	add_child(_bar)
	_bar.global_position = here + side * (ends[0] + ends[1]) / 2.0 - Vector3(0, 3.5, 0)
	create_tween().tween_property(_bar, ^"position:y", _bar.position.y + 3.4, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_bar_left = float(FortManager.rules("alarme")["grille_s"])


## La herse ne reste jamais fermée : durée limitée, brasier éteint, chute ou libération l'ouvrent.
func _lower_bar() -> void:
	_bar_left = 0.0
	if _bar == null:
		return
	var old := _bar
	_bar = null
	(old.get_child(0) as CollisionShape3D).set_deferred(&"disabled", true)
	var t := old.create_tween()
	t.tween_property(old, ^"position:y", old.position.y - 3.6, 0.9)
	t.tween_callback(old.queue_free)
