class_name MissionCrowd
extends Node3D
## Groupe d'habitants : on peut s'y fondre. Immobile, ou en marche entre deux points.

var people: Array = []
var from := Vector3.ZERO
var to := Vector3.INF
var _t := 0.0
var _murmur := 0.0
var _bodies: Array[Being] = []


func _ready() -> void:
	position = from
	for i in people.size():
		var b := Being.new()
		b.kind = people[i]
		add_child(b)
		for l in b.find_children("*", "OmniLight3D", true, false):
			l.queue_free()
		var a := TAU * i / people.size() + 0.6
		b.position = Vector3(cos(a), 0, sin(a)) * (0.95 if to == Vector3.INF else 0.8)
		b.rotation.y = atan2(-cos(a), -sin(a)) # tournés les uns vers les autres
		b.gesture(&"talk_gesticulate" if i == 0 and to == Vector3.INF else &"idle_breathe")
		_bodies.append(b)


func _process(delta: float) -> void:
	if to != Vector3.INF:
		var long := from.distance_to(to)
		_t = fmod(_t + delta * 1.15 / long, 2.0)
		var k := _t if _t < 1.0 else 2.0 - _t
		position = from.lerp(to, k)
		var d := (to - from) * (1.0 if _t < 1.0 else -1.0)
		for b in _bodies:
			b.rotation.y = lerp_angle(b.rotation.y, atan2(d.x, d.z), 1.0 - exp(-delta * 4.0))
	_murmur -= delta
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p and _murmur <= 0.0 and p.global_position.distance_to(global_position) < 3.0 and (p._knight._drawn > 0.0 or p.velocity.slide(Vector3.UP).length() > 5.8):
		_murmur = 3.0 # une lame ou une course : les gens se retournent, et ça s'entend
		FortManager.noise(global_position, 8.0)
		for b in _bodies:
			b.gesture(&"talk_warn")


func holds(at: Vector3) -> bool:
	var d := at - global_position
	return absf(d.y) < 1.6 and d.slide(Vector3.UP).length() < float(MissionManager.rules["foule_rayon_m"])
