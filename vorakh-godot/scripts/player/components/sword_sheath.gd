class_name SwordSheath
extends Node
## Rangement des armes, en sockets séparés : le fourreau reste sur le corps, la lame passe du fourreau à la main.
## Espadon : harnais du dos, par-dessus la cape. Épée longue : ceinture, hanche gauche, pointe vers l'arrière.
## Hache : harnais du dos elle aussi, à la place de l'espadon ; tête derrière l'épaule droite, manche vers le bas à gauche.
## HOLSTERED -> DRAW -> EQUIPPED -> SHEATHE ; SWAP : d'une arme à l'autre, en combat, en 0,55 s. Un coup donné arme au fourreau la sort sur-le-champ.

signal changed(state: State)
## L'arme change de parent, image exacte.
signal attached(blade: Node3D, in_hand: bool)

enum State { HOLSTERED, DRAW, EQUIPPED, SHEATHE, SWAP }

## Inclinaison de la lame depuis la verticale, pointe à gauche (dos) ou en arrière (hanche), et son écart vers l'extérieur.
const BACK := { "bone": "haut", "mouth": Vector3(-0.10, 0.30, -0.305), "cant": 30.0, "splay": 2.6, "throat": 0.23 }
const HIP := { "bone": "bassin", "mouth": Vector3(0.262, 0.045, 0.085), "cant": 38.0, "splay": 13.0, "throat": 0.21 }
## socket_axe_back : grab, point saisi par la main, dans l'os ; cant, inclinaison du manche ; lean, le haut plus près du corps.
const AXE := { "bone": "haut", "grab": Vector3(-0.150, 0.310, -0.312), "cant": 40.0, "lean": 2.0 }
## À cheval, les pointes se relèvent au-dessus de la croupe.
const RIDING := { "dos": 52.0, "hanche": 62.0 }
## En roulade, l'espadon se couche en travers du dos, dans l'axe de la rotation : il tourne avec lui sans racler.
## L'épée longue se range le long de la cuisse repliée.
const ROLL_CANT := [-8.0, 90.0]
const DRAW_TIME := [0.5, 0.58] # hanche, dos
const SHEATHE_TIME := [0.95, 1.1]
## Course de la main le long de l'axe du fourreau avant que la lame ne bascule.
const SLIDE := [0.13, 0.2]
## Changement d'arme : rengaine, main vers l'autre arme, retour en garde (secondes).
const SWAP_TIME := [0.20, 0.15, 0.20]
const AXE_LIFT := Vector3(-0.05, 0.13, -0.10) # la hache quitte ses crochets vers le haut et l'arrière
## Marge sous la pointe, puis jusqu'où elle peut se relever.
const CLEAR := 0.13
const MAX_CANT := 100.0

var state := State.HOLSTERED
var back: Node3D
var hip: Node3D
## Arme portée au dos : la hache, ou l'espadon.
var axe := false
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
var _from := 0 # arme quittée pendant SWAP
var _up := 0.0 # la main glisse le long du manche : de la saisie au dos jusqu'à la prise
## Rotation du manche dans le poing (hache) : tranchant ou bec en avant.
var roll := 0.0
var _roll := 0.0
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
	kit = preload("res://models/harnais_hache.glb").instantiate() as Node3D
	var strap := kit.find_child("HarnaisHache") as MeshInstance3D
	strap.get_parent().remove_child(strap)
	strap.owner = null
	back.get_parent().add_child(strap)
	for i in strap.mesh.get_surface_count():
		strap.set_surface_override_material(i, MaterialLibrary.body(strap.mesh.surface_get_material(i) as StandardMaterial3D))
	kit.free()
	_pose(0)
	_pose(1)
	for blade: Node3D in [_k._long, _k._sword]:
		blade.get_parent().remove_child(blade)
		_home(blade).add_child(blade)
		blade.transform = Transform3D.IDENTITY
		blade.visible = true
	back.add_child(_k._axe)
	carry(axe)


