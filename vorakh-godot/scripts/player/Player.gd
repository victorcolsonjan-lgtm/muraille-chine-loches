class_name Player
extends CharacterBody3D
## Joueur : Vaelen à la troisième personne, V pour voir par ses yeux. Marche, course, saut, interaction, cheval,
## et combat (voir ACCombatController). Tomber ramène au dernier point de reprise, sans rien perdre.

## Au calme, il marche sans se presser ; au combat, le pas s'allonge.
const WALK := 2.05
const FIGHT_WALK := 4.6
const RUN := 7.2
const SNEAK := 2.3
const JUMP := 5.2
const REACH := 2.7
const STEP := 0.35
## Vitesse de chute où la réception devient un atterrissage à trois appuis (environ 2 m de haut), et où elle est maximale.
const HARD_LANDING := 7.4
const FULL_LANDING := 11.0

signal fell


@onready var head: Node3D = $Head
@onready var hud: QuestHud = $HUD
@onready var lantern: OmniLight3D = $Head/Lantern
@onready var arm: SpringArm3D = $Head/Arm
@onready var _camera := arm.find_children("*", "Camera3D", true, false)[0] as Camera3D

var horse: Horse
var first_person := false
var _knight: Knight

## Direction imposée par un test automatique (monde), Vector3.ZERO sinon.
var auto_direction := Vector3.ZERO
var _safe := Vector3.ZERO
var _safe_timer := 0.0
var _focus: InteractableAnchor
var _near_horse: Horse
@onready var _lantern_power := lantern.light_energy

var hp := 100.0
var combat := ACCombatController.new()
## Composants : allure, réglages tactiles, squelette. Le combat porte l'esquive (combat.dodger) et le verrouillage (combat.lock_on).
var mover := MovementComponent.new()
var touch := MobileInputComponent.new()
var animator := AnimationComponent.new()
## Marche lente voulue (Alt).
var strolling := false
var checkpoint := Vector3.ZERO
## Entrées des commandes tactiles : manche (x, y) et course.
var touch_move := Vector2.ZERO
var locked := false
## Secondes restantes de ralentissement (piège, cendre).
var slowed := 0.0
var _calm := 0.0
var _shake := 0.0
var _pinned := 0.0
var _wish := Vector3.ZERO
var _drop := 0.0
var _air := 0.0
## Secondes restantes de réception lourde : il glisse au lieu de marcher. Un saut ou une esquive l'interrompt.
var recovering := 0.0
## Accroupi : lent, silencieux, lanterne étouffée. stash : malle où il est couché.
var crouched := false
var stash: FortProp
var _pace := 0.0
var camera := CameraRig.new()
var _sway := Vector2.ZERO
var _hop_rest := 0.0


func _ready() -> void:
	wall_min_slide_angle = deg_to_rad(1.0) # de face contre un passant ou un pilier, il glisse autour au lieu de s'arrêter net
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
	add_child(mover)
	add_child(touch)
	combat.player = self
	add_child(combat)
	_knight.rotation.y = rotation.y + PI
	_knight.sheath.carry(touch.back_axe)
	add_child(animator)
	animator.setup(self, _knight)
	add_child(camera)
	camera.setup(self)
	mover.pivoted.connect(func() -> void:
		if combat.state == ACCombatController.State.FREE:
			_knight.strike(&"demitour", 1.15))
	combat.dodger.perfect.connect(func(_g: Ghost) -> void: touch.buzz(60))
	combat.dodger.started.connect(func(_k: DodgeComponent.Kind) -> void: 
		touch.buzz(12, 0.4)
		camera.nudge())
	hp = max_hp()
	Campaign.level_up.connect(func(_n: int) -> void: hp = max_hp())
	QuestManager.reward_granted.connect(func(_q: StringName, _r: Dictionary) -> void: _apply_rewards())
	_apply_rewards()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


