class_name Player
extends CharacterBody3D
## Joueur : Vaelen à la troisième personne, V pour voir par ses yeux. Marche, course, saut, interaction, cheval,
## coup d'épée et esquive contre les spectres. Tomber ramène au dernier point de reprise, sans rien perdre.

const WALK := 4.6
const RUN := 7.6
const JUMP := 5.2
const REACH := 2.7
const STEP := 0.35
const MAX_HP := 100.0

signal fell


@onready var head: Node3D = $Head
@onready var hud: QuestHud = $HUD
@onready var lantern: OmniLight3D = $Head/Lantern
@onready var arm: SpringArm3D = $Head/Arm

var horse: Horse
var first_person := false
var _knight: Knight

## Direction imposée par un test automatique (monde), Vector3.ZERO sinon.
var auto_direction := Vector3.ZERO
var _safe := Vector3.ZERO
var _safe_timer := 0.0
var _focus: InteractableAnchor
var _near_horse: Horse

var hp := MAX_HP
var checkpoint := Vector3.ZERO
## Entrées des commandes tactiles : manche (x, y) et course.
var touch_move := Vector2.ZERO
var locked := false
var _swing := -1.0
var _swing_hit := false
var _dodge := -1.0
var _dodge_dir := Vector3.ZERO
var _calm := 0.0
var _grace := 0.0


func _ready() -> void:
	add_to_group(&"player")
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(48)
	floor_snap_length = 0.45
	_ensure_actions()
	_safe = global_position
	checkpoint = global_position
	_knight = Knight.new()
	_knight.top_level = true
	add_child(_knight)
	arm.add_excluded_object(get_rid())
	QuestManager.reward_granted.connect(func(_q: StringName, _r: Dictionary) -> void: _apply_rewards())
	_apply_rewards()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


static func _ensure_actions() -> void:
	var keys := {
		"vk_forward": [KEY_W, KEY_UP], "vk_back": [KEY_S, KEY_DOWN], "vk_left": [KEY_A, KEY_LEFT], "vk_right": [KEY_D, KEY_RIGHT],
		"vk_jump": [KEY_SPACE], "vk_run": [KEY_SHIFT], "vk_use": [KEY_E], "vk_abandon": [KEY_J], "vk_view": [KEY_V], "vk_attack": [KEY_F], "vk_dodge": [KEY_C], "vk_home": [KEY_H],
	}
	var pads := { "vk_jump": JOY_BUTTON_A, "vk_run": JOY_BUTTON_LEFT_STICK, "vk_use": JOY_BUTTON_X, "vk_abandon": JOY_BUTTON_BACK, "vk_view": JOY_BUTTON_RIGHT_STICK, "vk_attack": JOY_BUTTON_RIGHT_SHOULDER, "vk_dodge": JOY_BUTTON_B }
	var axes := { "vk_forward": [JOY_AXIS_LEFT_Y, -1.0], "vk_back": [JOY_AXIS_LEFT_Y, 1.0], "vk_left": [JOY_AXIS_LEFT_X, -1.0], "vk_right": [JOY_AXIS_LEFT_X, 1.0] }
	for action: String in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.25)
		for code: Key in keys[action]:
			var key := InputEventKey.new()
			key.physical_keycode = code # position physique : ZQSD fonctionne sur un clavier français
			InputMap.action_add_event(action, key)
		if pads.has(action):
			var button := InputEventJoypadButton.new()
			button.button_index = pads[action]
			InputMap.action_add_event(action, button)
		if axes.has(action):
			var motion := InputEventJoypadMotion.new()
			motion.axis = axes[action][0]
			motion.axis_value = axes[action][1]
			InputMap.action_add_event(action, motion)


func _apply_rewards() -> void:
	# cosmétique : la lanterne prend la couleur gagnée à la tour-balise
	lantern.light_color = Color(0.45, 0.75, 1.0) if QuestManager.has_reward(&"lanternes_economes") else Color(1.0, 0.78, 0.5)


func set_yaw(yaw: float) -> void:
	rotation = Vector3(0, yaw, 0)
	_safe = global_position


