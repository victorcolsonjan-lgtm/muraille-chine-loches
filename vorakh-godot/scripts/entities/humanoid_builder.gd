@tool
class_name HumanoidMercenaryBuilder
extends Node3D
## Un même gabarit pour tous les personnages : Vaelen, les six mercenaires, les douze entités et les six spectres.
## Il pose sur chacun HeadSocket, HandSocket_R, HandSocket_L et OverheadHudAnchor, à l'endroit exact du corps.
## Dans l'éditeur : choisir `character`. `sculpted` décoché montre l'ébauche en volumes simples, aux mêmes mesures.
## Le personnage regarde +Z : sa droite est donc du côté des X négatifs.

const CHARACTERS := {
	"vaelen": "res://models/vaelen.glb",
	"ecorcheur": "res://models/mercs/ecorcheur.glb", "avantgarde": "res://models/mercs/avantgarde.glb",
	"arbaletrier": "res://models/mercs/arbaletrier.glb", "massacreur": "res://models/mercs/massacreur.glb",
	"duelliste": "res://models/mercs/duelliste.glb", "alchimiste": "res://models/mercs/alchimiste.glb",
	"automate": "res://models/etres/automate.glb", "erudit": "res://models/etres/erudit.glb", "heraut": "res://models/etres/heraut.glb",
	"horloge": "res://models/etres/horloge.glb", "observateur": "res://models/etres/observateur.glb", "penitent": "res://models/etres/penitent.glb",
	"porteur": "res://models/etres/porteur.glb", "scribe": "res://models/etres/scribe.glb", "souverain": "res://models/etres/souverain.glb",
	"tisserande": "res://models/etres/tisserande.glb", "tour": "res://models/etres/tour.glb", "voyant": "res://models/etres/voyant.glb",
	"neige": "res://models/etres/neige.glb", "mineur": "res://models/etres/mineur.glb", "banshee": "res://models/etres/banshee.glb",
	"revenant": "res://models/etres/revenant.glb", "braises": "res://models/etres/braises.glb", "ciel": "res://models/etres/ciel.glb",
}
## Couleurs et carrure données pour les trois premiers archétypes ; les autres sont mesurées sur le corps sculpté.
const PROFILES := {
	"massacreur": { "torso_w": 0.24, "shoulder_x": 0.34, "skin": Color(0.76, 0.56, 0.48), "cloth": Color(0.24, 0.17, 0.13), "trim": Color(0.18, 0.12, 0.09), "mask": Color(0.76, 0.56, 0.48) },
	"duelliste": { "torso_w": 0.16, "shoulder_x": 0.24, "skin": Color(0.72, 0.58, 0.52), "cloth": Color(0.36, 0.10, 0.10), "trim": Color(0.20, 0.14, 0.11), "mask": Color(0.86, 0.84, 0.79) },
	"ecorcheur": { "torso_w": 0.17, "shoulder_x": 0.25, "skin": Color(0.66, 0.52, 0.45), "cloth": Color(0.24, 0.23, 0.18), "trim": Color(0.16, 0.13, 0.10), "mask": Color(0.20, 0.19, 0.16) },
}
const HOODED := ["ecorcheur", "arbaletrier", "penitent", "erudit", "tisserande", "neige", "banshee"]
const LANTERNS := ["ecorcheur", "alchimiste", "porteur", "mineur"]
const HAND_REACH := 0.62

@export_enum("vaelen", "ecorcheur", "avantgarde", "arbaletrier", "massacreur", "duelliste", "alchimiste", "automate", "erudit", "heraut", "horloge", "observateur", "penitent", "porteur", "scribe", "souverain", "tisserande", "tour", "voyant", "neige", "mineur", "banshee", "revenant", "braises", "ciel") var character: String = "duelliste":
	set(value):
		character = value
		_refresh()
@export var sculpted := true:
	set(value):
		sculpted = value
		_refresh()
@export_range(0.5, 2.0, 0.01) var height_scale := 1.0:
	set(value):
		height_scale = value
		_refresh()
@export var rebuild_now := false:
	set(value):
		if value:
			_refresh()

var _rig: Node3D


func _ready() -> void:
	rebuild()


func _refresh() -> void:
	if is_inside_tree():
		rebuild()


func rebuild() -> void:
	if is_instance_valid(_rig):
		remove_child(_rig) # sans attendre queue_free, sinon le nouveau gabarit change de nom
		_rig.queue_free()
	_rig = Node3D.new()
	_rig.name = "HumanoidRig"
	add_child(_rig)
	var model := (load(CHARACTERS[character]) as PackedScene).instantiate() as Node3D
	if sculpted:
		_rig.add_child(model)
		_paint(model)
		equip(_rig, model)
	else:
		_draft(PROFILES[character] if PROFILES.has(character) else measure(model))
		model.free()
	_rig.scale = Vector3.ONE * height_scale