static func _ensure_actions() -> void:
	var keys := {
		"vk_forward": [KEY_W, KEY_UP], "vk_back": [KEY_S, KEY_DOWN], "vk_left": [KEY_A, KEY_LEFT], "vk_right": [KEY_D, KEY_RIGHT],
		"vk_jump": [KEY_SPACE], "vk_run": [KEY_SHIFT], "vk_use": [KEY_E], "vk_abandon": [KEY_J], "vk_view": [KEY_V], "vk_attack": [KEY_F], "vk_heavy": [KEY_R], "vk_guard": [KEY_Q], "vk_eagle": [KEY_T], "vk_dodge": [KEY_C], "vk_home": [KEY_H], "vk_crouch": [KEY_CTRL, KEY_B], "vk_lure": [KEY_G], "vk_vial": [KEY_X], "vk_stance": [KEY_TAB], "vk_backarm": [KEY_N], "vk_lock": [KEY_Z], "vk_walk": [KEY_ALT], "vk_settings": [KEY_F10],
	}
	var pads := { "vk_jump": JOY_BUTTON_A, "vk_run": JOY_BUTTON_LEFT_STICK, "vk_use": JOY_BUTTON_X, "vk_abandon": JOY_BUTTON_BACK, "vk_view": JOY_BUTTON_RIGHT_STICK, "vk_attack": JOY_BUTTON_RIGHT_SHOULDER, "vk_dodge": JOY_BUTTON_B, "vk_guard": JOY_BUTTON_LEFT_SHOULDER, "vk_eagle": JOY_BUTTON_Y, "vk_crouch": JOY_BUTTON_DPAD_DOWN, "vk_lure": JOY_BUTTON_DPAD_RIGHT, "vk_vial": JOY_BUTTON_DPAD_UP, "vk_stance": JOY_BUTTON_DPAD_LEFT }
	var axes := { "vk_forward": [JOY_AXIS_LEFT_Y, -1.0], "vk_back": [JOY_AXIS_LEFT_Y, 1.0], "vk_left": [JOY_AXIS_LEFT_X, -1.0], "vk_right": [JOY_AXIS_LEFT_X, 1.0], "vk_heavy": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "vk_lock": [JOY_AXIS_TRIGGER_LEFT, 1.0] }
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
	_knight.rotation.y = yaw + PI # il tourne le dos à la caméra
	_safe = global_position


