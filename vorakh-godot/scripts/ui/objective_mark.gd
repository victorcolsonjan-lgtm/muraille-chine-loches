class_name ObjectiveMark
extends Control
## Le repère de quête : un losange posé sur chaque chose à atteindre, avec la distance du plus proche. Hors champ, il glisse
## au bord de l'écran et montre le côté. Il remplace les consignes écrites.

const GOLD := Color(1.0, 0.82, 0.5)

var player: Player
var points: Array[Vector3] = [] ## du plus proche au plus lointain
var place_name := "" ## le lieu où se trouve le but
var _scan := 0.0
var _alpha := 0.0


## La quête à suivre : celle qu'on a sous les pieds si elle est en cours, sinon la suivante de l'histoire.
static func quest(p: Player) -> StringName:
	var near := p.nearest_quest()
	return near if near != &"" and QuestManager.state_of(near) == QuestData.State.ACTIVE else Campaign.next_quest()


## Ce qu'il reste vraiment à toucher maintenant (les leurres n'y sont pas ; dans une suite, seulement le prochain).
static func anchors(id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	if id == &"":
		return out
	if QuestManager.state_of(id) != QuestData.State.ACTIVE:
		out.append(QuestManager.quests[id].trigger_anchor)
		return out
	var step := QuestManager.current_step(id)
	for t: StringName in step["targets"]:
		if step["type"] == "align" and QuestManager.align_position(id, t) == int(step["solution"][t]):
			continue
		if QuestManager.is_target(id, t):
			out.append(t)
	if step["type"] == "sequence":
		out = [step["targets"][QuestManager.sequence_at(id)]]
	return out


func look() -> void:
	points.clear()
	var id := quest(player)
	var wanted := anchors(id)
	var where := {}
	for a: InteractableAnchor in get_tree().get_nodes_in_group(&"interactables"):
		if a.quest_id == id and a.anchor_id in wanted:
			points.append(a.global_position + Vector3(0, a.top(), 0))
			var room: Node = a
			while room and not room is InteriorBase:
				room = room.get_parent()
			where[points[-1]] = [World.NAMES.get(room.monument_id, "") if room else "", a.global_position]
	var here := player.global_position
	points.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(here) < b.distance_squared_to(here))
	place_name = where[points[0]][0] if points else ""
	var trail := guide(player)
	if trail:
		trail.goal = where[points[0]][1] if points else Vector3.INF


static func guide(p: Player) -> GuidePath:
	var world := p.get_tree().get_first_node_in_group(&"world") as World if p else null
	return world.guide if world else null


## Mètres à marcher jusqu'au but (à vol d'oiseau si aucun chemin n'est connu).
func walk() -> float:
	if points.is_empty():
		return INF
	var trail := guide(player)
	return trail.length if trail and trail.length < INF else points[0].distance_to(player.global_position + Vector3(0, 1.2, 0))


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.3
		look()
	var calm := MissionManager.active == null and ACQuestDirector.hunters() == 0
	_alpha = move_toward(_alpha, 1.0 if calm else 0.25, delta * 2.0)
	queue_redraw()


## Où dessiner : [point de l'écran, au bord ?, direction].
func place(at: Vector3, cam: Camera3D) -> Array:
	var frame := Rect2(Vector2(70, 84), size - Vector2(140, 190))
	if player.hud.touch: # au bord, il reste au-dessus des pouces
		frame = Rect2(Vector2(70, 84), Vector2(size.x - 200, size.y * 0.36))
	var p := cam.unproject_position(at)
	var behind := cam.is_position_behind(at)
	if not behind and Rect2(Vector2(40, 60), size - Vector2(80, 130)).has_point(p):
		return [p, false, Vector2.ZERO]
	var c := frame.get_center()
	var way := (p - c) * (-1.0 if behind else 1.0)
	if behind: # derrière soi, le repère reste en bas, du bon côté
		way.y = absf(way.y) + size.y * 0.5
	way = way.normalized()
	var k := minf(frame.size.x * 0.5 / maxf(absf(way.x), 0.001), frame.size.y * 0.5 / maxf(absf(way.y), 0.001))
	return [c + way * k, true, way]


func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or player == null:
		return
	var font := get_theme_default_font()
	for i in mini(points.size(), 6):
		var gap := points[i].distance_to(player.global_position + Vector3(0, 1.2, 0))
		var spot := place(points[i], cam)
		if i > 0 and spot[1]:
			continue # au bord, un seul repère suffit
		var trail := guide(player)
		if i == 0 and spot[1] and trail and trail.length < INF: # hors champ : la flèche montre par où passer, pas à travers les murs
			var turn := place(trail.ahead() + Vector3(0, 1.0, 0), cam)
			if turn[1]:
				spot = turn
		var a := _alpha * clampf((gap - 1.8) / 1.5, 0.0, 1.0) * (1.0 if i == 0 else 0.6)
		if a < 0.02:
			continue
		var p: Vector2 = spot[0]
		var r := 11.0 if i == 0 else 8.0
		draw_colored_polygon(_gem(p, r + 3.0), Color(0, 0, 0, 0.55 * a))
		draw_colored_polygon(_gem(p, r), Color(GOLD, a))
		draw_colored_polygon(_gem(p, r * 0.45), Color(0.12, 0.07, 0.03, a))
		if spot[1]:
			var w: Vector2 = spot[2]
			draw_colored_polygon(PackedVector2Array([p + w * 28, p + w * 18 + w.orthogonal() * 7, p + w * 18 - w.orthogonal() * 7]), Color(GOLD, a))
		if i == 0:
			var rise := points[i].y - player.global_position.y - 2.2
			var said := "%d m%s" % [roundi(walk()), "  ▲" if rise > 2.5 else ("  ▼" if rise < -3.0 else "")]
			draw_string_outline(font, p + Vector2(-50, 32), said, HORIZONTAL_ALIGNMENT_CENTER, 100, 16, 5, Color(0, 0, 0, 0.85 * a))
			draw_string(font, p + Vector2(-50, 32), said, HORIZONTAL_ALIGNMENT_CENTER, 100, 16, Color(1, 0.95, 0.85, a))


static func _gem(c: Vector2, r: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(0, -r * 1.25), c + Vector2(r * 0.85, 0), c + Vector2(0, r * 1.25), c + Vector2(-r * 0.85, 0)])
