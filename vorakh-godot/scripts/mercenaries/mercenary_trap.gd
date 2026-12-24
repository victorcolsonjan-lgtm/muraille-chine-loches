class_name MercenaryTrap
extends Node3D
## Mâchoire de fer posée par l'Arbalétrier : visible, s'arme en une seconde, ralentit et blesse légèrement.

const LIFE := 25.0

var _damage := 8.0
var _t := 0.0
var _teeth: Array[Node3D] = []
var _closed := -1.0


static func lay(by: MercenaryAI, at: Vector3) -> void:
	for old in by.get_tree().get_nodes_in_group(&"mercenary_traps"):
		if (old as Node3D).global_position.distance_to(at) < 2.0:
			return
	var t := MercenaryTrap.new()
	t._damage = by.data.damage * 0.4 * float(by.stats["dmg_mult"])
	by.get_parent().add_child(t)
	t.global_position = at
	t.add_to_group(&"mercenary_props")
	t.add_to_group(&"mercenary_traps")


func _ready() -> void:
	var iron := InteriorBuilder.plain_material(Color(0.16, 0.15, 0.14))
	for e: float in [-1.0, 1.0]:
		var jaw := Node3D.new()
		add_child(jaw)
		_teeth.append(jaw)
		for i in 7:
			var a := PI * (i + 0.5) / 7.0
			var tooth := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.045
			cone.height = 0.2
			cone.radial_segments = 6
			tooth.mesh = cone
			tooth.material_override = iron
			tooth.position = Vector3(cos(a) * 0.42, 0.08, sin(a) * 0.42 * e)
			jaw.add_child(tooth)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.38
	torus.outer_radius = 0.46
	ring.mesh = torus
	ring.material_override = InteriorBuilder.glow_material(Color(1.0, 0.25, 0.15), 0.9)
	ring.position.y = 0.03
	ring.scale.y = 0.4
	add_child(ring)


func _physics_process(delta: float) -> void:
	_t += delta
	if _closed >= 0.0:
		_closed += delta
		for i in 2:
			_teeth[i].rotation.x = minf(_closed * 14.0, 1.2) * (-1.0 if i else 1.0)
		if _closed > 1.6:
			queue_free()
		return
	if _t > LIFE:
		queue_free()
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if _t > 1.0 and player and player.horse == null and player.global_position.distance_to(global_position) < 0.6:
		_closed = 0.0
		if player.take_hit(_damage, global_position + Vector3(0.1, 0, 0), null) != &"dodge":
			player.slowed = 2.2
