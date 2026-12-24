class_name InteriorBase
extends Node3D
## Scène mère de tous les intérieurs. Assemble le plan, la navigation, les ancres et l'ambiance.

signal ready_to_play
signal navigation_ready

const PLANS := {
	&"cathedrale": preload("res://scripts/interiors/plans/CathedralePlan.gd"),
	&"tour_balise": preload("res://scripts/interiors/plans/TourBalisePlan.gd"),
	&"porte_statues": preload("res://scripts/interiors/plans/PorteStatuesPlan.gd"),
	&"crypte": preload("res://scripts/interiors/plans/CryptePlan.gd"),
	&"ruines": preload("res://scripts/interiors/plans/RuinesPlan.gd"),
	&"forteresse": preload("res://scripts/interiors/plans/ForteressePlan.gd"),
	&"cite_neige": preload("res://scripts/interiors/plans/CiteNeigePlan.gd"),
	&"mines": preload("res://scripts/interiors/plans/MinesPlan.gd"),
	&"cite_lave": preload("res://scripts/interiors/plans/CiteLavePlan.gd"),
	&"hameau": preload("res://scripts/interiors/plans/HameauPlan.gd"),
	&"port": preload("res://scripts/interiors/plans/PortPlan.gd"),
	&"grand_pont": preload("res://scripts/interiors/plans/GrandPontPlan.gd"),
	&"citadelle_celeste": preload("res://scripts/interiors/plans/CitadelleCelestePlan.gd"),
}

@export_enum("cathedrale", "tour_balise", "porte_statues", "crypte", "ruines", "forteresse", "cite_neige", "mines", "cite_lave", "hameau", "port", "grand_pont", "citadelle_celeste") var monument_id: String = "cathedrale"
## Scène ouverte en franchissant la sortie. Vide : le signal ExitPortal.used suffit (monde continu).
@export_file("*.tscn") var exit_scene := "res://scenes/World.tscn"
## Décocher quand l'intérieur est posé dans un monde qui a déjà son ciel et son soleil.
@export var own_environment := true
@export var spawn_player := true

@onready var region: NavigationRegion3D = $NavigationRegion3D
@onready var world: WorldEnvironment = $WorldEnvironment
@onready var sun: DirectionalLight3D = $Sun
@onready var spawns: Node3D = $SpawnPoints
@onready var portal: ExitPortal = $ExitPortal
@onready var anchor_root: Node3D = $QuestAnchors

var plan: InteriorPlan
var builder: InteriorBuilder
var quest: QuestData
var player: Player
var bakes := 0
var ghosts: Array[Ghost] = []
var fort: Fort

## Niveau des spectres de chaque lieu ; ils ne descendent jamais plus de deux niveaux sous le joueur.
const REGION_LEVEL: Dictionary[StringName, int] = {
	&"tour_balise": 2, &"cite_neige": 3, &"porte_statues": 3, &"mines": 4, &"crypte": 5, &"hameau": 5, &"ruines": 6,
	&"forteresse": 7, &"cite_lave": 7, &"port": 8, &"grand_pont": 9, &"citadelle_celeste": 10,
}


func _ready() -> void:
	add_to_group(&"interiors")
	plan = PLANS[StringName(monument_id)].new()
	quest = QuestManager.quest_for_monument(StringName(monument_id))
	builder = InteriorBuilder.new(hash(monument_id))
	builder.name = "Volumes"
	builder.biome = MaterialLibrary.PLACES[StringName(monument_id)]
	region.add_child(builder)
	plan.build(builder)
	if Fort.exists(monument_id) and not own_environment:
		fort = Fort.new(self)
		fort.furnish(builder)
	builder.finish()
	_place_anchors()
	_apply_mood()
	var s := plan.spawn()
	($SpawnPoints/Default as Marker3D).position = s["pos"]
	($SpawnPoints/Default as Marker3D).rotation.y = s["yaw"]
	portal.position = plan.exit_position()
	portal.target_scene = exit_scene
	QuestManager.quest_started.connect(func(id: StringName) -> void: _sync(id, true))
	QuestManager.quest_abandoned.connect(func(id: StringName) -> void: _sync(id, true))
	QuestManager.quest_advanced.connect(func(id: StringName, _step: int) -> void: _sync(id, true))
	QuestManager.quest_resolved.connect(func(id: StringName, _choice: StringName) -> void: _sync(id, true))
	if quest:
		_sync(quest.id, false)
	if spawn_player:
		player = preload("res://scenes/Player.tscn").instantiate()
		add_child(player)
		player.global_transform = ($SpawnPoints/Default as Marker3D).global_transform
		player.set_yaw(s["yaw"])
	_bake()
	for g in plan.ghosts():
		var ghost := Ghost.new()
		ghost.kind = g["kind"]
		ghost.route.assign(g["route"])
		ghost.region = StringName(monument_id)
		ghost.region_level = REGION_LEVEL.get(StringName(monument_id), 1)
		ghost.bonus = g.get("bonus", 0)
		var contract := ACQuestDirector.contract_for(quest.id) if quest else null
		if contract and (ghosts.is_empty() or contract.contract_type == ACQuestContract.ContractType.PURGE_WARDEN):
			ghost.add_to_group(contract.target_group)
		add_child(ghost)
		ghosts.append(ghost)
	if fort:
		add_child(fort)
	ready_to_play.emit()


