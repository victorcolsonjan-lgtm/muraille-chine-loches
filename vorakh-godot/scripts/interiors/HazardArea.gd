class_name HazardArea
extends Area3D
## Zone mortelle (lave, vide) : renvoie le joueur à son dernier point sûr.


static func make(size: Vector3, at := Vector3.ZERO) -> HazardArea:
	var area := HazardArea.new()
	area.position = at
	area.collision_layer = 0
	area.collision_mask = 2
	var col := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = size
	col.shape = form
	area.add_child(col)
	return area


func _ready() -> void:
	body_entered.connect(func(body: Node3D) -> void:
		if body.has_method(&"return_to_safety"):
			body.call_deferred(&"return_to_safety"))
