class_name WanderingSpirit
extends CharacterBody3D
## Présence paisible qui parcourt le lieu avec la navigation. Modèle de départ pour un PNJ ou un ennemi.

var route: Array[Vector3] = []
var _agent := NavigationAgent3D.new()
var _index := 0
var _wait := 1.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	_agent.path_desired_distance = 0.7
	_agent.target_desired_distance = 1.0
	add_child(_agent)
	position = route[0]
	var ghost := StandardMaterial3D.new()
	ghost.albedo_color = Color(0.55, 0.75, 1.0, 0.32)
	ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost.emission_enabled = true
	ghost.emission = Color(0.35, 0.6, 1.0)
	ghost.emission_energy_multiplier = 0.7
	for q: Array in [["cone", Vector3(0, 0.95, 0), Vector3(0.9, 1.7, 0.7)], ["rock", Vector3(0, 1.75, 0), Vector3(0.36, 0.42, 0.36)], ["cone", Vector3(0, 1.98, -0.05), Vector3(0.5, 0.45, 0.5)]]:
		var m := MeshInstance3D.new()
		m.mesh = InteriorBuilder.unit_mesh(q[0])
		m.position = q[1]
		m.scale = q[2]
		m.material_override = ghost
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or route.is_empty():
		return
	if NavigationServer3D.map_get_iteration_id(_agent.get_navigation_map()) == 0:
		return
	_agent.target_position = get_parent_node_3d().to_global(route[_index])
	if _agent.is_navigation_finished():
		_index = (_index + 1) % route.size()
		_wait = 2.5
		return
	var next := _agent.get_next_path_position()
	var dir := next - global_position
	if dir.length() > 0.05:
		velocity = dir.normalized() * 1.3
		global_position += velocity * delta
		if Vector2(dir.x, dir.z).length() > 0.1:
			rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), delta * 4.0)
