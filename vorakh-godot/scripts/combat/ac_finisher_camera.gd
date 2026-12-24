class_name ACFinisherCamera
extends Camera3D
## Caméra d'exécution : travelling court de profil, focale serrée, puis retour à la caméra du joueur.
## Elle a sa propre vue : rien à remettre en place dans celle du joueur si la scène est interrompue.

@export var finisher_fov: float = 44.0
@export var default_fov: float = 68.0

var _back: Camera3D
var _mid := Vector3.ZERO
var _side := Vector3.ZERO
var _t := 0.0
var _long := false


func _ready() -> void:
	top_level = true
	far = 420.0
	set_process(false)


func begin(attacker: Node3D, victim: Node3D, is_final: bool) -> void:
	_back = get_viewport().get_camera_3d() if not current else _back
	_mid = (attacker.global_position + victim.global_position) * 0.5 + Vector3(0, 1.15, 0)
	var line := (victim.global_position - attacker.global_position).slide(Vector3.UP)
	line = line.normalized() if line.length() > 0.05 else attacker.global_basis.z
	_side = line.cross(Vector3.UP)
	# du côté où se trouve déjà la caméra : pas de saut d'axe
	if _back and (_back.global_position - _mid).dot(_side) < 0.0:
		_side = -_side
	_side = (_side * 0.86 - line * 0.5).normalized()
	_long = is_final
	_t = 0.0
	fov = default_fov
	set_process(true)
	_place()
	make_current()


func _process(delta: float) -> void:
	_t += delta / maxf(Engine.time_scale, 0.05)
	_place()


func _place() -> void:
	var k := 1.0 - pow(1.0 - minf(_t / 0.5, 1.0), 3.0)
	fov = lerpf(default_fov, finisher_fov if _long else finisher_fov + 8.0, k)
	var swing := Basis(Vector3.UP, _t * (0.34 if _long else 0.2))
	var want := _mid + swing * _side * lerpf(4.0, 3.0 if _long else 2.7, k) + Vector3(0, lerpf(0.7, 0.25, k), 0)
	var ray := PhysicsRayQueryParameters3D.create(_mid, want, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		want = _mid.lerp(hit["position"], 0.88)
	if want.distance_to(_mid) > 0.3:
		look_at_from_position(want, _mid)


func finish() -> void:
	set_process(false)
	if current and is_instance_valid(_back):
		_back.make_current()
