class_name ClimbComponent
extends Node
## Accroche à une paroi (ClimbRoute) : monter, descendre, bond, lâcher, rétablissement au sommet.
## Sauter ou Agir devant la paroi l'accroche ; en l'air, il s'y rattrape seul.

const SPEED := 1.15
const LEAP := 3.4 # vitesse pendant un bond
const LEAP_TIME := 0.28
const CLIP_SPEED := 0.5 # montée du geste à cadence 1
const HANDS := 1.85 # hauteur des mains au-dessus des pieds
const CREST := 0.45 # durée du rétablissement

var player: Player
var route: ClimbRoute
var dir := Vector3.FORWARD
var foot := Vector3.ZERO
var tall := 0.0
var up := 0.0
var speed := 0.0
var _leap := 0.0
var _crest := -1.0
var _from := Vector3.ZERO
var _rest := 0.0
var _slide := Vector3.ZERO


func _state() -> ACCombatController.State:
	return player.combat.state


func on() -> bool:
	return _state() == ACCombatController.State.CLIMB


## La paroi à portée de main, sinon nul. wish nul : celle qu'il regarde.
func near(wish := Vector3.ZERO) -> ClimbRoute:
	var way := wish if wish.length() > 0.3 else player.aim_direction()
	for r: ClimbRoute in get_tree().get_nodes_in_group(&"climb_routes"):
		var to := r.global_position - player.global_position
		if to.y > 0.6 or to.y < -(r.height - 0.9) or to.slide(Vector3.UP).length() > 1.25 or r.toward().dot(way.normalized()) < 0.35:
			continue
		return r
	return null


func grab(r: ClimbRoute) -> bool:
	if r == null or _state() != ACCombatController.State.FREE or player.horse or player.stash or player.locked or player.recovering > 0.0:
		return false
	route = r
	dir = r.toward()
	foot = r.global_position
	tall = r.height
	up = clampf(player.global_position.y - foot.y, 0.12, tall - 0.8)
	_slide = player.global_position - (foot + Vector3(0, up, 0))
	speed = 0.0
	_leap = 0.0
	_crest = -1.0
	player.crouched = false
	player.velocity = Vector3.ZERO
	player.mover.halt()
	player._knight.stow()
	player.combat._enter(ACCombatController.State.CLIMB)
	Sfx.play(player, &"choc_pierre")
	player.touch.buzz(14, 0.5)
	return true


## En l'air vers la paroi : il se rattrape.
func catch(wish: Vector3, delta: float) -> void:
	_rest -= delta
	if _rest <= 0.0 and not player.is_on_floor() and wish.length() > 0.4 and player.combat.state == ACCombatController.State.FREE:
		grab(near(wish))


func let_go(push := 0.0) -> void:
	_rest = 0.6
	player.velocity = -dir * push
	player._knight.stop()
	player.combat._enter(ACCombatController.State.FREE)
	route = null


## Un pas d'escalade. wish : direction voulue dans le monde ; vers le mur, il monte.
func step(delta: float) -> void:
	_slide *= exp(-delta * 14.0)
	if _crest >= 0.0:
		_crest += delta
		var k := clampf(_crest / CREST, 0.0, 1.0)
		var top := foot + Vector3(0, tall + 0.03, 0)
		player.global_position = _from.lerp(top, smoothstep(0.0, 0.6, k)) + dir * route.over * smoothstep(0.45, 1.0, k)
		if k >= 1.0:
			let_go()
		return
	# le manche se lit à l'écran : vers le haut monte, vers le bas descend, où que regarde la caméra
	var stick := Input.get_vector(&"vk_left", &"vk_right", &"vk_forward", &"vk_back") + player.touch_move if not player.hud.is_choosing() else Vector2.ZERO
	var want := clampf(-stick.y, -1.0, 1.0)
	if absf(want) < 0.15:
		want = 0.0
	if Input.is_action_just_pressed(&"vk_jump"):
		if want > 0.2:
			_leap = LEAP_TIME
			Sfx.play(player, &"esquive")
		elif _leap <= 0.0:
			let_go(2.2)
			return
	_leap -= delta
	speed = LEAP if _leap > 0.0 else move_toward(speed, want * SPEED, delta * 9.0)
	var before := up
	up += speed * delta
	if floorf(before / 0.45) != floorf(up / 0.45):
		Sfx.play(player, &"pas")
	player.global_position = foot + Vector3(0, up, 0) + _slide
	if up < 0.05:
		player.global_position.y = foot.y + 0.03
		let_go()
	elif up + HANDS * 0.72 > tall and speed > 0.0:
		_crest = 0.0
		_from = player.global_position
		player._knight.strike(&"hisse", 0.6 / CREST)
		Sfx.play(player, &"armure")
		player.camera.crest(foot + dir * 0.45 + Vector3(0, tall, 0))


