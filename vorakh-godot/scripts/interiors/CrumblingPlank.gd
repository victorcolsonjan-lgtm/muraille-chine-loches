class_name CrumblingPlank
extends AnimatableBody3D
## Planche instable : tremble sous le poids, tombe, puis revient.

var size := Vector3(2.4, 0.22, 1.2)
var _home := Vector3.ZERO
var _busy := false


func _ready() -> void:
	sync_to_physics = false
	_home = position
	var col := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = size
	col.shape = form
	add_child(col)
	for i in 3:
		var m := MeshInstance3D.new()
		m.mesh = InteriorBuilder.unit_mesh("box")
		m.material_override = InteriorBuilder.plain_material(Color(0.34, 0.23, 0.14).darkened(0.12 * i))
		m.scale = Vector3(size.x * (1.0 - 0.05 * i), size.y, size.z / 3 - 0.05)
		m.position.z = (i - 1) * size.z / 3
		add_child(m)
	var sensor := Area3D.new()
	sensor.collision_layer = 0
	sensor.collision_mask = 2
	var zone := CollisionShape3D.new()
	var zone_form := BoxShape3D.new()
	zone_form.size = Vector3(size.x, 0.5, size.z)
	zone.shape = zone_form
	zone.position.y = 0.35
	sensor.add_child(zone)
	add_child(sensor)
	sensor.body_entered.connect(func(_body: Node3D) -> void: _crumble())


func _crumble() -> void:
	if _busy:
		return
	_busy = true
	var t := create_tween()
	for i in 8:
		t.tween_property(self, ^"rotation:z", 0.03 if i % 2 else -0.03, 0.11)
	t.tween_property(self, ^"position:y", _home.y - 14.0, 1.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_interval(2.0)
	t.tween_callback(func() -> void:
		position = _home
		rotation = Vector3.ZERO
		_busy = false)
