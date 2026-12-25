class_name GuidePath
extends Node3D
## La traînée dorée : au sol, du héros jusqu'à la prochaine chose à faire, par les vraies portes et les vrais escaliers.
## Devant lui, une lueur vole et le conduit ; sur le but, une colonne de lumière dépasse des toits.
## Elle a sa propre carte de navigation, qui recoud les lieux au passage des portes ; celle des ennemis ne change pas.

const STEP := 1.5 ## un repère tous les…
const COUNT := 22
const SEAM := 1.1 ## écart comblé entre deux lieux, à une porte
const COLOR := Color(1.0, 0.56, 0.05)

var player: Player
var way := PackedVector3Array() ## du héros au but
var length := INF ## mètres à marcher ; INF si aucun chemin
var goal := Vector3.INF
var _map := RID()
var _parts := {} # région du jeu -> [région de guidage, nombre de polygones]
var _dots := MultiMeshInstance3D.new()
var _wisp := MeshInstance3D.new()
var _beam := MeshInstance3D.new()
var _spots: Array[Transform3D] = []
var _wait := 0.0
var _show := 0.0
var _time := 0.0


func _ready() -> void:
	_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_map, 0.2)
	NavigationServer3D.map_set_cell_height(_map, 0.1)
	NavigationServer3D.map_set_edge_connection_margin(_map, SEAM)
	NavigationServer3D.map_set_active(_map, true)
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_colors = true
	mesh.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 300, 800))
	mesh.mesh = _chevron()
	mesh.instance_count = COUNT
	mesh.visible_instance_count = 0
	_dots.multimesh = mesh
	_dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dots.top_level = true
	_dots.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 300, 800))
	add_child(_dots)
	var glow := QuadMesh.new()
	glow.size = Vector2(1.5, 1.5)
	_wisp.mesh = glow
	_wisp.material_override = _light("float d = length(UV - 0.5) * 2.0; float k = smoothstep(0.24, 0.14, d) + 0.75 * pow(max(0.0, 1.0 - d), 2.2);", true)
	var column := QuadMesh.new()
	column.size = Vector2(1.3, 34)
	column.center_offset = Vector3(0, 17, 0)
	_beam.mesh = column
	_beam.material_override = _light("float k = pow(max(0.0, 1.0 - abs(UV.x - 0.5) * 2.0), 1.6) * (0.25 + 0.75 * UV.y) * (0.75 + 0.25 * sin(UV.y * 40.0 + TIME * 3.0));", false)
	for m: MeshInstance3D in [_wisp, _beam]:
		m.top_level = true
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


func _exit_tree() -> void:
	for p: Array in _parts.values():
		NavigationServer3D.free_rid(p[0])
	_parts.clear()
	if _map.is_valid():
		NavigationServer3D.free_rid(_map)
		_map = RID()


## Reprend le maillage de chaque lieu (certains changent en cours de partie : pont posé, mur ouvert).
func sew() -> void:
	for r: NavigationRegion3D in get_tree().current_scene.find_children("*", "NavigationRegion3D", true, false):
		var n := r.navigation_mesh.get_polygon_count() if r.navigation_mesh else 0
		if n == 0:
			continue
		var tag := hash([n, r.navigation_mesh.get_vertices().size(), r.global_transform])
		if _parts.has(r) and _parts[r][1] == tag:
			continue
		if not _parts.has(r):
			var id := NavigationServer3D.region_create()
			NavigationServer3D.region_set_map(id, _map)
			_parts[r] = [id, tag]
		_parts[r][1] = tag
		NavigationServer3D.region_set_navigation_mesh(_parts[r][0], r.navigation_mesh.duplicate())
		NavigationServer3D.region_set_transform(_parts[r][0], r.global_transform)


func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	if NavigationServer3D.map_get_iteration_id(_map) == 0:
		return PackedVector3Array()
	return NavigationServer3D.map_get_path(_map, from, to, true)


static func measure(p: PackedVector3Array) -> float:
	var sum := 0.0
	for i in p.size() - 1:
		sum += p[i].distance_to(p[i + 1])
	return sum


## Le chemin mène-t-il vraiment au but ? (à portée de main, au même étage)
static func reaches(p: PackedVector3Array, to: Vector3) -> bool:
	if p.is_empty():
		return false
	var gap := p[-1] - to
	return Vector2(gap.x, gap.z).length() < 3.2 and absf(gap.y) < 2.8


