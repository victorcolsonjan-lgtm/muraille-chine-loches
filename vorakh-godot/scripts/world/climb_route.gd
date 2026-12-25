class_name ClimbRoute
extends Node3D
## Une paroi qui se grimpe : pierres en saillie et bandes de tissu clair la signalent. +Z local : vers le mur.

var height := 3.0
## Distance du pied du mur au point où il retombe, par-dessus le rebord.
var over := 0.95


## Pose les prises dans les lots du décor. foot : au pied du mur, à 45 cm de lui.
## deep : épaisseur du contrefort à bâtir quand le mur ne se prête pas de lui-même.
func furnish(b: InteriorBuilder, foot: Vector3, yaw: float, tall: float, beyond := 0.95, deep := 0.0) -> void:
	position = foot
	rotation.y = yaw
	height = tall
	over = beyond
	var turn := Basis(Vector3.UP, yaw)
	if deep > 0.05:
		b.box(foot + turn * Vector3(0, tall / 2.0, 0.45 + deep / 2.0), Vector3(1.3, tall, deep), "stone", true, Vector3(0, yaw, 0))
		b.box(foot + turn * Vector3(0, 0.14, 0.45 + deep / 2.0), Vector3(1.5, 0.28, deep + 0.14), "trim", false, Vector3(0, yaw, 0))
	var n := ceili(tall / 0.42)
	for i in n:
		var y := 0.45 + i * (tall - 0.6) / maxf(1.0, n - 1)
		var x := (0.27 if i % 2 else -0.27) + b.rng.randf_range(-0.06, 0.06)
		b.box(foot + turn * Vector3(x, y, 0.40), Vector3(0.30, 0.10, 0.20), "trim", false, Vector3(0, yaw, b.rng.randf_range(-0.10, 0.10)))
		if i % 3 == 1:
			b.box(foot + turn * Vector3(x, y - 0.17, 0.425), Vector3(0.16, 0.26, 0.03), "bone", false, Vector3(0, yaw, 0))
	for x: float in [-0.5, 0.0, 0.5]:
		b.box(foot + turn * Vector3(x, tall + 0.02, 0.52), Vector3(0.40, 0.06, 0.22), "trim", false, Vector3(0, yaw, 0))


func _ready() -> void:
	add_to_group(&"climb_routes")


func toward() -> Vector3:
	return global_basis.z.slide(Vector3.UP).normalized()