func _unhandled_input(event: InputEvent) -> void:
	if locked:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look((event as InputEventMouseMotion).relative * 0.0024)
	elif event.is_action_pressed(&"ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event.is_action_released(&"vk_guard") or event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and not event.is_pressed():
		combat.release_guard()
	elif event.is_action_released(&"vk_dodge"):
		combat.dodger.release()
	elif event.is_action_released(&"vk_heavy") or event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE and not event.is_pressed():
		combat.release_heavy()
	elif event.is_action_pressed(&"vk_settings"):
		hud.open_settings()
	elif event is InputEventMouseButton and event.is_pressed() and not hud.is_choosing():
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			match (event as InputEventMouseButton).button_index:
				MOUSE_BUTTON_LEFT: attack()
				MOUSE_BUTTON_MIDDLE: press_heavy()
				MOUSE_BUTTON_RIGHT: guard()
		elif not DisplayServer.is_touchscreen_available():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed(&"vk_attack") and not hud.is_choosing():
		attack()
	elif event.is_action_pressed(&"vk_heavy") and not hud.is_choosing():
		press_heavy()
	elif event.is_action_pressed(&"vk_guard") and not hud.is_choosing():
		guard()
	elif event.is_action_pressed(&"vk_eagle") and not hud.is_choosing():
		eagle()
	elif event.is_action_pressed(&"vk_dodge") and not hud.is_choosing():
		press_dodge()
	elif event.is_action_pressed(&"vk_lock") and not hud.is_choosing():
		lock_target()
	elif event.is_action_pressed(&"vk_walk"):
		strolling = not strolling
	elif event.is_action_pressed(&"vk_home") and not hud.is_choosing():
		go_home()
	elif event.is_action_pressed(&"vk_crouch") and not hud.is_choosing():
		crouch()
	elif event.is_action_pressed(&"vk_stance") and not hud.is_choosing():
		switch_stance()
	elif event.is_action_pressed(&"vk_backarm") and not hud.is_choosing():
		switch_back()
	elif event.is_action_pressed(&"vk_lure") and not hud.is_choosing():
		throw_lure()
	elif event.is_action_pressed(&"vk_vial") and not hud.is_choosing():
		drink()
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
	if stash:
		leave_stash()
	elif horse:
		dismount()
	elif _focus:
		_focus.interact()
	elif _near_horse:
		mount(_near_horse)
	elif combat.climb.on():
		combat.climb.let_go(0.4)
	else:
		combat.climb.grab(combat.climb.near())


## Retour à la place centrale : aucune situation ne peut bloquer la partie.
func go_home() -> void:
	leave_stash()
	crouched = false
	if horse:
		dismount()
	hud.flash()
	velocity = Vector3.ZERO
	global_position = Vector3(0, 0.2, 13)
	_safe = global_position


# ---- discrétion

func crouch() -> void:
	if combat.climb.on():
		combat.climb.let_go(0.4)
		return
	if horse == null and stash == null and not locked:
		crouched = not crouched


func switch_stance() -> void:
	if horse or stash or locked:
		return
	if combat.guard_held and not combat.engaged(): # garde tenue + ce bouton : change l'arme du dos
		switch_back()
	elif combat.state in [ACCombatController.State.STRIKE, ACCombatController.State.DODGE, ACCombatController.State.VAULT]:
		combat.keep(&"swap")
	elif combat.switch_stance():
		QuestManager.message.emit(("Hache : lourde, elle brise les gardes" if _knight.sheath.axe else "Espadon à deux mains : large et lourd") if combat.two_hands else "Épée longue à une main : vive, l'autre main libre")


## Hache ou espadon au dos.
func switch_back() -> void:
	if horse == null and stash == null and not locked and combat.switch_back():
		QuestManager.message.emit("Au dos : la hache" if _knight.sheath.axe else "Au dos : l'espadon")
		touch.back_axe = _knight.sheath.axe
		touch.save()


## Un caillou sonnant : il attire ceux qui l'entendent là où il tombe.
func throw_lure() -> Vector3:
	if FortManager.lures <= 0 or horse or locked or stash:
		return Vector3.INF
	FortManager.add_loot(0, -1)
	var from := global_position + Vector3(0, 1.5, 0)
	var space := get_world_3d().direct_space_state
	var end := from + aim_direction() * 10.0
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, end, 1))
	if wall:
		end = wall["position"] - aim_direction() * 0.4
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(end, end - Vector3(0, 12, 0), 1))
	var at: Vector3 = ground["position"] if ground else end
	var stone := MeshInstance3D.new()
	stone.mesh = InteriorBuilder.unit_mesh("rock")
	stone.scale = Vector3.ONE * 0.12
	stone.material_override = InteriorBuilder.glow_material(Color(1.0, 0.78, 0.4), 1.6)
	get_parent().add_child(stone)
	stone.global_position = from
	var mid := (from + at) / 2.0 + Vector3(0, 1.6, 0)
	var t := stone.create_tween()
	t.tween_method(func(k: float) -> void: stone.global_position = from.lerp(mid, k).lerp(mid.lerp(at, k), k), 0.0, 1.0, 0.55)
	t.tween_callback(func() -> void:
		Sfx.play(stone, &"parade")
		FortManager.noise(at, FortManager.hear["appat"]))
	t.tween_interval(3.0)
	t.tween_callback(stone.queue_free)
	return at


func drink() -> void:
	if FortManager.vials > 0 and hp > 0.0 and hp < max_hp() and not locked:
		FortManager.add_loot(-1, 0)
		hp = minf(max_hp(), hp + max_hp() * 0.45)
		Sfx.play(self, &"aigle")


func hide_in(prop: FortProp) -> void:
	crouched = false
	stash = prop
	velocity = Vector3.ZERO


func leave_stash() -> void:
	stash = null


## On vient de le trouver dans sa cachette.
func flush_out() -> void:
	leave_stash()
	crouched = false


