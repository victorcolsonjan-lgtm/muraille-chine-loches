class_name MissionAnchor
extends InteractableAnchor
## Point d'une mission : parler à quelqu'un, ou lire un indice posé dans le décor. Discret : il ne brille que de près.

var act: Callable
var clue: Dictionary = {}


func _ready() -> void:
	add_to_group(&"interactables")
	collision_layer = 0
	collision_mask = 0
	_body = Node3D.new()
	add_child(_body)
	_top = 0.85 if not clue.is_empty() else 2.35
	_hint = Node3D.new()
	_hint.position.y = _top
	add_child(_hint)
	accent = Color(0.75, 0.9, 1.0) if not clue.is_empty() else Color(1.0, 0.85, 0.5)
	_piece("gem", Vector3.ZERO, Vector3(0.09, 0.15, 0.09), accent, _hint, 2.4)
	_light = OmniLight3D.new()
	_light.light_color = accent
	_light.omni_range = 2.2
	_hint.add_child(_light)
	if clue.is_empty():
		return
	match clue["id"]:
		"ruban": _piece("box", Vector3(0, 0.05, 0), Vector3(0.5, 0.02, 0.07), Color(0.75, 0.16, 0.2), _body, 0.0, Vector3(0, 0.5, 0.05))
		"traces":
			for i in 5:
				_piece("box", Vector3(0.12 * (1 if i % 2 else -1), 0.02, 0.8 - i * 0.42), Vector3(0.13, 0.015, 0.3), Color(0.2, 0.2, 0.25), _body)
		"berceaux":
			for i in 3:
				_piece("prism", Vector3(-0.2 + i * 0.2, 0.12, 0), Vector3(0.34, 0.09, 0.34), Color(0.55, 0.44, 0.28), _body, 0.0, Vector3(0.1 * i, i, 0))
		"gant":
			_piece("box", Vector3(0, 0.05, 0), Vector3(0.16, 0.06, 0.2), Color(0.16, 0.1, 0.08), _body)
			for i in 4:
				_piece("box", Vector3(-0.06 + i * 0.04, 0.05, 0.15), Vector3(0.028, 0.04, 0.13), Color(0.16, 0.1, 0.08), _body, 0.0, Vector3(0.2, 0, 0))
		"outre":
			_piece("rock", Vector3(0, 0.16, 0), Vector3(0.5, 0.34, 0.36), Color(0.32, 0.2, 0.12), _body)
			for i in 5:
				_piece("prism", Vector3(0.3 + i * 0.28, 0.015, 0.05 * i), Vector3(0.2 - i * 0.02, 0.01, 0.2 - i * 0.02), Color(0.05, 0.04, 0.03), _body)
		"medaille":
			for i in 2:
				_piece("prism", Vector3(i * 0.16, 0.03, 0), Vector3(0.13, 0.02, 0.13), Color(0.78, 0.62, 0.3), _body, 0.4 * i)


func _process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group(&"player") as Node3D
	_hint.visible = label != "" and p != null and p.global_position.distance_to(global_position) < 7.0
	super(delta)


func refresh(_animated: bool) -> void:
	pass


func interact() -> bool:
	if label == "" or not act.is_valid():
		return false
	act.call()
	return true
