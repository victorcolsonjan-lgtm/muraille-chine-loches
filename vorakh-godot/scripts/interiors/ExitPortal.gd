class_name ExitPortal
extends Area3D
## Seuil de sortie. Émet used ; change de scène seulement si target_scene est renseignée.

signal used

var target_scene := ""


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if not body is Player:
		return
	used.emit()
	if target_scene != "" and is_inside_tree():
		get_tree().change_scene_to_file.call_deferred(target_scene)