func travel_to(f: Fort) -> void:
	hud.flash()
	leave_stash()
	velocity = Vector3.ZERO
	var g: Vector3 = f.room.to_global(Fort.at(f.data["lieux"]["guet"]))
	global_position = NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, g + f.room.global_basis.z * 0.9) + Vector3(0, 0.15, 0)
	_safe = global_position
	checkpoint = global_position
	Campaign.save_checkpoint(global_position)


## Synchronisation : le regard s'élève et fait le tour des lieux.
func survey(at: Vector3) -> void:
	var cam := Camera3D.new()
	cam.fov = 72
	get_parent().add_child(cam)
	var up := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.8, 0), at + Vector3(0, 6.5, 0), 1))
	var top: Vector3 = up["position"] - Vector3(0, 0.6, 0) if up else at + Vector3(0, 6.5, 0)
	locked = true
	cam.make_current()
	var yaw := rotation.y
	var t := cam.create_tween()
	t.tween_method(func(k: float) -> void:
		cam.global_position = (at + Vector3(0, 1.8, 0)).lerp(top, smoothstep(0.0, 0.25, k))
		cam.global_rotation = Vector3(-0.32, yaw + TAU * smoothstep(0.08, 1.0, k), 0), 0.0, 1.0, 5.0)
	t.tween_callback(func() -> void:
		locked = false
		_camera.make_current()
		cam.queue_free())


## Le bruit de ses pas, deux fois par seconde.
func _footsteps(delta: float) -> void:
	_pace -= delta
	if _pace > 0.0 or horse:
		return
	_pace = 0.5
	var v := velocity.slide(Vector3.UP).length()
	if v > 0.8 and is_on_floor():
		FortManager.noise(global_position, FortManager.hear["accroupi" if crouched else ("course" if v > 5.5 else "marche")])


# ---- combat

## Les spectres peuvent-ils le voir ?
func is_target() -> bool:
	return hp > 0.0 and horse == null and not locked and not hud.is_choosing() and not FortManager.concealed


func attack(heavy := false) -> void:
	if horse or locked or stash:
		return
	if heavy:
		combat.heavy()
	else:
		combat.light()


## Bouton lourd enfoncé : le coup part, et se charge si l'on tient.
func press_heavy() -> void:
	if horse == null and not locked and stash == null:
		combat.press_heavy()


func press_dodge() -> void:
	recovering = 0.0
	if horse == null and not locked and stash == null:
		combat.dodger.press()


func lock_target() -> void:
	if horse == null and not locked and stash == null:
		combat.lock_on.toggle()


func guard() -> void:
	if horse == null and not locked and stash == null:
		combat.press_guard()


func dodge() -> void:
	recovering = 0.0
	if horse == null and not locked and stash == null:
		combat.dodge()


## Regard de l'aigle : spectres et objectifs visibles à travers les murs quelques secondes.
func eagle() -> void:
	ACQuestDirector.trigger_eagle_pulse(global_position)


func max_hp() -> float:
	return DifficultyScaler.player_health(Campaign.level()) + FortManager.bonus_health()


func power() -> float:
	var base := 22.0 + (6.0 if QuestManager.has_reward(&"pioche_resonnante") else 0.0) + (8.0 if QuestManager.has_reward(&"gantelet_cendre") else 0.0)
	base *= 1.08 if MercenaryManager.has_trophy(&"massacreur") else 1.0
	return base * DifficultyScaler.player_power(Campaign.level())


## Là où regarde la caméra, à plat.
func aim_direction() -> Vector3:
	return -global_basis.z


## Direction demandée par le joueur (manche, touches ou test).
func wish_direction() -> Vector3:
	return _wish


## Vers où le corps est tourné.
func body_heading() -> Vector3:
	return _knight.global_basis.z.slide(Vector3.UP).normalized()


func airborne() -> bool:
	return not is_on_floor() and _air > 0.12


## Léger mouvement de caméra dans le sens du coup.
func sway(dir: Vector3, amount: float) -> void:
	var local := global_basis.inverse() * dir
	_sway += Vector2(clampf(local.x, -1, 1) * 0.02 + 0.006, -1.6) * amount * float(touch.values["camera"])