## Le point à viser maintenant : un peu plus loin sur le chemin.
func ahead(dist := 9.0) -> Vector3:
	var left := dist
	for i in way.size() - 1:
		var d := way[i].distance_to(way[i + 1])
		if d >= left:
			return way[i].lerp(way[i + 1], left / d)
		left -= d
	return way[-1] if not way.is_empty() else Vector3.INF


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or player == null:
		return
	_wait = 0.5
	if Engine.get_physics_frames() % 4 == 0 or _parts.is_empty():
		sew()
	if goal == Vector3.INF:
		way = PackedVector3Array()
		length = INF
		_spots.clear()
		return
	way = path(player.global_position, goal)
	length = measure(way) if reaches(way, goal) else INF
	_lay()


## Pose les repères sur le sol réel.
func _lay() -> void:
	_spots.clear()
	if length == INF:
		return
	var space := get_world_3d().direct_space_state
	var walked := 0.0
	var next := 1.8
	for i in way.size() - 1:
		var d := way[i].distance_to(way[i + 1])
		if d < 0.01:
			continue
		var dir := (way[i + 1] - way[i]) / d
		while next <= walked + d and _spots.size() < COUNT:
			var p := way[i] + dir * (next - walked)
			next += STEP
			var ray := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.9, 0), p - Vector3(0, 0.9, 0), 1)
			var hit := space.intersect_ray(ray)
			var up: Vector3 = hit["normal"] if hit else Vector3.UP
			if up.y < 0.5:
				up = Vector3.UP
			var flat := (dir - up * dir.dot(up)).normalized()
			if flat.length() < 0.5:
				continue
			_spots.append(Transform3D(Basis(up.cross(-flat).normalized() * -1.0, up, -flat).orthonormalized(), (hit["position"] if hit else p) + up * 0.2))
		walked += d
		if _spots.size() >= COUNT:
			break


func _process(delta: float) -> void:
	_time += delta
	var on := player != null and not player.locked and MissionManager.active == null and ACQuestDirector.hunters() == 0 and not player.combat.engaged()
	_show = move_toward(_show, 1.0 if on else 0.0, delta * 1.5)
	_lead(delta)
	var mesh := _dots.multimesh
	mesh.visible_instance_count = _spots.size() if _show > 0.01 else 0
	for i in mesh.visible_instance_count:
		mesh.set_instance_transform(i, _spots[i])
		var wave := pow(0.5 + 0.5 * cos(_time * 5.0 - i * 0.75), 2.0) # la lumière court vers le but
		var fade := 1.0 - pow(float(i) / COUNT, 2.0)
		mesh.set_instance_color(i, Color(COLOR, _show * fade * (0.6 + 0.4 * wave)))


## La lueur garde quelques pas d'avance et tourne avec le chemin ; arrivée, elle s'arrête sur le but.
func _lead(delta: float) -> void:
	var here := player.global_position if player else Vector3.ZERO
	var known := goal != Vector3.INF and length < INF and _show > 0.01
	var near := clampf((here.distance_to(goal) - 2.0) / 3.0, 0.0, 1.0) if known else 0.0
	var fresh := known and not _wisp.visible
	_wisp.visible = known and near > 0.01
	_beam.visible = _wisp.visible
	if not known:
		return
	var to := ahead(7.5) + Vector3(0, 2.75 + 0.18 * sin(_time * 2.4), 0)
	_wisp.global_position = to if fresh or _wisp.global_position.distance_to(to) > 25.0 else _wisp.global_position.lerp(to, 1.0 - exp(-delta * 5.0))
	_beam.global_position = goal
	(_wisp.material_override as ShaderMaterial).set_shader_parameter(&"force", _show * near)
	(_beam.material_override as ShaderMaterial).set_shader_parameter(&"force", _show * near * 0.5)


## Lumière tournée vers la caméra (de face, ou debout comme une colonne).
static func _light(shape: String, facing: bool) -> ShaderMaterial:
	var s := Shader.new()
	var turn := "INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2]" if facing else "vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0)"
	s.code = "shader_type spatial;\nrender_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;\nuniform float force = 1.0;\nvoid vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(%s, MODEL_MATRIX[3]); }\nvoid fragment() { %s ALBEDO = mix(vec3(1.0, 0.45, 0.02), vec3(1.0, 0.93, 0.6), clamp(k - 0.6, 0.0, 1.0)); ALPHA = clamp(k, 0.0, 1.0) * force; }" % [turn, shape]
	var m := ShaderMaterial.new()
	m.shader = s
	return m


## Un chevron plat, pointe vers -Z.
static func _chevron() -> ArrayMesh:
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for s: float in [-1.0, 1.0]:
		var b := v.size()
		v.append_array([Vector3(0, 0, -0.46), Vector3(s * 0.4, 0, 0.08), Vector3(s * 0.4, 0, 0.42), Vector3(0, 0, -0.08)])
		idx.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	m.surface_set_material(0, mat)
	return m
