class_name Lift
extends Node3D
## Monte-charge : part quand le joueur y monte, redescend quand il l'a quitté.

var platform: Node3D
var top := 15.0
var _bottom := 0.0
var _sensor := Area3D.new()
var _wait := 0.0


func _ready() -> void:
	_bottom = platform.position.y
	_sensor.collision_layer = 0
	_sensor.collision_mask = 2
	var col := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = Vector3(1.6, 1.6, 1.6)
	col.shape = form
	col.position.y = 0.95
	_sensor.add_child(col)
	platform.add_child(_sensor)


func _physics_process(delta: float) -> void:
	var loaded := _sensor.has_overlapping_bodies()
	_wait = 1.0 if loaded and is_equal_approx(platform.position.y, _bottom) and _wait <= 0.0 else _wait - delta
	var goal := top if loaded else _bottom
	if not loaded and _wait > -2.0:
		return
	if loaded and _wait > 0.0:
		return
	platform.position.y = move_toward(platform.position.y, goal, delta * 3.2)