func _bake() -> void:
	region.navigation_mesh = make_navigation_mesh()
	if not region.bake_finished.is_connected(_on_baked):
		region.bake_finished.connect(_on_baked)
	region.bake_navigation_mesh(true)


static func make_navigation_mesh() -> NavigationMesh:
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	mesh.cell_size = 0.2
	mesh.cell_height = 0.1
	mesh.agent_radius = 0.4
	mesh.agent_height = 1.8
	mesh.agent_max_climb = 0.3
	mesh.agent_max_slope = 46.0
	return mesh


func _on_baked() -> void:
	bakes += 1
	navigation_ready.emit()


func _place_anchors() -> void:
	for data in plan.anchors():
		var quest_id := StringName(data.get("quest", quest.id if quest else &""))
		var anchor := InteractableAnchor.new()
		anchor.name = String(data["id"])
		anchor.quest_id = quest_id
		anchor.anchor_id = StringName(data["id"])
		anchor.label = data.get("label", "Examiner")
		anchor.look = data.get("look", "book")
		anchor.being_kind = data.get("kind", "")
		anchor.accent = data.get("accent", Color(1.0, 0.72, 0.32))
		anchor.note_hz = data.get("note", 0.0)
		anchor.position = data["pos"]
		anchor.rotation.y = data.get("yaw", 0.0)
		anchor_root.add_child(anchor)


func _apply_mood() -> void:
	var m := plan.mood()
	if not own_environment:
		world.queue_free()
		sun.queue_free()
		return
	var e := Environment.new()
	configure_environment(e, m)
	world.environment = e
	sun.visible = m.get("sun_energy", 0.0) > 0.0
	sun.light_color = m.get("sun", Color.WHITE)
	sun.light_energy = m.get("sun_energy", 0.0)
	sun.rotation_degrees = m.get("sun_rot", Vector3(-50, -40, 0))


static func configure_environment(e: Environment, m: Dictionary) -> void:
	e.background_mode = Environment.BG_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.ssao_enabled = true
	e.ssao_radius = 1.6
	e.ssao_intensity = 2.4
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.04
	e.fog_enabled = true
	e.volumetric_fog_enabled = m.get("volumetric", 0.0) > 0.0
	e.volumetric_fog_length = 60.0
	tune_environment(e, m)
	MobileGraphicsManager.tune(e)


static func tune_environment(e: Environment, m: Dictionary) -> void:
	e.background_color = m.get("sky", Color(0.5, 0.6, 0.72))
	e.ambient_light_color = m.get("ambient", Color(0.5, 0.6, 0.75))
	e.ambient_light_energy = m.get("ambient_energy", 0.5)
	e.tonemap_exposure = m.get("exposure", 1.1)
	e.fog_light_color = m.get("fog", Color(0.5, 0.58, 0.68))
	e.fog_density = m.get("fog_density", 0.006)
	e.volumetric_fog_density = m.get("volumetric", 0.0)
	e.volumetric_fog_albedo = m.get("fog", Color(0.5, 0.58, 0.68))


func _sync(quest_id: StringName, animated: bool) -> void:
	if quest and quest_id == quest.id:
		plan.apply(self, QuestManager.state_of(quest_id), QuestManager.step_index(quest_id), QuestManager.choice_of(quest_id), animated)


# ---- outils pour les plans

func piece(id: StringName) -> Node3D:
	return builder.named.get(id)


func show_piece(id: StringName, on: bool) -> void:
	var node := piece(id)
	if node:
		node.visible = on


## Amène un élément mobile à une position, puis recalcule la navigation.
func move_to(id: StringName, target: Vector3, animated: bool, seconds := 2.5) -> void:
	var node := piece(id)
	if node == null or node.position.is_equal_approx(target):
		return
	if not animated:
		node.position = target
		return
	var t := create_tween()
	t.tween_property(node, ^"position", target, seconds).set_trans(Tween.TRANS_SINE)
	if not node.has_meta(&"no_nav"):
		t.tween_callback(_bake)
