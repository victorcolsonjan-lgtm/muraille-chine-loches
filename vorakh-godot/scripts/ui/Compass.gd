class_name Compass
extends Control
## Boussole : points cardinaux, objectif en cours, mercenaires sur la piste, et jauge de prime en dessous.

const WIDE := 230.0
const SPAN := 1.35 # demi-angle visible, en radians

var player: Player
var _target := Vector3.INF
var _scan := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_CENTER_TOP)


func _process(delta: float) -> void:
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.5
		_target = _objective()
	queue_redraw()


## Ancre utile la plus proche de la quête obligatoire suivante.
func _objective() -> Vector3:
	var quest := Campaign.next_quest()
	var best := Vector3.INF
	if quest == &"" or player == null:
		return best
	for a: InteractableAnchor in get_tree().get_nodes_in_group(&"interactables"):
		if a.quest_id == quest and QuestManager.is_target(quest, a.anchor_id):
			if best == Vector3.INF or a.global_position.distance_to(player.global_position) < best.distance_to(player.global_position):
				best = a.global_position
	return best


func _x(at: Vector3) -> float:
	var to := at - player.global_position
	return _angle(atan2(-to.x, -to.z))


func _angle(yaw: float) -> float:
	return -wrapf(yaw - player.rotation.y, -PI, PI) / SPAN * WIDE


func _draw() -> void:
	if player == null:
		return
	var font := get_theme_default_font()
	draw_line(Vector2(-WIDE, 34), Vector2(WIDE, 34), Color(1, 1, 1, 0.28), 1.5)
	for i in 16:
		var x := _angle(-i * TAU / 16.0)
		if absf(x) > WIDE:
			continue
		var fade := 1.0 - pow(absf(x) / WIDE, 3.0)
		if i % 4 == 0:
			draw_string_outline(font, Vector2(x - 20, 30), ["N", "E", "S", "O"][i / 4], HORIZONTAL_ALIGNMENT_CENTER, 40, 17, 5, Color(0, 0, 0, 0.7 * fade))
			draw_string(font, Vector2(x - 20, 30), ["N", "E", "S", "O"][i / 4], HORIZONTAL_ALIGNMENT_CENTER, 40, 17, Color(1, 1, 1, 0.9 * fade))
		else:
			draw_line(Vector2(x, 28), Vector2(x, 34), Color(1, 1, 1, 0.4 * fade), 1.5)
	if _target != Vector3.INF:
		var x := clampf(_x(_target), -WIDE, WIDE)
		draw_colored_polygon(PackedVector2Array([Vector2(x, 38), Vector2(x + 7, 46), Vector2(x, 54), Vector2(x - 7, 46)]), Color(1.0, 0.82, 0.5))
		var away := "%d m" % roundi(_target.distance_to(player.global_position))
		draw_string_outline(font, Vector2(x - 30, 70), away, HORIZONTAL_ALIGNMENT_CENTER, 60, 13, 4, Color(0, 0, 0, 0.8))
		draw_string(font, Vector2(x - 30, 70), away, HORIZONTAL_ALIGNMENT_CENTER, 60, 13, Color(1.0, 0.9, 0.7))
	var f := FortManager.fort_at(player.global_position, 3.0) # objectifs repérés du fort, une fois observé
	if f and f.save["observe"] and f.state != Fort.State.LIBERE:
		var marks: Array = []
		for g in f.guards:
			if is_instance_valid(g) and g.alive() and g.role == &"capitaine":
				marks.append([g.global_position, Color(1.0, 0.45, 0.35)])
		for q in f.props:
			if q.label != "" and q._hint.visible and not q.kind == &"guet":
				marks.append([q.global_position, Color(1.0, 0.85, 0.5) if q.kind != f.alarm.kind else Color(1.0, 0.6, 0.3)])
		for q: Array in marks:
			var x := _x(q[0])
			if absf(x) < WIDE:
				draw_circle(Vector2(x, 34), 5.0, Color(0, 0, 0, 0.6))
				draw_circle(Vector2(x, 34), 3.4, q[1])
	var mission := MissionManager.mark()
	if mission != Vector3.INF: # mission vivante : un anneau clair
		draw_arc(Vector2(clampf(_x(mission), -WIDE, WIDE), 46), 5.5, 0, TAU, 20, Color(0.75, 0.9, 1.0), 2.4, true)
	for m in MercenaryManager.trackers():
		var x := clampf(_x(m.global_position), -WIDE, WIDE)
		var c := Color(1.0, 0.2, 0.15) if m.hunting() else Color(1.0, 0.55, 0.2)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 8, 6), Vector2(x + 8, 6), Vector2(x, 20)]), c)
		draw_circle(Vector2(x, 4), 4.5, c)
	if MercenaryManager.bounty > 0.5: # prime : cinq crans
		for i in 5:
			var r := Rect2(-72 + i * 29, 80, 26, 5)
			draw_rect(r, Color(0, 0, 0, 0.55))
			var part := clampf(MercenaryManager.bounty / MercenaryManager.STEP - i, 0.0, 1.0)
			draw_rect(Rect2(r.position, Vector2(r.size.x * part, 5)), Color(0.95, 0.25, 0.16) if part >= 1.0 else Color(0.75, 0.45, 0.2))
