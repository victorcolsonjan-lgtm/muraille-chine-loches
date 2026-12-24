@tool
extends Node3D
## Revue des 25 personnages, à ouvrir dans l'éditeur. Décocher `sculpted` montre l'ébauche en volumes simples.

@export var sculpted := true:
	set(value):
		sculpted = value
		for b in find_children("*", "HumanoidMercenaryBuilder", true, false):
			(b as HumanoidMercenaryBuilder).sculpted = value


func _ready() -> void:
	var names := HumanoidMercenaryBuilder.CHARACTERS.keys()
	for i in names.size():
		var b := HumanoidMercenaryBuilder.new()
		b.name = names[i]
		b.character = names[i]
		b.sculpted = sculpted
		b.position = Vector3((i % 9 - 4) * 1.7, 0, -(i / 9) * 2.6)
		add_child(b)
