class_name SwordSheath
extends Node
## Rangement des deux épées, en sockets séparés : le fourreau reste sur le corps, la lame passe du fourreau à la main.
## Espadon : harnais du dos, par-dessus la cape. Épée longue : ceinture, hanche gauche, pointe vers l'arrière.
## HOLSTERED -> DRAW -> EQUIPPED -> SHEATHE. Un coup donné arme au fourreau la sort sur-le-champ.

signal changed(state: State)

enum State { HOLSTERED, DRAW, EQUIPPED, SHEATHE }

## Inclinaison de la lame depuis la verticale, pointe à gauche (dos) ou en arrière (hanche), et son écart vers l'extérieur.
const BACK := { "bone": "haut", "mouth": Vector3(-0.10, 0.30, -0.305), "cant": 30.0, "splay": 2.6, "throat": 0.23 }
const HIP := { "bone": "bassin", "mouth": Vector3(0.262, 0.045, 0.085), "cant": 38.0, "splay": 13.0, "throat": 0.21 }
## À cheval, les pointes se relèvent au-dessus de la croupe.
const RIDING := { "dos": 52.0, "hanche": 62.0 }
## En roulade, l'espadon se couche en travers du dos, dans l'axe de la rotation : il tourne avec lui sans racler.
## L'épée longue se range le long de la cuisse repliée.
const ROLL_CANT := [-8.0, 90.0]
const DRAW_TIME := [0.5, 0.58] # hanche, dos
const SHEATHE_TIME := [0.95, 1.1]
## Course de la main le long de l'axe du fourreau avant que la lame ne bascule.
const SLIDE := [0.13, 0.2]
## Marge sous la pointe, puis jusqu'où elle peut se relever.
const CLEAR := 0.13
const MAX_CANT := 100.0

var state := State.HOLSTERED
var back: Node3D
var hip: Node3D
var riding := false
var rolling := false
## 0 à 1 : prise de la main droite par le geste.
var weight := 0.0

var _k: Knight
var _t := 0.0
var _kind := 0 # 0 hanche, 1 dos : arme du geste en cours
var _in_hand := false
var _cant := [38.0, 30.0]
var _speed := [0.0, 0.0]
var _length := [1.032, 1.511]
var _glide := {} # lame -> [départ dans le repère du corps, reste]


func setup(knight: Knight) -> void:
	_k = knight
	var kit := preload("res://models/fourreaux.glb").instantiate() as Node3D
	back = _socket(BACK, "socket_scabbard_back")
	hip = _socket(HIP, "socket_scabbard_hip")
	for q: Array in [["FourreauDos", back], ["FourreauHanche", hip], ["Harnais", back.get_parent()]]:
		var mesh := kit.find_child(q[0]) as MeshInstance3D
		mesh.get_parent().remove_child(mesh)
		mesh.owner = null
		(q[1] as Node3D).add_child(mesh)
		for i in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(i, MaterialLibrary.body(mesh.mesh.surface_get_material(i) as StandardMaterial3D))
	kit.free()
	_pose(0)
	_pose(1)
	for blade: Node3D in [_k._long, _k._sword]:
		blade.get_parent().remove_child(blade)
		_home(blade).add_child(blade)
		blade.transform = Transform3D.IDENTITY
		blade.visible = true


func _socket(q: Dictionary, title: String) -> Node3D:
	var at := BoneAttachment3D.new()
	_k._skeleton.add_child(at)
	at.bone_name = q["bone"]
	var socket := Node3D.new()
	socket.name = title
	at.add_child(socket)
	return socket


func _home(blade: Node3D) -> Node3D:
	return back if blade == _k._sword else hip


## Repère de l'épée au fourreau, dans l'os porteur, pour une inclinaison donnée (degrés).
static func seat(kind: int, cant: float) -> Transform3D:
	var q: Dictionary = BACK if kind == 1 else HIP
	var a := deg_to_rad(cant)
	var s := deg_to_rad(q["splay"])
	var along: Vector3
	var flat: Vector3
	if kind == 1: # à plat dans le dos, la pointe s'écarte un peu du corps
		along = Vector3(sin(a) * cos(s), -cos(a) * cos(s), -sin(s))
		flat = Vector3(0, 0, -1)
	else: # à plat contre la cuisse
		along = Vector3(sin(s), -cos(a) * cos(s), -sin(a) * cos(s))
		flat = Vector3(1, 0, 0)
	var y := (flat - along * flat.dot(along)).normalized()
	var x := y.cross(along)
	return Transform3D(Basis(x, y, along), (q["mouth"] as Vector3) - along * float(q["throat"]))


func _pose(kind: int) -> void:
	(back if kind == 1 else hip).transform = seat(kind, _cant[kind])


## La lame est en main, geste de rangement non commencé.
func ready_to_fight() -> bool:
	return state == State.EQUIPPED or state == State.DRAW and _in_hand


## Demande : sortir ou ranger. busy : le corps joue déjà un geste d'arme.
func ask(out: bool, busy: bool) -> void:
	if out and state in [State.HOLSTERED, State.SHEATHE]:
		if state == State.SHEATHE and _in_hand: # pas encore rentrée : il se ravise
			_go(State.EQUIPPED)
		else:
			_kind = int(_k.two_hands)
			_go(State.DRAW)
	elif not out and not busy and state == State.EQUIPPED:
		_kind = int(_k.two_hands)
		_go(State.SHEATHE)


## Un coup part : la lame doit y être tout de suite.
func force() -> void:
	_take(_blade())
	if state != State.EQUIPPED:
		_go(State.EQUIPPED)


## Change d'arme pendant le combat : l'une rentre, l'autre sort.
func swap() -> void:
	if state == State.HOLSTERED:
		return
	_store(_k._long if _k.two_hands else _k._sword)
	force()