## Matières de la bibliothèque ; les spectres prennent leur shader de brume.
func _paint(model: Node3D) -> void:
	var skinned := model.find_child("Skeleton3D", true, false) != null
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var source := m.mesh.surface_get_material(i) as StandardMaterial3D
			if Being.GHOSTS.has(character):
				m.set_surface_override_material(i, MaterialLibrary.spirit(Being.GHOSTS[character], 0.96 if character == "revenant" else 0.84, 0.9 if source.resource_name == "lueur" else 0.0, m.position.y))
			else:
				m.set_surface_override_material(i, MaterialLibrary.body(source, 0.95 if skinned else 0.44, not skinned))


# ---------------- points d'attache

## Pose les quatre points sur un corps et les renvoie : { head, hand_r, hand_l, hud }.
static func equip(rig: Node3D, model: Node3D) -> Dictionary:
	var out := {}
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton:
		for q: Array in [["head", "HeadSocket", "tete"], ["hand_r", "HandSocket_R", "mainD"], ["hand_l", "HandSocket_L", "mainG"]]:
			var socket := BoneAttachment3D.new()
			socket.name = q[1]
			skeleton.add_child(socket)
			socket.bone_name = q[2]
			out[q[0]] = socket
	else:
		var trunk := model.find_child("corps", true, false) as MeshInstance3D
		for q: Array in [["head", "HeadSocket", "tete"], ["hand_r", "HandSocket_R", "brasD"], ["hand_l", "HandSocket_L", "brasG"]]:
			var part := model.find_child(q[2], true, false) as MeshInstance3D
			var on := part if part else trunk
			var socket := Marker3D.new()
			socket.name = q[1]
			on.add_child(socket)
			var centre := on.mesh.get_aabb().get_center()
			# la main est au bout du bras : dans l'axe de la pièce, à longueur de bras de l'épaule
			socket.position = centre if q[0] == "head" or part == null else centre.normalized() * minf(HAND_REACH, centre.length() * 2.0)
			out[q[0]] = socket
	var hud := Marker3D.new()
	hud.name = "OverheadHudAnchor"
	rig.add_child(hud)
	hud.position.y = maxf(2.15, top_of(model) + 0.28)
	out["hud"] = hud
	return out


## Sommet du corps, coiffe comprise, dans le repère du modèle.
static func top_of(model: Node3D) -> float:
	var top := 0.0
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if m.name != &"Epee":
			top = maxf(top, (_to_root(m, model) * m.mesh.get_aabb()).end.y)
	return top


