class_name Flame
extends Node3D
## Flamme à facettes et lumière vacillante, avec fumée facultative.

var _light: OmniLight3D
var _energy := 2.0
var _tongues: Array[MeshInstance3D] = []
var _time := randf() * 20.0


func setup(size: float, color: Color, smoke: bool) -> void:
	for i in 4:
		var m := MeshInstance3D.new()
		m.mesh = InteriorBuilder.unit_mesh("cone")
		m.material_override = InteriorBuilder.glow_material(color.lerp(Color(1.0, 0.86, 0.45), 0.25 * i), 2.6)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := i * TAU / 3
		m.position = Vector3(cos(a), 0, sin(a)) * (0.16 if i < 3 else 0.0) * size + Vector3(0, (0.3 if i < 3 else 0.45) * size, 0)
		m.scale = Vector3(0.36, 0.7 if i < 3 else 1.1, 0.36) * size
		add_child(m)
		_tongues.append(m)
	_energy = 4.6 + size * 2.4
	_light = OmniLight3D.new()
	_light.light_color = color.lerp(Color.WHITE, 0.15)
	_light.omni_range = 9.0 + size * 5.5
	_light.omni_attenuation = 1.2
	_light.position.y = 0.7 * size
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 45.0
	add_child(_light)
	if smoke:
		var p := CPUParticles3D.new()
		p.amount = 22
		p.lifetime = 5.0
		p.preprocess = 5.0
		p.mesh = InteriorBuilder.unit_mesh("rock")
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.3, 0.28, 0.28, 0.22)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		p.material_override = m
		p.direction = Vector3.UP
		p.spread = 9.0
		p.gravity = Vector3(0.15, 0.25, 0)
		p.initial_velocity_min = 1.0 * size
		p.initial_velocity_max = 1.7 * size
		p.scale_amount_min = 0.5 * size
		p.scale_amount_max = 1.5 * size
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 0.9))
		fade.set_color(1, Color(1, 1, 1, 0))
		p.color_ramp = fade
		p.position.y = size
		add_child(p)


func _process(delta: float) -> void:
	_time += delta
	_light.light_energy = _energy * (0.88 + 0.12 * sin(_time * 9.0) * sin(_time * 5.3))
	for i in _tongues.size():
		_tongues[i].scale.y = _tongues[i].scale.x * (2.2 + 0.6 * sin(_time * (7.0 + i) + i * 2.0))
		_tongues[i].rotation.y = _time * (1.0 + i * 0.3)