func _blade() -> Node3D:
	return _k._sword if _k.two_hands else _k._long


func _go(to: State) -> void:
	state = to
	_t = 0.0
	changed.emit(to)


func _take(blade: Node3D) -> void:
	_in_hand = true
	_move(blade, _k.sockets["hand_r"], SwordHold.held())


func _store(blade: Node3D) -> void:
	_in_hand = false
	_move(blade, _home(blade), Transform3D.IDENTITY)


## Change la lame de parent ; elle glisse de l'un à l'autre au lieu de sauter.
func _move(blade: Node3D, to: Node3D, pose: Transform3D) -> void:
	if blade.get_parent() == to:
		return
	var from := _k.global_transform.affine_inverse() * blade.global_transform if blade.is_inside_tree() else Transform3D.IDENTITY
	blade.get_parent().remove_child(blade)
	to.add_child(blade)
	blade.transform = pose
	if blade.is_inside_tree():
		_glide[blade] = [from, 1.0]


func step(delta: float) -> void:
	var goal := 0.0
	if state == State.DRAW:
		_t += delta / float(DRAW_TIME[_kind])
		goal = smoothstep(0.0, 0.42, _t) * (1.0 - smoothstep(0.66, 1.0, _t))
		if _t >= 0.44 and not _in_hand:
			_take(_blade())
			Sfx.play(_k, &"degaine")
		_hand(smoothstep(0.44, 0.7, _t))
		if _t >= 1.0:
			_go(State.EQUIPPED)
	elif state == State.SHEATHE:
		_t += delta / float(SHEATHE_TIME[_kind])
		goal = smoothstep(0.0, 0.45, _t) * (1.0 - smoothstep(0.8, 1.0, _t))
		_hand(1.0 - smoothstep(0.45, 0.76, _t))
		if _t >= 0.77 and _in_hand:
			_store(_blade())
			Sfx.play(_k, &"rengaine")
		if _t >= 1.0:
			_go(State.HOLSTERED)
	weight = goal if state in [State.DRAW, State.SHEATHE] else move_toward(weight, 0.0, delta * 8.0)
	_k.hold.stow = weight
	_swing(delta)
	for blade: Node3D in _glide.keys():
		var g: Array = _glide[blade]
		g[1] -= delta / 0.1
		var rest := SwordHold.held() if blade.get_parent() == _k.sockets["hand_r"] else Transform3D.IDENTITY
		if g[1] <= 0.0:
			blade.transform = rest
			_glide.erase(blade)
		else:
			var end: Transform3D = (blade.get_parent() as Node3D).global_transform * rest
			blade.global_transform = (_k.global_transform * (g[0] as Transform3D)).interpolate_with(end, 1.0 - smoothstep(0.0, 1.0, g[1]))


## Consigne de la main droite, dans l'os qui porte le fourreau.
func _hand(out: float) -> void:
	var place := seat(_kind, _cant[_kind])
	place.origin -= place.basis.z * float(SLIDE[_kind]) * out
	_k.hold.stow_bone = "haut" if _kind == 1 else "bassin"
	_k.hold.stow_pose = place * SwordHold.held().affine_inverse()


## Pointe la plus basse, en mètres au-dessus du sol du personnage.
func tip_height(kind: int) -> float:
	var socket := back if kind == 1 else hip
	return (socket.global_transform * Vector3(0, 0, _length[kind])).y - _k.global_position.y


## La courroie amortit : la pointe se relève dès qu'elle toucherait le sol, puis retombe sans osciller.
func _swing(delta: float) -> void:
	for kind in 2:
		var socket := back if kind == 1 else hip
		var base := float((BACK if kind == 1 else HIP)["cant"])
		if riding:
			base = float(RIDING["dos" if kind == 1 else "hanche"])
		elif rolling:
			base = float(ROLL_CANT[kind])
		var want := base
		if _k.is_inside_tree() and not riding and not (rolling and kind == 1):
			var bone := (socket.get_parent() as Node3D).global_transform
			var best := -INF
			for i in 34: # la plus petite correction qui dégage la pointe ; en roulade, dans les deux sens
				var turn := 4.0 * ceilf(i / 2.0) * (-1.0 if i % 2 == 0 else 1.0) if rolling else 4.0 * i
				var tip := (bone * seat(kind, base + turn) * Vector3(0, 0, _length[kind])).y - _k.global_position.y
				if tip > best and base + turn <= MAX_CANT:
					best = tip
					want = base + turn
				if best >= CLEAR:
					break
		# ressort à amortissement critique, résolu exactement : il ne dépasse ni n'oscille, quelle que soit la cadence
		var w := 60.0 if want > _cant[kind] or rolling else 9.0
		var x: float = _cant[kind] - want
		var n: float = (_speed[kind] + w * x) * delta
		var e := exp(-w * delta)
		_speed[kind] = (_speed[kind] - w * n) * e
		_cant[kind] = want + (x + n) * e
		_pose(kind)


## Zones d'exclusion de la cape (son repère) : a, rayon ; b, axe (0 : reste devant, 1 : reste en dedans).
func zones() -> Array:
	var cape := (back.get_parent() as Node3D).global_transform.affine_inverse()
	var out := [[], []]
	for q: Array in [[back, 0.24, _length[1], 0.075, 0.0], [hip, 0.21, _length[0], 0.075, 1.0]]:
		var m := cape * (q[0] as Node3D).global_transform
		var a := m * Vector3(0, 0, q[1])
		var b := m * Vector3(0, 0, q[2])
		(out[0] as Array).append(Vector4(a.x, a.y, a.z, q[3]))
		(out[1] as Array).append(Vector4(b.x, b.y, b.z, q[4]))
	return out
