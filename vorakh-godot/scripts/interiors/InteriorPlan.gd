class_name InteriorPlan
extends RefCounted
## Plan d'un monument : volumes, ancres, ambiance, et réaction du lieu à la quête.
## L'entrée est toujours sur +Z et on avance vers -Z. Le seuil extérieur est à l'origine du plan.


func build(_b: InteriorBuilder) -> void:
	pass


## { "pos": Vector3, "yaw": float }
func spawn() -> Dictionary:
	return { "pos": Vector3(0, 0.1, 8), "yaw": 0.0 }


func exit_position() -> Vector3:
	return Vector3(0, 1.5, 16)


## [ { "id", "pos", "yaw", "label", "look", "accent", "note" } ]
func anchors() -> Array[Dictionary]:
	return []


## sky, ambient, ambient_energy, fog, fog_density, volumetric, sun, sun_energy, sun_rot, exposure
func mood() -> Dictionary:
	return {}


## Boîte (repère local) dans laquelle l'ambiance du lieu remplace celle du dehors.
func bounds() -> AABB:
	return AABB(Vector3(-10, -1, -30), Vector3(20, 20, 30))


## Trajet d'une présence qui hante le lieu (vide : personne).
func patrol() -> Array[Vector3]:
	return []


## Met le lieu dans l'état voulu. animated est faux au chargement.
func apply(_room: InteriorBase, _state: QuestData.State, _step: int, _choice: StringName, _animated: bool) -> void:
	pass
