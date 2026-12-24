@tool
class_name MaterialUpgradeTool
extends Node
## Applique les matières du jeu à une scène déjà construite. À poser sous n'importe quel nœud, puis cocher `run`.
## Ne touche qu'à l'habillage des maillages : ni collisions, ni navigation, ni points d'attache. Le contrôle est automatique.

@export var target: NodePath = ^".."
@export_enum("neige", "interieur", "mines", "lave", "crypte", "ruines", "fantome", "celeste") var biome: String = "neige"
@export var run := false:
	set(value):
		if value and is_inside_tree():
			print(upgrade(get_node(target), StringName(biome)))

## Mots reconnus dans le nom de la matière, du maillage ou de sa texture.
const WORDS := {
	"mur": ["wall", "mur", "brick", "brique", "moellon"], "wood": ["wood", "bois", "plank", "planche", "poutre"],
	"iron": ["iron", "metal", "fer", "steel", "acier"], "gold": ["gold", "or_", "laiton", "brass"], "snow": ["snow", "neige"],
	"roche": ["rock", "roche", "cliff", "falaise"], "stone": ["stone", "pierre", "dalle", "floor", "sol"],
	"doux": ["plaster", "enduit", "roof", "toit", "cloth", "thatch"],
}


static func upgrade(root: Node, to_biome: StringName) -> Dictionary:
	var before := signature(root)
	var done := 0
	var kept := 0
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		var g := node as GeometryInstance3D
		if g.is_in_group(&"materiau_garde") or _is_body(g):
			kept += 1
			continue
		if g is MeshInstance3D and (g as MeshInstance3D).mesh:
			var mi := g as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				var old := mi.get_active_material(i) as BaseMaterial3D
				if _keeps(old):
					kept += 1
					continue
				if mi.material_override:
					mi.material_override = _swap(old, mi.name, to_biome)
				else:
					mi.set_surface_override_material(i, _swap(old, mi.name, to_biome))
				done += 1
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			var old := g.material_override as BaseMaterial3D
			if _keeps(old):
				kept += 1
			else:
				g.material_override = _swap(old, g.name, to_biome)
				done += 1
	return { "remplacées": done, "gardées": kept, "collisions_et_points_intacts": signature(root) == before }


## Verre, flammes, runes et shaders maison restent comme ils sont.
static func _keeps(m: BaseMaterial3D) -> bool:
	return m == null or m.emission_enabled or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED


## Un personnage est animé par un squelette, ou porte les points d'attache du gabarit.
static func _is_body(g: Node) -> bool:
	var n := g
	while n:
		if n is Skeleton3D or n is HumanoidMercenaryBuilder:
			return true
		n = n.get_parent()
	return false


static func _swap(old: BaseMaterial3D, title: String, to_biome: StringName) -> ShaderMaterial:
	return MaterialLibrary.decor(family_of(old, title), to_biome, old.albedo_color)


static func family_of(m: BaseMaterial3D, title: String) -> String:
	var text := (m.resource_name + " " + title + " " + (m.albedo_texture.resource_path.get_file() if m.albedo_texture else "")).to_lower()
	for family: String in WORDS:
		for word: String in WORDS[family]:
			if word in text:
				return family
	if m.metallic > 0.5:
		return "iron"
	return "stone"


## Empreinte de tout ce que l'outil n'a pas le droit de changer.
static func signature(root: Node) -> int:
	var parts: Array = []
	for type: String in ["CollisionShape3D", "CollisionPolygon3D", "NavigationRegion3D", "Marker3D", "BoneAttachment3D"]:
		for node in root.find_children("*", type, true, false):
			var n := node as Node3D
			parts.append([root.get_path_to(n), n.global_transform if n.is_inside_tree() else n.transform, (n as CollisionShape3D).shape.get_instance_id() if n is CollisionShape3D and (n as CollisionShape3D).shape else 0])
	return hash(parts)