## Courir s'entend.
func is_loud() -> bool:
	return Vector2(velocity.x, velocity.z).length() > 5.5


## Coup d'un spectre. Renvoie "parry", "block", "dodge" ou "hit".
func take_hit(damage: float, from: Vector3, ghost: Ghost = null) -> StringName:
	if hp <= 0.0 or locked or stash:
		return &"dodge"
	FortManager.noise(global_position, FortManager.hear["combat"])
	var out := combat.receive(ghost)
	if out in [&"dodge", &"parry"]:
		return out
	_calm = 0.0
	damage *= 0.7 if QuestManager.has_reward(&"eclat_cristallin") else 1.0
	hp -= damage * (0.2 if out == &"block" else 1.0)
	velocity += (global_position - from).slide(Vector3.UP).normalized() * (3.0 if out == &"block" else 7.0)
	if out == &"hit":
		combat.reel(0.75, ghost == null or ghost.heavy)
		shake(0.4)
		hud.hurt()
		Sfx.play(self, &"blesse")
	if hp <= 0.0:
		_fall()
	return out


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func _fall() -> void:
	crouched = false
	leave_stash()
	locked = true
	fell.emit()
	DifficultyScaler.on_fall()
	combat.reset()
	hud.fallen()
	await get_tree().create_timer(2.6).timeout
	for g: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
		g.reset()
	hp = max_hp()
	velocity = Vector3.ZERO
	global_position = checkpoint + Vector3(0, 0.2, 0)
	_safe = checkpoint
	locked = false


func mount(target: Horse) -> void:
	crouched = false
	horse = target
	horse.mount(self)
	($Shape as CollisionShape3D).set_deferred(&"disabled", true)
	velocity = Vector3.ZERO


func dismount() -> void:
	var spot := horse.dismount_spot()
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


## Souris et manche droit : la vitesse suit le même curseur que le pouce.
func _look(delta: Vector2) -> void:
	turn(delta * float(touch.values["regard_x"]) / float(MobileInputComponent.DEFAULTS["regard_x"]))


## Tourne la caméra, en radians. x : droite, y : bas.
func turn(delta: Vector2) -> void:
	delta *= 0.4 if combat.axe.camera_locked else 1.0
	if combat.lock_on.on():
		combat.lock_on.look(delta)
		return
	var limits := camera.pitch_limits()
	rotate_y(-delta.x)
	head.rotation.x = clampf(head.rotation.x - delta.y, limits.x, limits.y)


func running() -> bool:
	return Input.is_action_pressed(&"vk_run") or touch_move.length() > 0.92