func cresting() -> bool:
	return on() and _crest >= 0.0


## Mesure une paroi droite depuis le sol low, dans la direction dir. Vide si elle ne se grimpe pas.
## { pied, haut } : pied à 45 cm du mur, haut du mur dans le monde.
static func survey(space: PhysicsDirectSpaceState3D, low: Vector3, dir: Vector3, skip: Array[RID]) -> Dictionary:
	var ray := func(a: Vector3, b: Vector3) -> Dictionary: return space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1, skip))
	var first: Dictionary = ray.call(low + Vector3(0, 0.9, 0), low + Vector3(0, 0.9, 0) + dir * 2.4)
	if first.is_empty() or (first["normal"] as Vector3).dot(-dir) < 0.97:
		return {}
	var at: Vector3 = first["position"] - dir * 0.45
	var ground: Dictionary = ray.call(at + Vector3.UP * 0.05, at + Vector3.DOWN * 2.0)
	if ground.is_empty() or absf(ground["position"].y - low.y) > 0.35 or ground["normal"].y < 0.95:
		return {}
	var foot: Vector3 = ground["position"]
	var across := dir.cross(Vector3.UP)
	var top := 0.0
	for i in range(2, 36): # la face doit rester pleine et droite, sur toute la largeur du corps
		var y := i * 0.25
		var open := 0
		for x: float in [-0.35, 0.0, 0.35]:
			var a := foot + Vector3(0, y, 0) + across * x
			var h: Dictionary = ray.call(a, a + dir * 1.0)
			if h.is_empty():
				open += 1
			elif absf(a.distance_to(h["position"]) - 0.45) > 0.06:
				return {}
		if open == 3:
			top = y
			break
		if open:
			return {}
	if top < 2.25:
		return {}
	var land := landing(space, foot, dir, foot.y + top, skip)
	if land.is_empty() or land["haut"] < foot.y + top - 0.3:
		return {}
	var tall: float = land["haut"] - foot.y
	var body := CapsuleShape3D.new()
	body.radius = 0.32
	body.height = 1.7
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = body
	q.exclude = skip
	var y := 0.95
	while y < tall + 1.0: # le passage est libre jusqu'en haut
		q.transform.origin = foot + Vector3(0, y, 0)
		if not space.intersect_shape(q, 1).is_empty():
			return {}
		y += 0.4
	return { "pied": foot, "haut": foot.y + tall, "pas": land["pas"], "sol": land["sol"] }


## Au-dessus du rebord, rambarde comprise : { haut : point à franchir, pas : où il retombe devant le pied du mur, sol }.
static func landing(space: PhysicsDirectSpaceState3D, foot: Vector3, dir: Vector3, about: float, skip: Array[RID]) -> Dictionary:
	var high := -INF
	var body := CapsuleShape3D.new()
	body.radius = 0.36
	body.height = 1.75
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = body
	q.exclude = skip
	for i in 28:
		var d := 0.5 + i * 0.05
		var at := foot + dir * d
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, about + 0.45, at.z), Vector3(at.x, about - 1.6, at.z), 1, skip))
		if h.is_empty() or h["normal"].y < 0.95:
			continue
		var y: float = h["position"].y
		high = maxf(high, y)
		if d < 0.85 or high - y > 1.35:
			continue
		q.transform.origin = Vector3(at.x, y + 0.95, at.z)
		if space.intersect_shape(q, 1).is_empty():
			return { "haut": high, "pas": d, "sol": y }
	return {}
