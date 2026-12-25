class_name WarAxe
extends Node3D
## Hache de guerre wpn_axe_war_darkfantasy_01 (72 cm) : trois niveaux de détail, une matière PBR 2K.
## Origine : prise de la main droite. +Z vers la tête, +Y vers le tranchant, -Y vers le bec de corbin, -X côté dos (anneaux).

const HEAD := 0.435 # haut du fer
const BUTT := -0.285 # bas de l'anneau
const GRAB := 0.16 # bois nu, sous les attelles : là où la main la saisit au dos
const RINGS: Array[float] = [0.302, 0.048] # hauteur des deux passants du harnais
const EDGE := Vector3(0, 0.13, 0.33) # milieu du tranchant
const BEAK := Vector3(0, -0.112, 0.362) # pointe du bec
## Distance où chaque niveau commence, en mètres.
const LOD: Array[float] = [0.0, 9.0, 24.0]

static var _material: ORMMaterial3D


static func material() -> ORMMaterial3D:
	if _material == null:
		_material = ORMMaterial3D.new()
		_material.albedo_texture = MaterialLibrary.texture("hache_c")
		_material.albedo_color = Color(0.72, 0.72, 0.73)
		_material.orm_texture = MaterialLibrary.texture("hache_orm")
		_material.normal_enabled = MaterialLibrary.quality() > 0
		_material.normal_texture = MaterialLibrary.texture("hache_n")
		_material.ao_light_affect = 0.4
		_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _material


func _init() -> void:
	var kit := preload("res://models/hache.glb").instantiate() as Node3D
	for i in 3:
		var mesh := kit.find_child("Hache_LOD%d" % i) as MeshInstance3D
		mesh.get_parent().remove_child(mesh)
		mesh.owner = null
		mesh.set_surface_override_material(0, material())
		mesh.visibility_range_begin = LOD[i]
		mesh.visibility_range_end = LOD[i + 1] if i < 2 else 0.0
		add_child(mesh)
	kit.free()