func _physics_process(delta: float) -> void:
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if stick.length() > 0.15 and not hud.is_choosing():
		_look(stick * delta * 2.6)
	var wish := auto_direction
	if wish == Vector3.ZERO and not hud.is_choosing() and not locked:
		var input := Input.get_vector(&"vk_left", &"vk_right", &"vk_forward", &"vk_back") + touch_move
		wish = (basis * Vector3(input.x, 0, input.y)).limit_length(0.65 if strolling and not running() else 1.0)
	if horse:
		horse.ride(wish, running() or auto_direction != Vector3.ZERO, Input.is_action_just_pressed(&"vk_jump"), delta)
		global_position = horse.global_position
		_find_focus()
		return
	if stash:
		wish = Vector3.ZERO
	if running() and wish.length() > 0.5:
		crouched = false
	_wish = wish
	_footsteps(delta)
	if combat.director.running:
		return
	_calm += delta
	if _calm > 5.0 and hp > 0.0:
		hp = minf(max_hp(), hp + delta * ((22.0 if QuestManager.has_reward(&"ressort_automate") else 12.0) + (8.0 if MercenaryManager.has_trophy(&"alchimiste") else 0.0) + (6.0 if MissionManager.allied("passeurs") else 0.0)))
	slowed -= delta
	var speed := SNEAK if crouched else (RUN if running() or auto_direction != Vector3.ZERO else FIGHT_WALK if _knight.sheath.state != SwordSheath.State.HOLSTERED or combat.engaged() else WALK)
	var free := combat.state == ACCombatController.State.FREE and recovering <= 0.0
	var flat := Vector3(velocity.x, 0, velocity.z)
	speed = mover.rush(running() and not crouched, wish, flat, speed, free and not combat.engaged(), delta)
	if QuestManager.has_reward(&"carillon_givre"):
		speed *= 1.1
	if slowed > 0.0:
		speed *= 0.55
	recovering -= delta
	if recovering > 0.0:
		wish = Vector3.ZERO
	var pace := combat.drive(wish, speed, delta)
	if combat.follow_path():
		return
	if free and combat.state == ACCombatController.State.FREE:
		var next := mover.step(flat, pace, get_floor_normal() if is_on_floor() else Vector3.UP, is_on_floor(), delta)
		velocity.x = next.x
		velocity.z = next.z
		_hop_over(wish, delta)
	else: # gestes : la vitesse suit la courbe du geste, sans inertie de marche
		var grip := 11.0 if recovering > 0.0 else 90.0
		velocity.x = move_toward(velocity.x, pace.x, grip * delta)
		velocity.z = move_toward(velocity.z, pace.z, grip * delta)
		mover.felt = mover.felt.lerp(Vector3.ZERO, 1.0 - exp(-delta * 9.0))
	if Input.is_action_just_pressed(&"vk_jump") and not hud.is_choosing() and not locked and combat.jump():
		return
	combat.climb.catch(wish, delta)
	if combat.state == ACCombatController.State.CLIMB:
		return
	if is_on_floor():
		if Input.is_action_just_pressed(&"vk_jump") and not hud.is_choosing() and combat.state == ACCombatController.State.FREE:
			velocity.y = JUMP
			if recovering > 0.0:
				recovering = 0.0
				_knight.stop()
	else:
		velocity.y -= 14.0 * delta
	_step_up(wish, delta)
	_drop = maxf(_drop, -velocity.y)
	var before := global_position
	move_and_slide()
	_unstick(before, delta)
	_touch_down(delta)
	_remember_safe_ground(delta)
	if global_position.y < -40.0:
		return_to_safety()
	_find_focus()


## Chute puis réception : le choc suit la vitesse d'arrivée.
func _touch_down(delta: float) -> void:
	if not is_on_floor():
		_air += delta
		if _air > 0.22 and combat.state == ACCombatController.State.FREE:
			_knight.airborne()
		return
	combat.touch_down()
	var hard := _drop
	var flew := _air
	_drop = 0.0
	_air = 0.0
	if flew < 0.12 or hard < 3.0:
		return
	var free := combat.state == ACCombatController.State.FREE
	var force := remap(clampf(hard, HARD_LANDING, FULL_LANDING), HARD_LANDING, FULL_LANDING, 0.65, 1.0) if hard >= HARD_LANDING and free else 0.3
	_knight.global_position = global_position
	_knight.biome = _biome()
	_knight.land(force)
	FortManager.noise(global_position, float(FortManager.hear["chute"]) * force * (0.4 if crouched else 1.0))
	if force > 0.6:
		recovering = 0.5
		shake(0.35 + 0.4 * force)
		Sfx.play(self, &"brise")


## Matière du sol sous ses pieds, d'après le lieu.
func _biome() -> StringName:
	for node in get_tree().get_nodes_in_group(&"interiors"):
		var room := node as InteriorBase
		if room.plan.bounds().grow(2.0).has_point(room.to_local(global_position)):
			return MaterialLibrary.PLACES.get(StringName(room.monument_id), &"interieur")
	return &"neige"


## Gravats, muret bas : lancé contre un petit obstacle, il passe par-dessus sans qu'on le demande.
func _hop_over(wish: Vector3, delta: float) -> void:
	_hop_rest = _hop_rest + delta if is_on_wall() and wish.length() > 0.6 and is_on_floor() and auto_direction == Vector3.ZERO else 0.0
	if _hop_rest > 0.07:
		_hop_rest = 0.0
		combat.hop(wish.normalized())


