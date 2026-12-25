class_name Elia
extends Node3D
## Élia, la fille de Vaelen (models/elia.glb, sculptée par tools/blender_elia.py). Elle respire, sa lanterne éclaire. Visage vers +Z.

const CLOTH: PackedStringArray = ["cape", "robe", "cuir"]

var _model: Node3D
var _time := 0.0


func _ready() -> void:
	_model = (load("res://models/elia.glb") as PackedScene).instantiate()
	add_child(_model)
	for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D"):
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i).duplicate() as StandardMaterial3D
			if mat.resource_name in CLOTH:
				mat.normal_enabled = true
				mat.normal_texture = MaterialLibrary.texture("cuir_n" if mat.resource_name == "cuir" else "tissu_n")
				mat.normal_scale = 0.7
				mat.uv1_triplanar = true
				mat.uv1_scale = Vector3.ONE * 4.0
			m.set_surface_override_material(i, mat)
	var light := OmniLight3D.new()
	light.position = Vector3(-0.2, 0.48, 0.5)
	light.light_color = Color(1.0, 0.66, 0.34)
	light.light_energy = 0.25
	light.omni_range = 1.8
	add_child(light)


func _process(delta: float) -> void:
	_time += delta
	_model.scale.y = 1.0 + sin(_time * 1.9) * 0.004
	_model.rotation.z = sin(_time * 0.7) * 0.008