func _unhandled_input(event: InputEvent) -> void:
	if locked:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look((event as InputEventMouseMotion).relative * 0.0024)
	elif event.is_action_pressed(&"ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.is_pressed() and not hud.is_choosing():
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			match (event as InputEventMouseButton).button_index:
				MOUSE_BUTTON_LEFT: attack()
				MOUSE_BUTTON_RIGHT: dodge()
		elif not DisplayServer.is_touchscreen_available():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed(&"vk_attack") and not hud.is_choosing():
		attack()
	elif event.is_action_pressed(&"vk_dodge") and not hud.is_choosing():
		dodge()
	elif event.is_action_pressed(&"vk_home") and not hud.is_choosing():
		go_home()
	elif event.is_action_pressed(&"vk_use") and not hud.is_choosing():
		use()
	elif event.is_action_pressed(&"vk_view"):
		first_person = not first_person
	elif event.is_action_pressed(&"vk_abandon") and not hud.is_choosing():
		var quest := nearest_quest()
		if quest != &"":
			QuestManager.abandon(quest)


## Une seule touche : descendre, interagir, ou monter.
func use() -> void:
	if horse:
		dismount()
	elif _focus:
		_focus.interact()
	elif _near_horse:
		mount(_near_horse)


## Retour à la place centrale : aucune situation ne peut bloquer la partie.
func go_home() -> void:
	if horse:
		dismount()
	hud.flash()
	velocity = Vector3.ZERO
	global_position = Vector3(0, 0.2, 13)
	_safe = global_position


# ---- combat

## Les spectres peuvent-ils le voir ?
func is_target() -> bool:
	return hp > 0.0 and horse == null and not locked and not hud.is_choosing()


func attack() -> void:
	if horse or _swing >= 0.0 and _swing < 0.42 or _dodge >= 0.0:
		return
	_swing = 0.0
	_swing_hit = false
	_knight.swing()
	Sfx.play(self, &"lame")
	# il se tourne vers le spectre le plus proche, sinon là où regarde la caméra
	var best := 4.0
	var aim := -global_basis.z
	for g: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
		var to := g.global_position - global_position
		if g.alive() and to.length() < best:
			best = to.length()
			aim = to
	_knight.rotation.y = atan2(aim.x, aim.z)


func dodge() -> void:
	if horse or _dodge >= 0.0 or not is_on_floor():
		return
	var flat := Vector3(velocity.x, 0, velocity.z)
	_dodge_dir = flat.normalized() if flat.length() > 0.5 else global_basis.z
	_dodge = 0.0
	_grace = 0.42
	Sfx.play(self, &"esquive")


func power() -> float:
	return 24.0 + (8.0 if QuestManager.has_reward(&"pioche_resonnante") else 0.0) + (12.0 if QuestManager.has_reward(&"gantelet_cendre") else 0.0)


func take_hit(damage: float, from: Vector3) -> void:
	if _grace > 0.0 or hp <= 0.0 or locked:
		return
	hp -= damage * (0.7 if QuestManager.has_reward(&"eclat_cristallin") else 1.0)
	_calm = 0.0
	_grace = 0.7
	velocity += (global_position - from).slide(Vector3.UP).normalized() * 7.0
	hud.hurt()
	Sfx.play(self, &"blesse")
	if hp <= 0.0:
		_fall()


func _fall() -> void:
	fell.emit()
	locked = true
	hud.fallen()
	await get_tree().create_timer(2.6).timeout
	for g: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
		g.reset()
	hp = MAX_HP
	velocity = Vector3.ZERO
	global_position = checkpoint + Vector3(0, 0.2, 0)
	_safe = checkpoint
	locked = false


func _fight(delta: float) -> void:
	_grace -= delta
	_calm += delta
	if _calm > 5.0 and hp > 0.0:
		hp = minf(MAX_HP, hp + delta * (22.0 if QuestManager.has_reward(&"ressort_automate") else 12.0))
	if _dodge >= 0.0:
		_dodge += delta
		if _dodge > 0.36:
			_dodge = -1.0
	if _swing >= 0.0:
		_swing += delta
		if _swing > 0.2 and not _swing_hit:
			_swing_hit = true
			var front := _knight.global_basis.z
			for g: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
				var to := g.global_position - global_position
				if g.alive() and to.length() < 2.7 and absf(to.y) < 1.8 and to.slide(Vector3.UP).normalized().dot(front) > 0.2:
					g.take_hit(power(), global_position)
		if _swing > 0.6:
			_swing = -1.0


func mount(target: Horse) -> void:
	horse = target
	horse.mount(self)
	($Shape as CollisionShape3D).set_deferred(&"disabled", true)
	arm.add_excluded_object(horse.get_rid())
	velocity = Vector3.ZERO


func dismount() -> void:
	var spot := horse.dismount_spot()
	arm.remove_excluded_object(horse.get_rid())
	horse.visible = true
	horse.dismount()
	horse = null
	($Shape as CollisionShape3D).set_deferred(&"disabled", false)
	global_position = spot
	velocity = Vector3.ZERO
	_safe = spot


## Quête du monument le plus proche (seuil ou intérieur), vide si aucun.
func nearest_quest() -> StringName:
	for node in get_tree().get_nodes_in_group(&"interiors"):
		var room := node as InteriorBase
		if room.quest and room.plan.bounds().grow(9.0).has_point(room.to_local(global_position)):
			return room.quest.id
	return &""


func _look(delta: Vector2) -> void:
	rotate_y(-delta.x)
	head.rotation.x = clampf(head.rotation.x - delta.y, -1.4, 1.4)


func running() -> bool:
	return Input.is_action_pressed(&"vk_run") or touch_move.length() > 0.92


func _physics_process(delta: float) -> void:
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if stick.length() > 0.15 and not hud.is_choosing():
		_look(stick * delta * 2.6)
	var wish := auto_direction
	if wish == Vector3.ZERO and not hud.is_choosing() and not locked:
		var input := Input.get_vector(&"vk_left", &"vk_right", &"vk_forward", &"vk_back") + touch_move
		wish = (basis * Vector3(input.x, 0, input.y)).limit_length(1.0)
	if horse:
		horse.ride(wish, running() or auto_direction != Vector3.ZERO, Input.is_action_just_pressed(&"vk_jump"), delta)
		global_position = horse.global_position
		_find_focus()
		return
	var speed := RUN if running() or auto_direction != Vector3.ZERO else WALK
	if QuestManager.has_reward(&"carillon_givre"):
		speed *= 1.1
	_fight(delta)
	if _dodge >= 0.0:
		wish = _dodge_dir
		speed = 10.5
	elif _swing >= 0.0:
		speed *= 0.35
	velocity.x = move_toward(velocity.x, wish.x * speed, 40.0 * delta)
	velocity.z = move_toward(velocity.z, wish.z * speed, 40.0 * delta)
	if is_on_floor():
		if Input.is_action_just_pressed(&"vk_jump") and not hud.is_choosing():
			velocity.y = JUMP
	else:
		velocity.y -= 14.0 * delta
	_step_up(wish, delta)
	move_and_slide()
	_remember_safe_ground(delta)
	if global_position.y < -40.0:
		return_to_safety()
	_find_focus()


## Enjambe un rebord de moins de 35 cm au lieu de buter dessus.
func _step_up(wish: Vector3, delta: float) -> void:
	if not is_on_floor() or wish.length() < 0.1:
		return
	var ahead := wish.normalized() * maxf(0.12, Vector2(velocity.x, velocity.z).length() * delta * 1.5)
	if not test_move(global_transform, ahead):
		return
	var raised := global_transform.translated(Vector3(0, STEP, 0))
	if test_move(global_transform, Vector3(0, STEP, 0)) or test_move(raised, ahead):
		return
	# on regarde un peu plus loin que le rebord, là où le pied se pose vraiment
	var reach := wish.normalized() * 0.42
	var hit := KinematicCollision3D.new()
	if not test_move(raised, reach) and test_move(raised.translated(reach), Vector3(0, -STEP, 0), hit) and hit.get_normal().y > 0.7:
		var rise := STEP - hit.get_travel().length()
		if rise > 0.02:
			global_position += ahead + Vector3(0, rise + 0.01, 0)


func _process(delta: float) -> void:
	var inside_view := first_person and horse == null
	arm.spring_length = move_toward(arm.spring_length, 0.0 if inside_view else (5.6 if horse else 3.3), delta * 12.0)
	head.position.y = lerpf(head.position.y, 2.35 if horse else 1.65, 1.0 - exp(-delta * 8.0))
	arm.position.x = lerpf(arm.position.x, 0.0 if inside_view or horse else 0.45, 1.0 - exp(-delta * 8.0))
	_knight.visible = horse == null and arm.get_hit_length() > 0.8
	if horse: # caméra coincée contre un mur : on ne montre pas l'intérieur du cavalier
		horse.visible = arm.get_hit_length() > 1.9
	_knight.global_position = _knight.global_position.lerp(global_position, 1.0 - exp(-delta * 30.0)) if _knight.global_position.distance_to(global_position) < 2.0 else global_position
	var flat := Vector3(velocity.x, 0, velocity.z)
	if flat.length() > 0.4 and _swing < 0.0:
		_knight.rotation.y = lerp_angle(_knight.rotation.y, atan2(flat.x, flat.z), 1.0 - exp(-delta * 10.0))
	_knight.walk(flat.length())


func _remember_safe_ground(delta: float) -> void:
	_safe_timer += delta
	if _safe_timer < 0.5 or not is_on_floor():
		return
	_safe_timer = 0.0
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_collider() is CrumblingPlank:
			return
	_safe = global_position


func return_to_safety() -> void:
	velocity = Vector3.ZERO
	if horse:
		horse.global_position = _safe + Vector3(0, 0.3, 0)
		horse.speed = 0.0
	global_position = _safe + Vector3(0, 0.2, 0)
	hud.flash()


func _find_focus() -> void:
	var best := REACH
	_focus = null
	_near_horse = null
	if horse:
		hud.set_prompt("Descendre de cheval" if horse.speed < 2.0 else "")
		return
	for node in get_tree().get_nodes_in_group(&"interactables"):
		var anchor := node as InteractableAnchor
		var to := anchor.global_position - global_position
		if absf(to.y) < 2.0 and to.length() < best:
			best = to.length()
			_focus = anchor
	for node in get_tree().get_nodes_in_group(&"horses"):
		if (node as Horse).global_position.distance_to(global_position) < Horse.MOUNT_REACH:
			_near_horse = node
	hud.set_prompt(_focus.label if _focus else ("Monter à cheval" if _near_horse else ""))
