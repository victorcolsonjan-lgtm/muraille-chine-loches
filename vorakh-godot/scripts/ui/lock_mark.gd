class_name LockMark
extends Control
## Repère de la cible verrouillée et jauge de charge, dessinés sans masquer le combat.

var player: Player
var _pop := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	(func() -> void: player.combat.lock_on.changed.connect(func(_g: Ghost) -> void: _pop = 1.0)).call_deferred()


func _process(delta: float) -> void:
	_pop = move_toward(_pop, 0.0, delta * 4.0)
	queue_redraw()


func _draw() -> void:
	var c := player.combat
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if c.lock_on.on() and not cam.is_position_behind(c.lock_on.point()):
		var p := cam.unproject_position(c.lock_on.point())
		var r := 9.0 + 14.0 * _pop
		for i in 4:
			var d := Vector2.RIGHT.rotated(PI / 2.0 * i + _pop)
			draw_line(p + d * r, p + d * (r + 7.0), Color(1.0, 0.87, 0.6, 0.9), 2.5, true)
		draw_circle(p, 2.5, Color(1.0, 0.95, 0.85, 0.95))
	if c.state == ACCombatController.State.CHARGE:
		var at := Vector2(size.x / 2.0, size.y * 0.72)
		draw_arc(at, 20.0, -PI / 2.0, -PI / 2.0 + TAU, 40, Color(0, 0, 0, 0.4), 5.0, true)
		draw_arc(at, 20.0, -PI / 2.0, -PI / 2.0 + TAU * c.charge, 40, Color(1.0, 0.55, 0.2) if c.charge < 1.0 else Color(1.0, 0.95, 0.75), 5.0, true)
