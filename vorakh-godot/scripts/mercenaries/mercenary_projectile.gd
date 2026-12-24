class_name MercenaryProjectile
extends Node3D
## Carreau d'arbalète (droit) ou bombe de cendre (en cloche, cercle au sol, puis nuage qui gêne la vue).

const BOLT_SPEED := 26.0
const BLAST := 2.6
const SMOKE := 6.0

var owner_: MercenaryAI
var damage := 10.0

var _bomb := false
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _dir := Vector3.ZERO
var _t := 0.0
var _time := 1.0
var _burst := false
var _returned := false
var _ring: MeshInstance3D
var _smoke: CPUParticles3D


static func bolt(by: MercenaryAI, from: Vector3, at: Vector3, hurt: float) -> MercenaryProjectile:
	var p := MercenaryProjectile.new()
	p._setup(by, from, at, hurt)
	p._dir = (at - from).normalized()
	p._mesh(Vector3(0.03, 0.03, 0.55), Color(1.0, 0.6, 0.3), 1.6)
	p.look_at(from + p._dir * 2.0)
	return p


static func bomb(by: MercenaryAI, from: Vector3, at: Vector3, hurt: float) -> MercenaryProjectile:
	var p := MercenaryProjectile.new()
	p._bomb = true
	p._setup(by, from, at, hurt)
	p._time = 1.05
	p._mesh(Vector3(0.17, 0.17, 0.17), Color(1.0, 0.45, 0.12), 3.0)
	p._ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = BLAST - 0.09
	torus.outer_radius = BLAST
	p._ring.mesh = torus
	p._ring.material_override = InteriorBuilder.glow_material(Color(1.0, 0.3, 0.1), 1.8)
	p._ring.top_level = true
	p.add_child(p._ring)
	p._ring.global_position = at + Vector3(0, 0.06, 0)
	p._ring.scale = Vector3(1, 0.3, 1)
	return p


func _setup(by: MercenaryAI, from: Vector3, at: Vector3, hurt: float) -> void:
	owner_ = by
	damage = hurt
	by.get_parent().add_child(self)
	add_to_group(&"mercenary_props")
	global_position = from
	_from = from
	_to = at


func _mesh(size: Vector3, color: Color, glow: float) -> void:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	m.mesh = box
	m.material_override = InteriorBuilder.glow_material(color, glow)
	add_child(m)


func _physics_process(delta: float) -> void:
	_t += delta
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		queue_free()
		return
	if _bomb:
		_fly_bomb(player, delta)
	else:
		_fly_bolt(player, delta)


func _fly_bolt(player: Player, delta: float) -> void:
	var next := global_position + _dir * BOLT_SPEED * delta
	var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, next, 1))
	if _returned:
		if is_instance_valid(owner_) and owner_.alive() and next.distance_to(owner_.global_position + Vector3(0, 1.1, 0)) < 0.8:
			owner_.take_hit(damage, player.global_position, 30.0)
			queue_free()
			return
	elif _near(global_position, next, player.global_position + Vector3(0, 1.0, 0)) < 0.55:
		var shooter: Ghost = owner_ if is_instance_valid(owner_) else null
		var out := player.take_hit(damage, _from, shooter)
		if out == &"parry" and shooter: # renvoyé à l'envoyeur
			_returned = true
			_dir = (shooter.global_position + Vector3(0, 1.1, 0) - global_position).normalized()
			return
		if out != &"dodge":
			queue_free()
			return
	global_position = next
	if not wall.is_empty() or _t > 2.5:
		queue_free()


static func _near(a: Vector3, b: Vector3, p: Vector3) -> float:
	return p.distance_to(Geometry3D.get_closest_point_to_segment(p, a, b))


func _fly_bomb(player: Player, _delta: float) -> void:
	if not _burst:
		var k := minf(_t / _time, 1.0)
		global_position = _from.lerp(_to, k) + Vector3(0, sin(k * PI) * 2.4, 0)
		if k >= 1.0:
			_explode(player)
		return
	var inside := player.global_position.distance_to(_to) < BLAST + 0.6
	if inside and _t < _time + SMOKE:
		player.slowed = maxf(player.slowed, 0.2)
		player.hud.campaign.ash = 1.0
	if _t > _time + SMOKE + 2.0:
		queue_free()


func _explode(player: Player) -> void:
	_burst = true
	_ring.visible = false
	(get_child(1) if get_child(0) == _ring else get_child(0)).visible = false
	global_position = _to
	player.combat.director.burst(_to + Vector3(0, 0.4, 0), Color(1.0, 0.45, 0.15), 60)
	Sfx.play(self, &"brise")
	if player.global_position.distance_to(_to) < BLAST:
		player.take_hit(damage, _to, null)
	_smoke = CPUParticles3D.new()
	_smoke.amount = 34
	_smoke.lifetime = 2.6
	_smoke.preprocess = 0.4
	_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_smoke.emission_sphere_radius = 1.7
	_smoke.gravity = Vector3(0, 0.25, 0)
	_smoke.initial_velocity_max = 0.5
	_smoke.scale_amount_min = 0.8
	_smoke.scale_amount_max = 1.7
	_smoke.mesh = QuadMesh.new()
	_smoke.material_override = _soot()
	add_child(_smoke)
	_smoke.position.y = 0.8
	get_tree().create_timer(SMOKE).timeout.connect(func() -> void:
		if is_instance_valid(_smoke):
			_smoke.emitting = false)


static var _soot_material: StandardMaterial3D


static func _soot() -> StandardMaterial3D:
	if _soot_material == null:
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(0.5, 0.0)
		g.gradient = Gradient.new()
		g.gradient.set_color(0, Color(0.16, 0.14, 0.13, 0.42))
		g.gradient.set_color(1, Color(0.16, 0.14, 0.13, 0.0))
		_soot_material = StandardMaterial3D.new()
		_soot_material.albedo_texture = g
		_soot_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_soot_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_soot_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	return _soot_material