## Au contact exact d'une arête, le moteur peut figer le corps alors que la voie est libre à quelques centimètres :
## s'il pousse sans avancer, il se soulève à peine et reprend sa marche.
func _unstick(before: Vector3, delta: float) -> void:
	var push := velocity.slide(Vector3.UP)
	if not is_on_floor() or push.length() < 1.0 or global_position.distance_to(before) > 0.004:
		_pinned = 0.0
		return
	_pinned += delta
	if _pinned > 0.06:
		_pinned = 0.0
		var lift := Vector3(0, 0.06, 0)
		if not test_move(global_transform, lift):
			global_position += lift
			move_and_collide(push * delta)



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
	_knight.visible = horse == null and stash == null and camera.length > 0.8
	_knight.low = crouched
	lantern.light_energy = lerpf(lantern.light_energy, _lantern_power * (0.18 if crouched or stash else 1.0), 1.0 - exp(-delta * 6.0))
	if horse: # caméra coincée contre un mur : on ne montre pas l'intérieur du cavalier
		horse.visible = camera.length > 1.9
	_knight.global_position = _knight.global_position.lerp(global_position, 1.0 - exp(-delta * 30.0)) if _knight.global_position.distance_to(global_position) < 2.0 else global_position
	var flat := Vector3(velocity.x, 0, velocity.z)
	combat.lock_on.aim(delta)
	var face := combat.facing()
	var stepping := combat.state in [ACCombatController.State.FREE, ACCombatController.State.GUARD]
	var hips := 0.0
	var back := false
	if face != Vector3.ZERO:
		# face à la cible ; le bassin accompagne un peu le pas de côté
		var side := flat.normalized().signed_angle_to(face.normalized(), Vector3.UP) if flat.length() > 0.6 and stepping else 0.0
		back = absf(side) > 1.9
		var twist := wrapf(side + PI, -PI, PI) if back else side
		_knight.rotation.y = lerp_angle(_knight.rotation.y, atan2(face.x, face.z) - twist * 0.3, 1.0 - exp(-delta * 16.0))
		hips = -twist * 0.7
	elif mover.pivot_left > 0.0 and stepping and _wish.length() > 0.1:
		_knight.rotation.y = lerp_angle(_knight.rotation.y, atan2(_wish.x, _wish.z), 1.0 - exp(-delta * 13.0))
	elif flat.length() > 0.4 and combat.state == ACCombatController.State.FREE:
		_knight.rotation.y = lerp_angle(_knight.rotation.y, atan2(flat.x, flat.z), 1.0 - exp(-delta * 10.0))
	_knight.armed(combat.danger(delta))
	if combat.state == ACCombatController.State.CLIMB:
		_knight.climb(combat.climb.speed)
	elif _air < 0.22:
		_knight.walk(-flat.length() if back else flat.length())
	animator.update(hips, delta)
	_sway = _sway.lerp(Vector2.ZERO, 1.0 - exp(-delta * 7.0))
	_camera.rotation.z = _sway.x
	camera.step(delta)
	_camera.fov = camera.fov + _sway.y
	_shake = move_toward(_shake, 0.0, delta * 1.6)
	_camera.h_offset = randf_range(-1, 1) * _shake * _shake * 0.35
	_camera.v_offset = randf_range(-1, 1) * _shake * _shake * 0.35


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
	if stash:
		hud.set_prompt("Sortir de la malle")
		return
	if horse:
		hud.set_prompt("Descendre de cheval" if horse.speed < 2.0 else "")
		return
	for node in get_tree().get_nodes_in_group(&"interactables"):
		var anchor := node as InteractableAnchor
		var to := anchor.global_position - global_position
		if anchor.label != "" and absf(to.y) < 2.0 and to.length() < best:
			best = to.length()
			_focus = anchor
	for node in get_tree().get_nodes_in_group(&"horses"):
		if (node as Horse).global_position.distance_to(global_position) < Horse.MOUNT_REACH:
			_near_horse = node
	hud.set_prompt(_focus.label if _focus else ("Monter à cheval" if _near_horse else "Lâcher" if combat.climb.on() else "Grimper" if combat.climb.near() else ""))