## Choisit l'arme du dos. L'autre reste au camp : harnais et fourreau changent avec elle.
func carry(with_axe: bool) -> void:
	if _in_hand and _k.two_hands:
		_store(_back_blade())
	axe = with_axe
	_cant[1] = float((AXE if axe else BACK)["cant"])
	_speed[1] = 0.0
	_glide.clear()
	for blade: Node3D in [_k._sword, _k._axe]:
		blade.visible = (blade == _k._axe) == axe
		if blade.get_parent() == back:
			blade.transform = Transform3D.IDENTITY
	for part in ["FourreauDos", "Harnais", "HarnaisHache"]:
		(back.get_parent().find_child(part, true, false) as Node3D).visible = (part == "HarnaisHache") == axe
	_pose(1)


func _back_blade() -> Node3D:
	return _k._axe if axe else _k._sword


func _socket(q: Dictionary, title: String) -> Node3D:
	var at := BoneAttachment3D.new()
	_k._skeleton.add_child(at)
	at.bone_name = q["bone"]
	var socket := Node3D.new()
	socket.name = title
	at.add_child(socket)
	return socket


func _home(blade: Node3D) -> Node3D:
	return hip if blade == _k._long else back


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


## Repère de la hache accrochée : +Z vers la tête (haut, à droite), tranchant vers l'extérieur, anneaux contre le harnais.
static func seat_axe(cant: float) -> Transform3D:
	var a := deg_to_rad(cant)
	var s := deg_to_rad(float(AXE["lean"]))
	var up := Vector3(-sin(a) * cos(s), cos(a) * cos(s), sin(s))
	var edge := Vector3(-cos(a), -sin(a), 0)
	return Transform3D(Basis(edge.cross(up), edge, up), (AXE["grab"] as Vector3) - up * WarAxe.GRAB)


func _seat(kind: int, cant: float) -> Transform3D:
	return seat_axe(cant) if kind == 1 and axe else seat(kind, cant)


## Bout le plus bas de l'arme rangée, dans son socket.
func _tip(kind: int) -> Vector3:
	return Vector3(0, 0, WarAxe.BUTT) if kind == 1 and axe else Vector3(0, 0, _length[kind])


func _pose(kind: int) -> void:
	(back if kind == 1 else hip).transform = _seat(kind, _cant[kind])


## La lame est en main, geste de rangement non commencé.
func ready_to_fight() -> bool:
	return state in [State.EQUIPPED, State.SWAP] or state == State.DRAW and _in_hand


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
	for blade: Node3D in [_k._long, _k._sword, _k._axe]:
		if blade != _blade() and blade.get_parent() == _k.sockets["hand_r"]:
			_store(blade)
	if _blade().get_parent() != _k.sockets["hand_r"]:
		_take(_blade())
	_up = minf(_up, 0.05) # le coup part : la main est déjà presque à la prise
	if state != State.EQUIPPED:
		_go(State.EQUIPPED)


## Change d'arme pendant le combat : l'une rentre, l'autre sort.
func swap() -> void:
	if state == State.HOLSTERED:
		return
	if not _in_hand: # rien en main encore : on repart de zéro vers la bonne arme
		_kind = int(_k.two_hands)
		_go(State.DRAW)
		return
	_from = int(_k._long.get_parent() != _k.sockets["hand_r"])
	_kind = int(_k.two_hands)
	_go(State.EQUIPPED if _from == _kind else State.SWAP)


func _blade() -> Node3D:
	return _back_blade() if _k.two_hands else _k._long


func _go(to: State) -> void:
	state = to
	_t = 0.0
	changed.emit(to)


func _take(blade: Node3D) -> void:
	_in_hand = true
	_up = WarAxe.GRAB if blade == _k._axe else 0.0
	_move(blade, _k.sockets["hand_r"], _held(blade))
	attached.emit(blade, true)


## Prise du moment, dans la main droite.
func _held(blade: Node3D) -> Transform3D:
	return SwordHold.held_axe(_up, _roll) if blade == _k._axe else SwordHold.held()