static func _to_root(node: Node3D, root: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var at := node
	while at:
		if at is Skeleton3D and node is MeshInstance3D and (node as MeshInstance3D).skin:
			t = Transform3D.IDENTITY # sommets déjà exprimés dans le repère du squelette
		t = at.transform * t
		if at == root:
			break
		at = at.get_parent() as Node3D
	return t


## Carrure et couleurs moyennes lues sur le corps sculpté, pour l'ébauche.
static func measure(model: Node3D) -> Dictionary:
	var bands := { "skin": [1.6, 1.85], "cloth": [1.05, 1.5], "trim": [0.1, 0.6] }
	var sums := { "skin": Vector3.ZERO, "cloth": Vector3.ZERO, "trim": Vector3.ZERO }
	var counts := { "skin": 0, "cloth": 0, "trim": 0 }
	var wide: Array[float] = []
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var t := _to_root(m, model)
		for i in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(i)
			var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if a[Mesh.ARRAY_COLOR] == null:
				continue
			var colors: PackedColorArray = a[Mesh.ARRAY_COLOR]
			for k in range(0, points.size(), 7):
				var p := t * points[k]
				for band: String in bands:
					if p.y > bands[band][0] and p.y < bands[band][1]:
						sums[band] += Vector3(colors[k].r, colors[k].g, colors[k].b)
						counts[band] += 1
				if p.y > 1.15 and p.y < 1.35 and absf(p.x) < 0.4:
					wide.append(absf(p.x))
	wide.sort()
	var half := clampf(wide[wide.size() / 2] if wide.size() else 0.17, 0.14, 0.26)
	var out := { "torso_w": half, "shoulder_x": half + 0.09 }
	for band: String in bands:
		var c: Vector3 = sums[band] / maxf(1.0, counts[band])
		out[band] = Color(c.x, c.y, c.z)
	out["mask"] = out["skin"]
	return out


# ---------------- ébauche en volumes simples

func _draft(profile: Dictionary) -> void:
	var skin := _mat(profile["skin"], 0.65, 0.0)
	var cloth := _mat(profile["cloth"], 0.85, 0.0)
	var trim := _mat(profile["trim"], 0.75, 0.05)
	var metal := _mat(Color(0.32, 0.34, 0.38), 0.35, 0.85)
	var bare := character == "massacreur"
	_capsule(_rig, "Pelvis", Vector3(0, 0.96, 0), 0.13, 0.34, cloth).rotation_degrees.z = 90.0
	_capsule(_rig, "Torso", Vector3(0, 1.28, 0), profile["torso_w"], 0.56, skin if bare else cloth)
	_cylinder(_rig, "Belt", Vector3(0, 1.02, 0), 0.185, 0.195, 0.09, trim)
	_capsule(_rig, "Neck", Vector3(0, 1.56, 0), 0.068, 0.2, skin)
	if not bare:
		_cylinder(_rig, "CoatSkirt", Vector3(0, 0.78, 0), 0.19, 0.32, 0.5, cloth)
	var head := Node3D.new()
	head.name = "HeadSocket"
	head.position = Vector3(0, 1.72, 0)
	_rig.add_child(head)
	_sphere(head, "Head", Vector3.ZERO, Vector3(0.105, 0.14, 0.12), skin)
	if bare:
		_box(head, "Mohawk", Vector3(0, 0.14, -0.01), Vector3(0.05, 0.08, 0.16), trim)
		_sphere(_rig, "RightPauldron", Vector3(-0.34, 1.48, 0), Vector3(0.17, 0.13, 0.16), metal)
	elif character == "duelliste":
		_box(head, "Mask", Vector3(0, 0, 0.095), Vector3(0.15, 0.17, 0.06), _mat(profile["mask"], 0.55, 0.05))
		_cylinder(head, "HatBrim", Vector3(0, 0.11, 0), 0.28, 0.28, 0.03, trim)
		_cylinder(head, "HatCrown", Vector3(0, 0.18, 0), 0.13, 0.16, 0.14, trim)
	elif character in HOODED:
		_sphere(head, "Hood", Vector3(0, 0.04, -0.045), Vector3(0.15, 0.18, 0.16), cloth)
		_cylinder(_rig, "Collar", Vector3(0, 1.49, 0), 0.16, 0.29, 0.16, cloth)
	for side: float in [-1.0, 1.0]:
		var right := side < 0.0
		var tag := "R" if right else "L"
		_capsule(_rig, "Thigh_" + tag, Vector3(side * 0.11, 0.72, 0), 0.095, 0.5, cloth)
		_capsule(_rig, "Shin_" + tag, Vector3(side * 0.11, 0.34, 0), 0.075, 0.46, trim)
		_box(_rig, "Boot_" + tag, Vector3(side * 0.11, 0.08, 0.05), Vector3(0.13, 0.16, 0.26), trim)
		var x: float = profile["shoulder_x"]
		_capsule(_rig, "UpperArm_" + tag, Vector3(side * x, 1.32, 0), 0.072, 0.4, skin if bare else cloth).rotation_degrees.z = side * 12.0
		_capsule(_rig, "Forearm_" + tag, Vector3(side * (x + 0.05), 1.03, 0.06), 0.062, 0.36, trim).rotation_degrees.x = -18.0
		var hand := Marker3D.new()
		hand.name = "HandSocket_" + tag
		hand.position = Vector3(side * (x + 0.07), 0.86, 0.14)
		_rig.add_child(hand)
		_sphere(hand, "Hand", Vector3.ZERO, Vector3(0.055, 0.065, 0.07), skin)
		if right:
			_box(hand, "Weapon", Vector3(0, -0.02, 0.34), Vector3(0.025, 0.06, 0.65), metal)
		elif character in LANTERNS:
			var glow := _mat(Color(1.0, 0.72, 0.35), 0.2, 0.0)
			glow.emission_enabled = true
			glow.emission = glow.albedo_color
			glow.emission_energy_multiplier = 2.5
			_sphere(hand, "Lantern", Vector3(0, -0.14, 0.06), Vector3(0.07, 0.09, 0.07), glow)
	var hud := Marker3D.new()
	hud.name = "OverheadHudAnchor"
	hud.position = Vector3(0, 2.15, 0)
	_rig.add_child(hud)


func _mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


func _add(parent: Node3D, title: String, at: Vector3, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = title
	mi.position = at
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _capsule(parent: Node3D, title: String, at: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = maxf(height, radius * 2.0)
	return _add(parent, title, at, mesh, mat)


func _cylinder(parent: Node3D, title: String, at: Vector3, top: float, bottom: float, height: float, mat: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	return _add(parent, title, at, mesh, mat)


func _box(parent: Node3D, title: String, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add(parent, title, at, mesh, mat)


func _sphere(parent: Node3D, title: String, at: Vector3, radii: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	var mi := _add(parent, title, at, mesh, mat)
	mi.scale = radii
	return mi
