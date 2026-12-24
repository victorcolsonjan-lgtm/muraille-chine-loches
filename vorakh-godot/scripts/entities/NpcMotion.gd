class_name NpcMotion
extends Node3D
## Gestes d'un donneur de quête : appel, parole, avertissement, don, quête finie ou abandonnée, spasme surréaliste.
## Les états sont ceux de l'AnimationNodeStateMachine construite par Being ; le personnage regarde le joueur proche.

enum MotionState { IDLE, CALLING, TALK_CALM, TALK_WARN, GIVE_REWARD, COMPLETED, ABANDONED, SURREAL_TWITCH }

const NOTICE := 8.0
## Entités dont le corps se dérègle : elles tressaillent de temps en temps.
const SURREAL := ["observateur", "voyant", "heraut", "tisserande", "tour", "automate"]

@export var turn_speed := 5.0
@export var is_surreal_entity := false
@export var reward_hold_seconds := 1.6

var being: Being
var quest_id: StringName
var state: MotionState = MotionState.IDLE

var _playback: AnimationNodeStateMachinePlayback
var _head: Node3D
var _target: Node3D
var _timer := 0.0
var _next: MotionState = MotionState.IDLE
var _twitch := randf_range(6.0, 14.0)
var _rest_yaw := 0.0
var _look := Vector2.ZERO


func setup(kind: String, quest: StringName) -> void:
	being = Being.new()
	being.kind = kind
	add_child(being)
	is_surreal_entity = kind in SURREAL
	if quest != &"":
		bind_quest_manager(quest)


func _ready() -> void:
	process_priority = 1 # après l'AnimationTree : le regard s'ajoute au geste
	_playback = being.tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
	_head = being.parts.get("tete")
	_settle()


func bind_quest_manager(id: StringName) -> void:
	quest_id = id
	QuestManager.quest_started.connect(func(q: StringName) -> void: _on(q, MotionState.TALK_CALM))
	QuestManager.quest_refused.connect(func(q: StringName) -> void: _on(q, MotionState.TALK_WARN))
	QuestManager.quest_abandoned.connect(func(q: StringName) -> void: _on(q, MotionState.ABANDONED))
	QuestManager.quest_resolved.connect(func(q: StringName, _choice: StringName) -> void: _on(q, MotionState.GIVE_REWARD))


func _on(id: StringName, new_state: MotionState) -> void:
	if id == quest_id:
		set_motion_state(new_state)


func set_player_target(player: Node3D) -> void:
	if player == _target:
		return
	_target = player
	if _target and state == MotionState.IDLE:
		set_motion_state(MotionState.CALLING)
	elif _target == null:
		_settle()


## Attitude au repos, selon l'état de la quête.
func _settle() -> void:
	match QuestManager.state_of(quest_id) if QuestManager.quests.has(quest_id) else QuestData.State.NOT_STARTED:
		QuestData.State.RESOLVED: set_motion_state(MotionState.COMPLETED)
		QuestData.State.ABANDONED: set_motion_state(MotionState.ABANDONED)
		_: set_motion_state(MotionState.IDLE)


func set_motion_state(new_state: MotionState, return_to: MotionState = MotionState.IDLE) -> void:
	state = new_state
	_next = new_state
	_timer = 0.0
	match new_state:
		MotionState.CALLING:
			_next = MotionState.TALK_CALM if _target else MotionState.IDLE
			_timer = 1.1
		MotionState.GIVE_REWARD:
			_next = MotionState.COMPLETED
			_timer = reward_hold_seconds
		MotionState.TALK_WARN:
			_next = MotionState.IDLE
			_timer = 3.2
		MotionState.SURREAL_TWITCH:
			_next = return_to
			_timer = 0.55
	_playback.travel(_node_name(state))


func _process(delta: float) -> void:
	if _timer > 0.0:
		_timer -= delta
		if _timer <= 0.0 and state != _next:
			set_motion_state(_next)
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var near := player != null and player.global_position.distance_to(global_position) < NOTICE
	set_player_target(player if near else null)
	if is_surreal_entity:
		_twitch -= delta
		if _twitch <= 0.0 and _timer <= 0.0:
			_twitch = randf_range(7.0, 16.0)
			set_motion_state(MotionState.SURREAL_TWITCH, state)
	var yaw := _rest_yaw
	var aim := Vector2.ZERO
	if _target:
		var to := to_local(_target.global_position + Vector3(0, 1.5, 0))
		var flat := Vector2(to.x, to.z)
		if flat.length() > 0.1:
			yaw = rotation.y + atan2(to.x, to.z)
			aim = Vector2(clampf(-atan2(to.y - 1.7, flat.length()), -0.5, 0.5), clampf(atan2(to.x, to.z), -0.9, 0.9))
	rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-turn_speed * 0.5 * delta))
	_look = _look.lerp(aim, 1.0 - exp(-turn_speed * delta))
	if _head:
		_head.rotation += Vector3(_look.x, _look.y, 0)


func _node_name(s: MotionState) -> StringName:
	match s:
		MotionState.CALLING: return &"quest_beckon"
		MotionState.TALK_CALM: return &"talk_gesticulate"
		MotionState.TALK_WARN: return &"talk_warn"
		MotionState.GIVE_REWARD: return &"give_item"
		MotionState.COMPLETED: return &"quest_complete"
		MotionState.ABANDONED: return &"quest_abandoned"
		MotionState.SURREAL_TWITCH: return &"glitch_twitch"
	return &"hover_drift" if is_surreal_entity else &"idle_breathe"