func _store(blade: Node3D) -> void:
	_in_hand = false
	_move(blade, _home(blade), Transform3D.IDENTITY)
	attached.emit(blade, false)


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
	var rising := true # la main descend vers la prise ; au rangement, elle remonte vers la tête
	_k.hold.stow_mix = 1.0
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
		rising = false
		if _t >= 0.77 and _in_hand:
			_store(_blade())
			Sfx.play(_k, &"rengaine")
		if _t >= 1.0:
			_go(State.HOLSTERED)
	elif state == State.SWAP:
		_t += delta
		var t1: float = SWAP_TIME[0]
		var t2: float = t1 + SWAP_TIME[1]
		var t3: float = t2 + SWAP_TIME[2]
		if _t < t1:
			goal = smoothstep(0.0, t1 * 0.6, _t)
			rising = false
			_hand(1.0 - smoothstep(t1 * 0.5, t1, _t), _from)
		else:
			if _from != _kind and (_k._long if _from == 0 else _back_blade()).get_parent() == _k.sockets["hand_r"]:
				_store(_k._long if _from == 0 else _back_blade())
				Sfx.play(_k, &"rengaine")
			_hand(0.0, _from)
			_k.hold.stow_from = _k.hold.stow_bone
			_k.hold.stow_from_pose = _k.hold.stow_pose
			_k.hold.stow_mix = smoothstep(t1, t2, _t)
			_hand(smoothstep(t2, t3, _t))
			goal = 1.0 - smoothstep(t2 + 0.03, t3, _t)
			if _t >= t2 and not _in_hand:
				_take(_blade())
				Sfx.play(_k, &"degaine")
			if _t >= t3:
				_go(State.EQUIPPED)
	_up = move_toward(_up, 0.0 if rising or not axe else WarAxe.GRAB, delta * WarAxe.GRAB / 0.17)
	_roll = lerp_angle(_roll, roll, 1.0 - exp(-delta * 22.0))
	weight = goal if state in [State.DRAW, State.SHEATHE, State.SWAP] else move_toward(weight, 0.0, delta * 8.0)
	_k.hold.stow = weight
	_swing(delta)
	if _k._axe.get_parent() == _k.sockets["hand_r"] and not _glide.has(_k._axe):
		_k._axe.transform = _held(_k._axe)
	for blade: Node3D in _glide.keys():
		var g: Array = _glide[blade]
		g[1] -= delta / 0.1
		var rest := _held(blade) if blade.get_parent() == _k.sockets["hand_r"] else Transform3D.IDENTITY
		if g[1] <= 0.0:
			blade.transform = rest
			_glide.erase(blade)
		else:
			var end: Transform3D = (blade.get_parent() as Node3D).global_transform * rest
			blade.global_transform = (_k.global_transform * (g[0] as Transform3D)).interpolate_with(end, 1.0 - smoothstep(0.0, 1.0, g[1]))


## Consigne de la main droite, dans l'os qui porte le fourreau.
func _hand(out: float, kind := -1) -> void:
	kind = _kind if kind < 0 else kind
	var place := _seat(kind, _cant[kind])
	_k.hold.stow_bone = "haut" if kind == 1 else "bassin"
	if kind == 1 and axe:
		place.origin += AXE_LIFT * out
		_k.hold.stow_pose = place * SwordHold.held_axe(WarAxe.GRAB, 0.0).affine_inverse()
		return
	place.origin -= place.basis.z * float(SLIDE[kind]) * out
	_k.hold.stow_pose = place * SwordHold.held().affine_inverse()


## Pointe la plus basse, en mètres au-dessus du sol du personnage.
func tip_height(kind: int) -> float:
	var socket := back if kind == 1 else hip
	return (socket.global_transform * _tip(kind)).y - _k.global_position.y


## La courroie amortit : la pointe se relève dès qu'elle toucherait le sol, puis retombe sans osciller.
func _swing(delta: float) -> void:
	for kind in 2:
		var socket := back if kind == 1 else hip
		var base := float((HIP if kind == 0 else AXE if axe else BACK)["cant"])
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
				var tip := (bone * _seat(kind, base + turn) * _tip(kind)).y - _k.global_position.y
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
	var long := [back, -0.24, 0.30, 0.06, 0.0] if axe else [back, 0.24, _length[1], 0.075, 0.0]
	for q: Array in [long, [hip, 0.21, _length[0], 0.075, 1.0]]:
		var m := cape * (q[0] as Node3D).global_transform
		var a := m * Vector3(0, 0, q[1])
		var b := m * Vector3(0, 0, q[2])
		(out[0] as Array).append(Vector4(a.x, a.y, a.z, q[3]))
		(out[1] as Array).append(Vector4(b.x, b.y, b.z, q[4]))
	return out
