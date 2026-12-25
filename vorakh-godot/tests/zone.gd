extends Node
## Essais du déplacement et du combat dans la zone d'essai, par les vraies commandes (événements tactiles et clavier).
## godot --headless --fixed-fps 60 --path . res://tests/zone.tscn -- mouvement|relief|esquive|combos|verrou|tactile|rafale|camera|escalade

var zone: TestZone
var p: Player
var c: ACCombatController
var fails := 0


func check(ok: bool, text: String) -> void:
	fails += 0 if ok else 1
	print("  %s  %s" % ["ok " if ok else "KO ", text])


func _ready() -> void:
	var mode := OS.get_cmdline_user_args()[0]
	QuestManager.save_path = "user://zq_%s.json" % mode
	Campaign.checkpoint_path = "user://zr_%s.json" % mode
	Campaign.combat_path = "user://zc_%s.json" % mode
	MercenaryManager.save_path = "user://zp_%s.json" % mode
	MissionManager.save_path = "user://zm_%s.json" % mode
	FortManager.save_path = "user://zf_%s.json" % mode
	MobileInputComponent.save_path = "user://zt_%s.cfg" % mode
	Campaign.new_game()
	zone = (load("res://scenes/TestZone.tscn") as PackedScene).instantiate()
	add_child(zone)
	p = zone.player
	c = p.combat
	await wait(30)
	if mode != "hache":
		p._knight.sheath.carry(false)
	await call("_" + mode)
	for path: String in [QuestManager.save_path, Campaign.checkpoint_path, Campaign.combat_path, MercenaryManager.save_path, MissionManager.save_path, FortManager.save_path, MobileInputComponent.save_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("== %s : %s" % [mode, "TOUT PASSE" if fails == 0 else "%d ECHEC(S)" % fails])
	get_tree().quit(mini(fails, 1))


func wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func until(test: Callable, limit: int) -> int:
	for i in limit:
		if test.call():
			return i
		await get_tree().physics_frame
	return limit


func home(at := Vector3(0, 0.02, 4), yaw := 0.0) -> void:
	p.touch_move = Vector2.ZERO
	c.reset()
	p.velocity = Vector3.ZERO
	p.mover.halt()
	p.global_position = at
	p.rotation.y = yaw
	p._knight.global_position = at
	p._knight.rotation.y = yaw + PI
	p.hp = p.max_hp()
	await wait(20)
	c.dodger.after = 0.0


func flat() -> float:
	return p.velocity.slide(Vector3.UP).length()


# ---------------- déplacement

func _mouvement() -> void:
	check(p.animator.missing().is_empty(), "tous les gestes attendus existent dans le modèle")
	# accélération progressive, allures
	p.touch_move = Vector2(0, -0.35)
	await wait(50)
	check(p.mover.gait == MovementComponent.Gait.SLOW and p._knight._anim.current_animation == &"marche", "manche à peine poussé : marche lente, %.1f m/s" % flat())
	p.touch_move = Vector2(0, -0.8)
	await wait(50)
	check(p._knight._anim.current_animation == &"marche" and flat() > 1.3 and flat() < 2.2 and p._knight.swagger > 0.9, "manche aux trois quarts : il marche tranquille, %.1f m/s" % flat())
	p.touch_move = Vector2(0, -1)
	await wait(40)
	check(p.mover.gait == MovementComponent.Gait.RUN and absf(flat() - Player.RUN) < 0.2, "manche à fond : course, %.1f m/s" % flat())
	await wait(70)
	check(p.mover.sprinting() and p._knight._anim.current_animation == &"sprint", "la course tenue devient sprint, %.1f m/s, foulée propre" % flat())
	var top := flat()
	var from := p.global_position
	p.touch_move = Vector2.ZERO
	var n := await until(func() -> bool: return flat() < 0.1, 90)
	check(n > 10 and n < 32, "lâché en plein sprint : il s'arrête en %.2f s et %.1f m" % [n / 60.0, p.global_position.distance_to(from)])
	await home()
	var speeds: Array[float] = []
	p.touch_move = Vector2(0, -1)
	for i in 30:
		await wait(1)
		speeds.append(flat())
	var jump := 0.0
	for i in range(1, speeds.size()):
		jump = maxf(jump, speeds[i] - speeds[i - 1])
	check(jump < 0.6 and speeds[4] < 4.0 and speeds[25] > 7.0, "départ progressif : %.1f m/s à 0,08 s, %.1f à 0,43 s, jamais de saut" % [speeds[4], speeds[25]])
	# demi-tour
	await wait(20)
	var z := p.global_position.z
	p.touch_move = Vector2(0, 1)
	var pivot := false
	var furthest := z
	for i in 60:
		await wait(1)
		pivot = pivot or p._knight._anim.current_animation == &"demitour"
		furthest = minf(furthest, p.global_position.z)
	check(pivot and z - furthest < 1.3 and p.velocity.z > 6.0, "demi-tour : il freine en %.1f m, pivote et repart à %.1f m/s" % [z - furthest, p.velocity.z])
	check(p.body_heading().z > 0.95, "le corps regarde là où il va")
	# virage
	p.touch_move = Vector2(1, 0)
	var slow := 99.0
	var turned := 0.0
	for i in 40:
		await wait(1)
		slow = minf(slow, flat())
		if turned == 0.0 and p.velocity.normalized().x > 0.96:
			turned = (i + 1) / 60.0
	check(turned > 0.08 and turned < 0.5, "virage à angle droit courbé en %.2f s, jamais sous %.1f m/s" % [turned, slow])
	# reculer et tourner autour de l'ennemi sans lui tourner le dos
	await home()
	var g := zone.place("mineur", Vector3(0, 0.05, 0.5), 1.0, false)
	g._player = p
	g.set_physics_process(true)
	await wait(6)
	c.lock_on.toggle()
	await wait(20)
	for q: Array in [[Vector2(0, 0.7), "recule"], [Vector2(0.7, 0), "va à droite"], [Vector2(-0.7, 0), "va à gauche"]]:
		p.touch_move = q[0]
		await wait(45)
		var face := p.body_heading().dot(c.to_target().normalized())
		check(face > 0.8 and flat() > 1.0, "%s face à l'ennemi (%.0f° d'écart, %.1f m/s)" % [q[1], rad_to_deg(acos(clampf(face, -1, 1))), flat()])
	check(absf(p.animator.warp.hips) > 0.3, "le bassin suit la marche, le buste la cible (%.0f°)" % rad_to_deg(p.animator.warp.hips))
	p.touch_move = Vector2(1, 0)
	var least := 9.0
	for i in 200:
		p.touch_move = Vector2(0.8, 0)
		await wait(1)
		least = minf(least, p.aim_direction().dot(c.to_target().normalized()))
	check(least > 0.9, "la caméra tient la cible pendant le tour complet")


func _relief() -> void:
	# pentes
	for q: Array in [[-18.0, 15, 0.0], [-13.0, 25, 0.0], [-8.0, 35, 0.0]]:
		await home(Vector3(q[0], 0.02, -13.0))
		p.touch_move = Vector2(0, -1)
		var v := 0.0
		var off := 0
		for i in 130:
			await wait(1)
			if p.global_position.y > 0.5 and p.global_position.z > -22.0:
				v = maxf(v, flat()) if v == 0.0 else lerpf(v, flat(), 0.1)
				off += 0 if p.is_on_floor() else 1
			if p.global_position.z < -24.5:
				break
		var top := p.global_position.y
		check(top > 7.0 * tan(deg_to_rad(q[1])) - 0.1 and off < 4, "pente de %d° montée à %.1f m/s, sans décoller" % [q[1], v])
		p.touch_move = Vector2(0, 1)
		off = 0
		for i in 130:
			await wait(1)
			if p.global_position.y > 0.4 and p.global_position.y < top - 0.3:
				off += 0 if p.is_on_floor() else 1
		check(p.global_position.y < 0.1 and off < 6, "redescendue les pieds au sol (%d images en l'air)" % off)
	# marches
	await home(Vector3(4, 0.02, -13))
	p.touch_move = Vector2(0, -0.8)
	await wait(130)
	check(p.global_position.y > 1.1, "marches montées sans saut")
	# petits obstacles enjambés seuls, mur refusé
	for q: Array in [[10.0, 0.5, true], [14.5, 0.7, true], [23.5, 3.0, false]]:
		await home(Vector3(q[0], 0.02, -12.5))
		p.touch_move = Vector2(0, -0.9)
		await wait(110)
		check((p.global_position.z < -17.5) == q[2], "obstacle de %.1f m : %s" % [q[1], "franchi dans l'élan" if q[2] else "arrête Vaelen"])
	# pieds sur la pente et les gravats
	await home(Vector3(-13.0, 1.75, -19.5), PI / 2.0)
	await wait(60)
	var feet := p.animator.feet
	check(absf(feet.offset[0] - feet.offset[1]) > 0.06, "en travers de la pente, un pied plus haut que l'autre de %.0f cm" % (absf(feet.offset[0] - feet.offset[1]) * 100))
	check(maxf(absf(feet.gap[0]), absf(feet.gap[1])) < 0.02, "semelles à moins de %.0f mm de leur appui" % (maxf(absf(feet.gap[0]), absf(feet.gap[1])) * 1000))
	await home(Vector3(-23, 0.4, 5))
	var steps := [0]
	feet.stepped.connect(func(_s: int, _a: Vector3) -> void: steps[0] += 1)
	p.rotation.y = PI
	p.touch_move = Vector2(-0.2, -0.75)
	var lift := 0.0
	for i in 150:
		await wait(1)
		lift = maxf(lift, maxf(absf(feet.offset[0]), absf(feet.offset[1])))
	check(lift > 0.03 and p.global_position.z > 10.0, "gravats traversés, appuis corrigés jusqu'à %.0f cm" % (lift * 100))
	check(steps[0] >= 5 and steps[0] <= 9, "%d pas entendus en 2,5 s (foulée de 0,37 s)" % steps[0])


# ---------------- esquive

func _tap(frames := 3) -> void:
	p.press_dodge()
	await wait(frames)
	c.dodger.release()


func _esquive() -> void:
	var g := zone.place("mineur", Vector3(0, 0.05, 1.0), 1.0, false)
	g._player = p
	var K := DodgeComponent.Kind
	# chaque direction, bouton bref
	for q: Array in [[Vector2(0, 0), K.NEUTRAL, "manche au repos", 0.8, 1.9], [Vector2(-1, 0), K.LEFT, "gauche", 1.8, 2.8], [Vector2(1, 0), K.RIGHT, "droite", 1.8, 2.8], [Vector2(0, 1), K.BACK, "arrière", 2.2, 3.4], [Vector2(0, -1), K.FORWARD, "avant", 0.4, 3.3]]:
		await home(Vector3(0, 0.02, 5.2))
		c.lock_on.toggle()
		await wait(25)
		p.touch_move = q[0]
		await wait(1)
		var from := p.global_position
		p.press_dodge()
		var at_once: bool = c.state == ACCombatController.State.DODGE and c.dodger.kind == q[1]
		await wait(3)
		c.dodger.release()
		p.touch_move = Vector2.ZERO
		var clip := p._knight._anim.current_animation
		var back := await until(func() -> bool: return c.state == ACCombatController.State.FREE, 60)
		await wait(8)
		var d := (p.global_position - from).slide(Vector3.UP).length()
		check(at_once and d > q[3] and d < q[4], "%s + appui bref : %s dans l'image même, %.1f m, geste %s, rendu en %.2f s" % [q[2], K.keys()[q[1]], d, clip, (back + 3) / 60.0])
		check(p.body_heading().dot(c.to_target().normalized()) > 0.85, "   il reste tourné vers l'ennemi")
	# tenu : roulade, dans les huit directions
	for i in 8:
		await home(Vector3(0, 0.02, 9))
		var a := TAU * i / 8.0
		p.touch_move = Vector2(sin(a), -cos(a))
		var want := (p.basis * Vector3(sin(a), 0, -cos(a)))
		await wait(1)
		var from := p.global_position
		p.press_dodge()
		var rolled := await until(func() -> bool: return c.dodger.kind == K.ROLL, 30)
		var safe := 0
		for j in 60:
			if c.dodger.safe_left > 0.0:
				safe += 1
			if c.state != ACCombatController.State.DODGE:
				break
			await wait(1)
		c.dodger.release()
		var d := (p.global_position - from).slide(Vector3.UP)
		if i % 2 == 0 or d.normalized().dot(want) < 0.96:
			check(rolled >= 8 and rolled <= 12 and d.length() > 4.0 and d.normalized().dot(want) > 0.96, "tenu, cap %d° : roulade après %.2f s, %.1f m, protégé %.2f s sur 0,62" % [rad_to_deg(a), rolled / 60.0, d.length(), safe / 60.0])
	# invulnérabilité puis vulnérabilité, à l'image près
	await home(Vector3(0, 0.02, 9))
	p.press_dodge()
	c.dodger.release()
	check(p.take_hit(10, g.global_position, g) == &"dodge", "protégé dès l'appui")
	await wait(18)
	check(p.take_hit(1, g.global_position, null) == &"hit", "plus protégé 0,30 s après un pas court")
	await wait(50)
	# seconde esquive immédiate : moins sûre
	await home(Vector3(0, 0.02, 9))
	await _tap(2)
	await until(func() -> bool: return c.state == ACCombatController.State.FREE, 60)
	c.dodger.press()
	check(c.dodger.safe_left < 0.2, "réesquiver aussitôt protège moins (%.2f s)" % c.dodger.safe_left)
	c.dodger.release()
	# pas dans le vide
	# esquive parfaite puis contre
	await home(Vector3(0, 0.02, 3.2))
	g.reset()
	g.global_position = Vector3(0, 0.05, 1.0)
	g._player = p
	g._enter(Ghost.Mood.CIRCLE)
	g._cooldown = 1e9
	c.focus(g)
	g._begin_attack(true, 0.0)
	await until(func() -> bool: return g.time_to_hit() < 0.15, 120)
	p.touch_move = Vector2(1, 0)
	await wait(1)
	p.press_dodge()
	c.dodger.release()
	p.touch_move = Vector2.ZERO
	check(c.dodger.is_perfect and Engine.time_scale < 0.5, "coup lourd esquivé au dernier instant : esquive parfaite, temps suspendu")
	check(p._knight._anim.current_animation == &"parfaite" and p.touch.last_buzz == 60, "geste propre, vibration")
	await until(func() -> bool: return Engine.time_scale == 1.0, 120)
	check(p.hp >= p.max_hp() - 0.1, "aucun dégât")
	await until(func() -> bool: return c.state == ACCombatController.State.FREE, 60)
	var life := g.hp
	p.attack()
	check(c.move == "contre", "l'attaque devient le contre (%s)" % c._clip)
	await wait(40)
	check(g.hp < life - p.power() * 1.0 or not g.alive(), "contre : %.0f points, un coup normal en fait %.0f" % [life - g.hp, p.power() * float(g.stats["damage_taken"])])
	# trop tôt : rien de parfait
	await home(Vector3(0, 0.02, 3.2))
	g.reset()
	g.global_position = Vector3(0, 0.05, 1.0)
	g._enter(Ghost.Mood.CIRCLE)
	g._cooldown = 1e9
	g._begin_attack(true, 0.0)
	await wait(12)
	p.press_dodge()
	c.dodger.release()
	check(not c.dodger.is_perfect and Engine.time_scale == 1.0, "trop tôt : esquive simple, pas de cadeau")


# ---------------- attaques

func _strike_now(limit := 90) -> Array:
	var seen := []
	for i in limit:
		if c.state == ACCombatController.State.STRIKE and (seen.is_empty() or seen[-1] != c._clip):
			seen.append(c._clip)
		await wait(1)
	return seen


func _dummy(at := Vector3(0, 0.05, 1.6)) -> Ghost:
	for f in zone.foes():
		zone.remove_child(f)
		f.queue_free()
	var g := zone.place("revenant", at, 1.0, false)
	g._player = p
	g.max_hp = 1e6
	g.hp = 1e6
	g.max_posture = 1e6
	g.stats["ai_tier"] = 1
	return g


func _combos() -> void:
	for two: bool in [false, true]:
		await home()
		if c.two_hands != two:
			c.switch_stance()
		var n := "2" if two else "1"
		var who := "deux mains" if two else "une main"
		var g := _dummy()
		await wait(10)
		# léger, léger, lourd
		var seen := []
		var hits := [0]
		for what: String in ["L", "L", "H"]:
			var before := g.hp
			if what == "H":
				p.attack(true)
			else:
				p.attack()
			var said := await until(func() -> bool: return g.hp < before, 90)
			seen.append(String(c._clip))
			hits[0] += 1 if said < 90 else 0
			if said >= 90:
				print("     manqué : ", what, " à ", c.to_target().length(), " m, état ", c.state, " instant ", c._t)
		check(hits[0] == 3 and seen[2] == "cyclone" + n, "%s : rapide, rapide, lourd = %s" % [who, seen])
		await until(func() -> bool: return c.state == ACCombatController.State.FREE, 120)
		# aucune attaque ne frappe sans préparation
		var first := 99
		for q: Array in [["léger", false], ["lourd", true]]:
			await home()
			g = _dummy()
			await wait(6)
			var life := g.hp
			p.attack(q[1])
			var t := await until(func() -> bool: return g.hp < life, 90)
			first = mini(first, t)
			check(t >= 15 and t < 60, "   coup %s : %.2f s de préparation avant l'impact" % [q[0], t / 60.0])
		# esquive de côté, rapide, lourd
		await home()
		g = _dummy(Vector3(0, 0.05, 0.8))
		await wait(6)
		c.lock_on.toggle()
		p.touch_move = Vector2(-1, 0)
		await wait(1)
		p.press_dodge()
		c.dodger.release()
		p.touch_move = Vector2.ZERO
		await wait(4)
		p.attack() # demandé pendant l'esquive
		var got := await _strike_now(40)
		p.attack(true)
		got += await _strike_now(60)
		check(got.size() >= 2 and got[0] == StringName("suite" + n), "   esquive, rapide, lourd = %s : rien de perdu" % [got])
		await until(func() -> bool: return c.state == ACCombatController.State.FREE, 120)
		# chargé
		var harm := []
		for hold: int in [2, 85]:
			await home()
			g = _dummy()
			await wait(6)
			var life := g.hp
			p.press_heavy()
			await wait(hold)
			c.release_heavy()
			await until(func() -> bool: return g.hp < life, 90)
			harm.append(life - g.hp)
			if hold > 9:
				check(c.move == "brise", "   lourd tenu : coup chargé (%s)" % c._clip)
			await until(func() -> bool: return c.state == ACCombatController.State.FREE, 120)
		check(harm[0] > 0 and harm[1] > harm[0] * 1.8, "   relâché tout de suite %.0f points, chargé à fond %.0f" % harm)
		# élan
		await home(Vector3(0, 0.02, 12))
		g = _dummy(Vector3(0, 0.05, 1.5))
		p.touch_move = Vector2(0, -1)
		await until(func() -> bool: return p.global_position.z < 6.3, 120)
		var life2 := g.hp
		var from := p.global_position
		p.attack()
		var clip := c._clip
		p.touch_move = Vector2.ZERO
		await until(func() -> bool: return g.hp < life2, 60)
		check(clip == StringName("elan" + n) and g.hp < life2, "   en pleine course : attaque d'élan sur %.1f m, elle touche" % p.global_position.distance_to(from))
		await until(func() -> bool: return c.state == ACCombatController.State.FREE, 120)
		# aérien
		await home(Vector3(0, 0.02, 3.6))
		g = _dummy(Vector3(0, 0.05, 1.6))
		p.velocity.y = Player.JUMP
		p.global_position.y += 0.1
		await wait(16)
		life2 = g.hp
		p.attack()
		var plunging := c.state == ACCombatController.State.PLUNGE
		await until(func() -> bool: return g.hp < life2, 90)
		check(plunging and c.move == "aplomb" and g.hp < life2, "   en l'air : la lame tombe avec lui et touche à la réception")
		await until(func() -> bool: return c.state == ACCombatController.State.FREE, 120)
		# circulaire : devant et derrière
		await home()
		g = _dummy(Vector3(0, 0.05, 2.0))
		var g2 := zone.place("neige", Vector3(0, 0.05, 6.2), 1.0, false)
		g2.max_hp = 1e6
		g2.hp = 1e6
		await wait(8)
		p.attack(true)
		await until(func() -> bool: return c._landed, 60)
		await wait(30)
		if g.hp >= 1e6 or g2.hp >= 1e6:
			print("     ", c.move, " ", g.global_position, g.hp, g2.global_position, g2.hp, p.global_position, " humeurs ", g.mood, g2.mood)
		check(c.move == "cyclone" and g.hp < 1e6 and g2.hp < 1e6, "   encerclé : coup circulaire, touché devant et derrière")
		await until(func() -> bool: return c.state == ACCombatController.State.FREE, 120)
		# recul de l'ennemi touché
		var pushed := []
		for big: bool in [false, true]:
			await home()
			g = _dummy()
			await wait(6)
			var at := g.global_position
			g.take_hit(1.0, p.global_position, 1.0, big)
			await wait(30)
			pushed.append(g.global_position.distance_to(at))
		check(pushed[0] > 0.3 and pushed[0] < 1.5 and pushed[1] > pushed[0] and pushed[1] < 3.0, "   touché, l'ennemi recule de %.1f m (léger) et %.1f m (lourd)" % pushed)
	check(p._knight.hold.grip_gap < 0.03, "main gauche sur la poignée (%.0f mm)" % (p._knight.hold.grip_gap * 1000))


# ---------------- verrouillage

func _verrou() -> void:
	await home(Vector3(0, 0.02, 8))
	var trio: Array[Ghost] = []
	for x: float in [-4.0, 0.0, 4.0]:
		var g := zone.place("neige", Vector3(x, 0.05, 1.0), 1.0, false)
		g._player = p
		trio.append(g)
	await wait(6)
	for g in trio:
		g.set_physics_process(true)
		g.ring = g.global_position.distance_to(p.global_position)
	p.lock_target()
	check(c.lock_on.target == trio[1], "verrouille celui qu'on regarde")
	p._look(Vector2(0.4, 0))
	await wait(2)
	check(c.lock_on.target == trio[2], "coup de regard à droite : cible de droite")
	await wait(30)
	for i in 2:
		p._look(Vector2(-0.4, 0))
		await wait(30)
	check(c.lock_on.target == trio[0], "deux coups à gauche : cible de gauche")
	var yaw := p.rotation.y
	await wait(20)
	check(absf(angle_difference(yaw, p.rotation.y)) < 0.06, "la caméra s'est posée")
	trio[0].die(false)
	await wait(3)
	check(c.lock_on.on() and c.lock_on.target != trio[0], "cible tombée : passe à la suivante")
	p.lock_target()
	check(not c.lock_on.on(), "second appui : relâche")
	for g in zone.foes():
		zone.remove_child(g)
		g.queue_free()
	# colosse
	await home(Vector3(0, 0.02, 8))
	var big := zone.place("revenant", Vector3(0, 0.05, 1.0), 2.4)
	big._player = p
	big._spot()
	await wait(10)
	p.lock_target()
	await wait(70)
	check(p.arm.spring_length > 5.0, "colosse de %.1f m : la caméra recule à %.1f m" % [1.8 * big.stature, p.arm.spring_length])
	var cam := p._camera
	var head := cam.unproject_position(big.head_position())
	var view := get_viewport().get_visible_rect()
	check(not cam.is_position_behind(big.head_position()) and view.grow(40).has_point(head), "sa tête reste dans l'image")
	# le combat complet, à la loyale : esquives au dernier moment, coups dans les ouvertures
	p.hp = p.max_hp()
	var perfects := [0]
	c.dodger.perfect.connect(func(_g: Ghost) -> void: perfects[0] += 1)
	var frames := 0
	for i in 5400:
		frames = i
		if not big.alive() or p.hp <= 0.0:
			break
		var gap := c.to_target().length()
		p.touch_move = Vector2.ZERO
		if big.time_to_hit() < 0.16 and c.state != ACCombatController.State.DODGE:
			p.touch_move = Vector2(1 if i % 2 else -1, 0)
			await wait(1)
			p.press_dodge()
			c.dodger.release()
		elif big.time_to_hit() > 0.5 and c.state == ACCombatController.State.FREE:
			if gap > 3.2:
				p.touch_move = Vector2(0, -0.8)
			else:
				p.attack()
		await wait(1)
	check(not big.alive() and p.hp > 0.0, "colosse vaincu en %.0f s de jeu, %d esquives parfaites, vie %.0f / %.0f" % [frames / 60.0, perfects[0], p.hp, p.max_hp()])
	# mur entre les deux : il lâche
	await until(func() -> bool: return not c.director.running, 300)
	Engine.time_scale = 1.0
	await home(Vector3(0, 0.02, 8))
	var far := zone.place("neige", Vector3(0, 0.05, 0.0), 1.0, false)
	await wait(4)
	p.lock_target()
	var ok := c.lock_on.on()
	zone._block(Vector3(0, 2, 4), Vector3(14, 4, 0.5), StandardMaterial3D.new())
	far.set_physics_process(false)
	await wait(170)
	check(ok and not c.lock_on.on(), "cachée derrière un mur 2,5 s : la cible est relâchée")


# ---------------- tactile

func _touch(finger: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = at
	e.pressed = down
	get_viewport().push_input(e, true)


func _drag(finger: int, at: Vector2, by := Vector2.ZERO) -> void:
	var e := InputEventScreenDrag.new()
	e.index = finger
	e.position = at
	e.relative = by
	get_viewport().push_input(e, true)


func _pad() -> TouchPad:
	var t := TouchPad.new()
	t.player = p
	p.hud.touch = t
	p.hud.add_child(t)
	return t


## Un glissé du pouce droit de n px en t secondes, à fps images par seconde. Rend les degrés tournés.
func _swipe(t: TouchPad, n: float, secs: float, fps: int) -> float:
	var l := TouchLook.new()
	l.touch = p.touch
	l.press(Vector2(500, 200))
	var frames := roundi(secs * fps)
	var sum := 0.0
	for i in frames:
		l.drag(Vector2(500 + (n + 4.0) * (i + 1) / frames, 200))
		sum += l.step(1.0 / fps).x
	l.release()
	for i in fps * 2:
		sum += l.step(1.0 / fps).x
	return rad_to_deg(sum)


func _camera() -> void:
	var t := _pad()
	var rig := p.camera
	await wait(3)
	# calques
	var order := CameraProfile.of("calques")
	var layers := [(t._stick_view.get_parent() as CanvasLayer).layer, (t._button_view.get_parent() as CanvasLayer).layer, p.hud.layer, p.hud.menus.layer]
	check(layers == [2, 3, 4, 5] and int(order["TouchPad_Camera"]) == 1 and p.hud.panel.get_parent() == p.hud.menus and p.hud.settings.get_parent() == p.hud.menus, "calques : caméra 1, manche, boutons, affichage, menus %s" % [layers])
	var stops := p.hud.find_children("*", "Control", true, false).filter(func(c_: Control) -> bool: return c_.get_canvas_layer_node() == p.hud and c_.is_visible_in_tree() and c_.mouse_filter == Control.MOUSE_FILTER_STOP)
	check(stops.is_empty(), "affichage passif : rien n'arrête le doigt %s" % [stops])
	# sensibilité, accélération, indépendance aux images par seconde
	var slow := [30, 60, 120].map(func(f: int) -> float: return _swipe(t, 200, 1.0, f))
	check(slow.all(func(a: float) -> bool: return absf(a - 44.0) < 0.5), "200 px lents : %.1f / %.1f / %.1f° à 30, 60, 120 images/s (attendu 44)" % slow)
	var fast := [30, 60, 120].map(func(f: int) -> float: return _swipe(t, 400, 0.12, f))
	check(fast.min() > 105.0 and fast.max() < 200.0 and fast.max() / fast.min() < 1.12, "400 px d'un coup : %.0f / %.0f / %.0f° au lieu de 88" % fast)
	check(absf(TouchLook.gain(2400.0) - pow(2.0, 0.4)) < 0.001 and TouchLook.gain(1200.0) == 1.0, "courbe x^1,4 au-dessus de 1200 px/s")
	# tremblement du pouce posé
	var l := TouchLook.new()
	l.touch = p.touch
	l.press(Vector2(500, 200))
	l.drag(Vector2(540, 200))
	for i in 60:
		l.step(1.0 / 60)
	var jitter := 0.0
	for i in 120:
		l.drag(Vector2(540, 200) + Vector2(sin(i * 1.7), cos(i * 2.3)) * 1.4)
		jitter += l.step(1.0 / 60).length()
	check(rad_to_deg(jitter) < 0.5, "pouce posé qui tremble : %.2f° en 2 s" % rad_to_deg(jitter))
	p.touch.put("inverser_y", 1.0)
	l.drop()
	l.press(Vector2.ZERO)
	l.drag(Vector2(0, 50))
	check(l.step(0.1).y < 0.0, "inversion verticale")
	p.touch.reset_all()
	var a := CameraProfile.spring(0, 0, 1, 0.4, 0.1)
	var b := [0.0, 0.0]
	for i in 12:
		b = CameraProfile.spring(b[0], b[1], 1, 0.4, 0.1 / 12)
	check(absf(a[0] - b[0]) < 0.0001, "ressort : même valeur en 1 pas ou en 12")
	# un doigt, une zone
	await home()
	var view := t.size
	_touch(0, Vector2(200, view.y - 200), true)
	_drag(0, Vector2(200, view.y - 280))
	_touch(1, Vector2(view.x * 0.6, 300), true)
	_touch(2, t._spot("Garde"), true)
	_drag(2, t._spot("Garde") + Vector2(-90, 0))
	check(t._move_id == 0 and t._look_id == 1 and not t._slid.has(2), "trois doigts : manche, caméra et bouton gardent chacun le leur")
	_drag(0, Vector2(view.x * 0.7, 300)) # le pouce gauche déborde à droite
	check(t._move_id == 0 and t._look_id == 1, "pouce qui sort de sa zone : il reste au manche")
	_touch(1, Vector2(view.x * 0.6, 300), false)
	p.hud.open_settings()
	await wait(2)
	check(t._move_id < 0 and t._on.is_empty() and p.touch_move == Vector2.ZERO, "menu ouvert : tous les doigts sont lâchés")
	p.hud.settings.page = "Caméra"
	p.hud.settings._fill()
	await wait(2)
	check(p.hud.settings._panel.size.y < 600.0, "page Caméra : %.0f de haut, tient sur un téléphone" % p.hud.settings._panel.size.y)
	p.hud.settings.close()
	_touch(0, Vector2.ZERO, false)
	_touch(2, Vector2.ZERO, false)
	# états et cadrage
	await home(Vector3(0, 0.02, 25))
	await wait(60)
	check(rig.state == CameraRig.State.EXPLORATION and absf(rig.length - 4.12) < 0.1 and absf(p._camera.fov - 60.0) < 0.5, "exploration : %.2f m, %.0f°" % [rig.length, p._camera.fov])
	await home(Vector3(-35, 0.02, 14))
	await wait(70)
	check(rig.state == CameraRig.State.COULOIR and rig.length < 2.7 and absf(p._camera.fov - 58.0) < 0.6, "couloir : %.2f m, %.0f°" % [rig.length, p._camera.fov])
	# mur derrière lui : on recule la caméra dedans en tournant d'un coup
	await home(Vector3(0, 0.02, 43.3))
	p.rotation.y = PI / 2.0 # le long du mur
	await wait(60)
	var free := rig.length
	var jump := 0.0
	var inside := 0
	var last := rig.length
	for i in 60: # quart de tour en une seconde : le mur passe dans son dos
		p.rotation.y -= PI / 2.0 / 60.0
		await wait(1)
		jump = maxf(jump, absf(rig.length - last))
		last = rig.length
		inside += int(p._camera.global_position.z > 44.5)
	check(rig.length < 1.4 and jump < 0.3 and inside == 0, "mur dans le dos : de %.1f à %.1f m, %.0f cm par image au plus, %d image dans le mur" % [free, rig.length, jump * 100, inside])
	check(p._camera.global_position.distance_to(p.head.global_position) > 0.6, "jamais sur le visage : %.2f m" % p._camera.global_position.distance_to(p.head.global_position))
	p.rotation.y = PI / 2.0
	await wait(1)
	jump = absf(rig.length - last)
	await wait(110)
	check(jump < 0.05 and rig.length > 3.5, "mur quitté : elle repart en douceur, %.1f m" % rig.length)
	p.head.rotation.x = 0.0
	p._look(Vector2(0, -9))
	check(absf(rad_to_deg(p.head.rotation.x) - 60.0) < 0.1, "inclinaison bornée : %.0f°" % rad_to_deg(p.head.rotation.x))
	# trois ennemis contre un mur, cible verrouillée
	await home(Vector3(0, 0.02, 41.5), 0.0)
	p.head.rotation.x = 0.0
	var pack: Array[Ghost] = []
	for x: float in [-2.5, 0.0, 2.5]:
		var g := zone.place("neige", Vector3(x, 0.05, 37.5), 1.0, false)
		g._player = p
		g._spot()
		pack.append(g)
	await wait(12)
	for g in pack:
		g.set_physics_process(true)
	p.lock_target()
	var seen := 0
	var close := 9.0
	for i in 150:
		p.hp = p.max_hp()
		await wait(1)
		if i < 30 or not c.lock_on.on():
			continue
		var at := c.lock_on.point()
		seen += int(not p._camera.is_position_behind(at) and get_viewport().get_visible_rect().has_point(p._camera.unproject_position(at)))
		close = minf(close, p._camera.global_position.distance_to(p.head.global_position))
	check(rig.state == CameraRig.State.VERROU and rig.crowd == 3 and seen >= 118, "trois ennemis, dos au mur : cible à l'image %d fois sur 120, caméra à %.2f m au moins" % [seen, close])
	p.lock_target()
	for g in pack:
		zone.remove_child(g)
		g.queue_free()
	# la caméra suit la marche, et l'aide se coupe
	await home(Vector3(0, 0.02, 25))
	t.look.still = 5.0
	var yaw := p.rotation.y
	_touch(0, Vector2(200, view.y - 200), true)
	_drag(0, Vector2(280, view.y - 200))
	await wait(60)
	check(p.rotation.y < yaw - 0.25, "marche de côté : la caméra suit de %.0f° en 1 s" % rad_to_deg(yaw - p.rotation.y))
	p.touch.put("suivi", 0.0)
	yaw = p.rotation.y
	await wait(30)
	check(is_equal_approx(p.rotation.y, yaw), "suivi à zéro : elle ne bouge plus seule")
	_touch(0, Vector2.ZERO, false)


func _escalade() -> void:
	var t := _pad()
	await home(Vector3(-32, 0.02, -4.9))
	var view := t.size
	await wait(5)
	check(p.hud.prompt.text == "Grimper" and t.shown("Agir"), "devant la paroi : « Grimper » s'affiche")
	var r := ClimbComponent.survey(zone.get_world_3d().direct_space_state, Vector3(-32, 0.02, -4.9), Vector3(0, 0, -1), [p.get_rid()])
	check(not r.is_empty() and absf(r["haut"] - 5.0) < 0.05, "mesure de la paroi : %s" % r)
	_touch(3, t._spot("Saut"), true)
	_touch(3, t._spot("Saut"), false)
	await wait(6)
	check(c.climb.on(), "Saut : il s'accroche")
	await wait(20)
	check(absf(p.global_position.y - 0.12) < 0.1 and p._knight._anim.current_animation == &"grimpe" and is_zero_approx(p._knight._anim.speed_scale), "accroché, immobile")
	check(p._knight.sheath.state == SwordSheath.State.HOLSTERED, "mains libres")
	_touch(0, Vector2(200, view.y - 200), true)
	_drag(0, Vector2(200, view.y - 280))
	await wait(60)
	var y := p.global_position.y
	check(y > 0.9 and y < 1.5, "manche vers le haut : %.2f m en 1 s" % y)
	check(p.camera.state == CameraRig.State.ESCALADE and absf(p.camera.length - 4.72) < 0.15 and p.camera.pitch_limits().y > 1.2, "caméra : %.2f m, regard jusqu'à %.0f°" % [p.camera.length, rad_to_deg(p.camera.pitch_limits().y)])
	# le doigt sur Saut reste à Saut
	var yaw := p.rotation.y
	_touch(3, t._spot("Saut"), true)
	await wait(2)
	_drag(3, t._spot("Saut") + Vector2(-200, 0))
	await wait(16)
	check(p.global_position.y > y + 0.6 and t._look_id < 0 and absf(angle_difference(yaw, p.rotation.y)) < 0.02, "bond : +%.2f m, le doigt glisse sans voler la caméra" % (p.global_position.y - y))
	_touch(3, Vector2.ZERO, false)
	# le pouce droit tient la caméra : pas d'alignement forcé
	_drag(0, Vector2(200, view.y - 200))
	p.rotation.y = 0.6
	t.look.still = 0.0
	await wait(10)
	check(absf(p.rotation.y - 0.6) < 0.02, "pouce sur la caméra : elle ne se réaligne pas")
	await wait(120)
	check(absf(p.rotation.y) < 0.1, "pouce levé : elle se remet doucement face au mur")
	_drag(0, Vector2(200, view.y - 280))
	var step := [0.0, p._camera.global_position]
	var watch := func() -> void:
		step[0] = maxf(step[0], p._camera.global_position.distance_to(step[1]))
		step[1] = p._camera.global_position
	var took := await until(func() -> bool:
		watch.call()
		return p.global_position.y > 4.95 and c.state == ACCombatController.State.FREE, 400)
	for i in 40:
		await wait(1)
		watch.call()
	check(p.is_on_floor() and p.global_position.y > 4.9 and p.global_position.z < -6.2, "au sommet après %.1f s : %s" % [took / 60.0, p.global_position.snappedf(0.01)])
	check(step[0] < 0.32, "rebord franchi : la caméra ne saute pas (%.0f cm par image au plus)" % (step[0] * 100))
	_touch(0, Vector2.ZERO, false)
	# lâcher, puis se rattraper en l'air
	await home(Vector3(-32, 0.02, -4.9))
	p.use()
	check(c.climb.on(), "Agir accroche aussi")
	p.touch_move = Vector2(0, -0.9)
	await wait(100)
	p.touch_move = Vector2.ZERO
	p.crouch()
	await wait(2)
	check(not c.climb.on() and p.velocity.y < 0.0, "Bas : il lâche")
	await wait(30)
	await home(Vector3(-32, 0.02, -4.6))
	p.velocity = Vector3(0, 6, -3)
	p.touch_move = Vector2(0, -0.8)
	check(await until(func() -> bool: return c.climb.on(), 60) < 40, "saut vers la paroi : il se rattrape")
	c.reel()
	await wait(3)
	check(not c.climb.on(), "un coup le décroche")
	p.touch_move = Vector2.ZERO
	await wait(60)
	check(p.is_on_floor() and c.state == ACCombatController.State.FREE, "retombé, maître de ses gestes")


func _tactile() -> void:
	var t := _pad()
	await wait(3)
	await home()
	await wait(300)
	var seen := MobileInputComponent.BASE.keys().filter(func(id: String) -> bool: return t.shown(id))
	check(seen.size() == 4 and "Plus" in seen, "au calme, quatre boutons : %s" % [seen])
	var foe := _dummy(Vector3(0, 0.05, 1.2))
	await wait(60)
	seen = MobileInputComponent.BASE.keys().filter(func(id: String) -> bool: return t.shown(id))
	check("Lourd" in seen and "Garde" in seen and "Cible" in seen and "Épée" in seen and not "Place" in seen, "en danger : %s" % [seen])
	zone.remove_child(foe)
	foe.queue_free()
	_touch(9, t._spot("Plus"), true)
	_touch(9, t._spot("Plus"), false)
	check(MobileInputComponent.BASE.keys().all(func(id: String) -> bool: return t.shown(id)), "« Plus » : tous les boutons")
	t.more = 999.0
	var view := get_viewport().get_visible_rect().size
	# deux pouces à la fois, latence
	_touch(0, Vector2(200, view.y - 200), true)
	_drag(0, Vector2(200, view.y - 290))
	check(p.touch_move.y < -0.85 and not p.running(), "pouce au bord de l'anneau : il marche (%.2f)" % p.touch_move.y)
	_drag(0, Vector2(200, view.y - 330))
	check(p.touch_move.y < -0.95 and p.running(), "pouce au-delà de l'anneau : il court")
	await wait(1)
	check(flat() > 0.1, "Vaelen part à l'étape de physique suivante (17 ms)")
	await wait(30)
	_touch(1, t._spot("Esquive"), true)
	check(c.state == ACCombatController.State.DODGE, "esquive : partie dans l'événement tactile, pendant la course")
	await wait(3)
	_touch(1, t._spot("Esquive"), false)
	await wait(12)
	check(c.dodger.kind != DodgeComponent.Kind.ROLL, "appui de 50 ms : pas de roulade")
	await wait(30)
	_touch(1, t._spot("Esquive"), true)
	await wait(14)
	check(c.dodger.kind == DodgeComponent.Kind.ROLL, "appui de 230 ms : roulade")
	_touch(1, t._spot("Esquive"), false)
	_touch(0, Vector2(200, view.y - 330), false)
	check(p.touch_move == Vector2.ZERO, "pouce levé : manche au repos")
	await wait(50)
	# regard d'un doigt pendant que l'autre marche
	var yaw := p.rotation.y
	_touch(0, Vector2(200, view.y - 200), true)
	_drag(0, Vector2(200, view.y - 260))
	_touch(2, Vector2(view.x * 0.6, 260), true)
	_drag(2, Vector2(view.x * 0.6 + 44.0 / t.px(), 260))
	await wait(14)
	check(absf(p.rotation.y - yaw) > 0.12 and absf(p.rotation.y - yaw) < 0.2 and p.touch_move.length() > 0.3, "marcher et regarder en même temps : 44 px de pouce font %.0f°" % rad_to_deg(absf(p.rotation.y - yaw)))
	_touch(5, t._spot("Saut"), true)
	_drag(5, t._spot("Saut") - Vector2(50.0 / t.px(), 0))
	_touch(5, t._spot("Saut"), false)
	await wait(3)
	check(p.is_on_floor() and t._look_id == 2, "même geste quand un autre doigt tient la caméra : ni saut, ni vol de caméra")
	_touch(2, Vector2(view.x * 0.6, 260), false)
	await wait(20)
	# glisser depuis Saut tourne la caméra et ne saute pas
	yaw = p.rotation.y
	_touch(5, t._spot("Saut"), true)
	_drag(5, t._spot("Saut") - Vector2(12.0 / t.px(), 0))
	_drag(5, t._spot("Saut") - Vector2(50.0 / t.px(), 0))
	_touch(5, t._spot("Saut") - Vector2(60, 0), false)
	await wait(12)
	check(p.is_on_floor() and not Input.is_action_pressed(&"vk_jump") and absf(p.rotation.y - yaw) > 0.08, "pouce qui glisse depuis Saut : la caméra tourne, il ne saute pas")
	_touch(5, t._spot("Saut"), true)
	_touch(5, t._spot("Saut"), false)
	await wait(5)
	check(not p.is_on_floor() or p.velocity.y > 1.0, "toucher Saut : il saute")
	await wait(70)
	_touch(2, Vector2(view.x * 0.6, 260), false)
	# lourd tenu
	_touch(0, Vector2(200, view.y - 260), false)
	await home()
	_touch(3, t._spot("Lourd"), true)
	await wait(40)
	check(c.state == ACCombatController.State.CHARGE, "Lourd tenu : il charge")
	_touch(3, t._spot("Lourd"), false)
	await wait(2)
	check(c.move == "brise", "relâché : il frappe")
	await wait(90)
	_touch(4, t._spot("Garde"), true)
	await wait(5)
	check(c.state == ACCombatController.State.GUARD, "Garde tenue")
	t.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait(5)
	check(c.state == ACCombatController.State.FREE and not c.guard_held, "appel ou changement d'application : aucun bouton ne reste enfoncé")
	# zone morte, sensibilité
	p.touch.put("zone_morte", 0.3)
	check(p.touch.shape(Vector2(0.28, 0)) == Vector2.ZERO and p.touch.shape(Vector2(0.31, 0)).length() < 0.03 and p.touch.shape(Vector2(1, 0)).length() > 0.99, "zone morte réglée : rien avant, départ doux après, plein bord intact")
	p.touch.put("sensibilite", 2.0)
	check(p.touch.shape(Vector2(0.66, 0)).length() > 0.99, "sensibilité doublée")
	# tailles d'écran : téléphone étroit, large, tablette ; boutons entiers, accessibles, sans chevauchement
	p.touch.reset_all()
	for s: Vector2 in [Vector2(1299, 600), Vector2(1280, 720), Vector2(1560, 720), Vector2(1600, 720), Vector2(1280, 960)]:
		for size_: float in [0.8, 1.0, 1.25]:
			p.touch.put("taille", size_)
			var area := Rect2(Vector2(60, 0), s - Vector2(120, 24))
			var inside := MobileInputComponent.BASE.keys().all(func(id: String) -> bool:
				var r := p.touch.radius(id) - 0.5
				return area.has_point(p.touch.spot(id, area) - Vector2(r, r)) and area.has_point(p.touch.spot(id, area) + Vector2(r, r)))
			var over := p.touch.overlaps(area)
			if size_ == 1.0 or not inside or not over.is_empty():
				check(inside and over.is_empty(), "écran %d x %d, taille %.2f : tous les boutons entiers et séparés %s" % [s.x, s.y, size_, over])
	p.touch.reset_all()
	var smallest := INF
	for id: String in MobileInputComponent.BASE:
		smallest = minf(smallest, p.touch.radius(id) * 2.0)
	check(smallest / 720.0 * 65.0 >= 7.5, "plus petit bouton : %.1f mm sur un téléphone de 65 mm de haut" % (smallest / 720.0 * 65.0))
	# réglages : panneau, déplacement, sauvegarde
	_touch(5, t._spot("Réglages"), true)
	_touch(5, t._spot("Réglages"), false)
	await wait(2)
	check(p.hud.settings.visible and p.hud.is_choosing(), "bouton Réglages : le panneau s'ouvre, le combat se tait")
	p.hud.settings._arrange(true)
	var from := t._spot("Saut")
	_touch(6, from, true)
	_drag(6, from + Vector2(-90, -60))
	_touch(6, from + Vector2(-90, -60), false)
	check(t._spot("Saut").distance_to(from + Vector2(-90, -60)) < 1.0, "bouton Saut déplacé au doigt")
	p.touch.put("opacite", 0.7)
	p.hud.settings.close()
	p.touch.load_settings()
	check(t._spot("Saut").distance_to(from + Vector2(-90, -60)) < 1.0 and is_equal_approx(p.touch.values["opacite"], 0.7), "réglages relus du disque")
	var f := FileAccess.open(MobileInputComponent.save_path, FileAccess.WRITE)
	f.store_string("[reglages]\ntaille=\"abc\"\nzone_morte=99.0\n")
	f.close()
	p.touch.load_settings()
	check(p.touch.values["taille"] == 1.0 and p.touch.values["zone_morte"] < 0.401, "fichier de réglages abîmé : valeurs sûres")
	# qualité adaptative
	var m := MobileGraphicsManager
	m.tier = 3
	m._ceiling = 3
	for i in 160:
		m.observe(1.0 / 22.0)
	check(m.tier == 2, "22 images/s pendant 5 s : le profil baisse d'un cran")
	for i in 400:
		m.observe(1.0 / 45.0)
	check(m.tier == 2, "45 images/s : il ne bouge plus")


# ---------------- commandes en rafale

func _rafale() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20
	await home()
	zone.summon(2)
	var acts := [func() -> void: p.attack(), func() -> void: p.press_heavy(), func() -> void: c.release_heavy(), func() -> void: p.press_dodge(), func() -> void: c.dodger.release(), func() -> void: p.guard(), func() -> void: c.release_guard(), func() -> void: p.lock_target(), func() -> void: p.switch_stance(), func() -> void: c.jump(), func() -> void: p._look(Vector2(rng.randf_range(-0.5, 0.5), 0))]
	var stuck := 0
	var worst := 0
	var last := -1
	var bad := 0
	for i in 4800:
		if rng.randf() < 0.22:
			(acts[rng.randi() % acts.size()] as Callable).call()
		if i % 23 == 0:
			p.touch_move = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 1.0)
		p.hp = maxf(p.hp, 40.0)
		if i % 900 == 899:
			zone.summon(2 + rng.randi() % 3)
		await wait(1)
		if c.state == last and not c.state in [ACCombatController.State.FREE, ACCombatController.State.GUARD]:
			stuck += 1
		else:
			stuck = 0
		last = c.state
		worst = maxi(worst, stuck)
		if not p.global_position.is_finite() or p.global_position.y < -1.0 or not p._knight._skeleton.get_bone_global_pose(0).is_finite():
			bad += 1
	check(worst < 200, "80 s de commandes au hasard : jamais figé (geste le plus long %.1f s)" % (worst / 60.0))
	check(bad == 0, "ni chute hors du monde, ni squelette cassé")
	zone.summon(0)
	c.release_guard()
	c.release_heavy()
	c.dodger.release()
	p.touch_move = Vector2.ZERO
	await wait(150)
	check(c.state == ACCombatController.State.FREE and Engine.time_scale == 1.0 and p._camera.current and p.get_collision_mask_value(1), "tout relâché : repos, temps normal, caméra rendue")
	p.touch_move = Vector2(0, -0.8)
	await wait(40)
	check(flat() > 3.0, "il repart aussitôt, %.1f m/s" % flat())
	p.touch_move = Vector2.ZERO
	await wait(40)
	# deux ordres dans la même image, et pendant un geste
	_dummy(p.global_position + p.aim_direction() * 2.0)
	await wait(8)
	p.attack()
	p.press_dodge()
	c.dodger.release()
	check(c.state == ACCombatController.State.DODGE, "attaque et esquive dans la même image : l'esquive l'emporte")
	p.attack()
	await until(func() -> bool: return c.state == ACCombatController.State.STRIKE, 40)
	check(c.state == ACCombatController.State.STRIKE, "attaque demandée pendant l'esquive : jouée ensuite")
	await until(func() -> bool: return c.state == ACCombatController.State.FREE, 120)
	c.reel()
	p.press_dodge()
	c.dodger.release()
	await wait(14)
	p.press_dodge()
	c.dodger.release()
	var out := await until(func() -> bool: return c.state == ACCombatController.State.DODGE, 40)
	check(out < 40, "touché, esquive demandée trop tôt : elle part dès qu'il se ressaisit")


# ---------------- hache

func _calm() -> void:
	await until(func() -> bool: return c.state == ACCombatController.State.FREE and not c.axe.busy(), 200)
	await wait(4)


func _clear() -> void:
	for g in zone.foes():
		g.queue_free()
	await wait(2)


## Lance un coup et renvoie [coup, image de l'impact, image de fin, dégâts, écart fer-corps].
func _blow(g: Ghost, press: Callable) -> Array:
	var life := g.hp
	press.call()
	await wait(1)
	var id := c.axe.id
	var t := 1 + await until(func() -> bool: return g.hp < life, 150)
	var gap := c.axe.contact().distance_to(g.global_position + Vector3(0, 1.1, 0))
	var end := t + await until(func() -> bool: return c.state != ACCombatController.State.STRIKE, 150)
	return [id, t, end, life - g.hp, gap]


func _hache() -> void:
	var sh := p._knight.sheath
	var seen := []
	c.axe.notified.connect(func(e: StringName, m: String) -> void: seen.append([String(e), m]))
	check(sh.axe, "la hache est au dos par défaut")
	# changement d'arme : épée en main, puis hache
	await home()
	var g := _dummy(Vector3(0, 0.05, 1.2))
	await wait(70)
	check(sh.state == SwordSheath.State.EQUIPPED and not c.two_hands, "un danger : l'épée est en main (état %d)" % sh.state)
	p.switch_stance()
	var worst := 0.0
	var n := 0
	while sh.state != SwordSheath.State.EQUIPPED and n < 80:
		await wait(1)
		n += 1
		if n < 80 and sh._blade() == p._knight._axe and p._knight._axe.get_parent() == p._knight.sockets["hand_r"]:
			worst = maxf(worst, p._knight.sockets["hand_r"].global_position.distance_to(p._knight._axe.global_position))
	check(n >= 25 and n <= 38, "épée vers hache en %.2f s" % (n / 60.0))
	check(worst < 0.5, "   la main reste sur le manche (%.0f cm de la prise au plus)" % (worst * 100))
	p.switch_stance()
	n = await until(func() -> bool: return sh.state == SwordSheath.State.EQUIPPED and sh._blade() != p._knight._axe, 80)
	check(n <= 38, "hache vers épée en %.2f s" % (n / 60.0))
	# dégainage offensif
	await _clear()
	await home()
	g = _dummy(Vector3(0, 0.05, 1.2))
	await wait(70)
	p.switch_stance()
	await wait(3)
	var r := await _blow(g, func() -> void: p.attack())
	check(r[0] == "arrache" and r[3] > 0, "arme puis attaque : %s, impact à %.2f s" % [r[0], r[1] / 60.0])
	# matrice
	print("     coup            impact  fin   dégâts  fer-corps")
	var rows := []
	await _clear()
	await home()
	g = _dummy(Vector3(0, 0.05, 2.0))
	await wait(30)
	for i in 4:
		r = await _blow(g, func() -> void: p.attack())
		rows.append(r)
	check(rows.map(func(q: Array) -> String: return q[0]) == ["balayage", "revers", "remontee", "couperet"], "enchaînement léger de quatre coups")
	await _calm()
	await home()
	g = _dummy(Vector3(0, 0.05, 2.0))
	await wait(80)
	r = await _blow(g, func() -> void: p.attack(true))
	rows.append(r)
	check(r[0] == "perce", "lourd : %s" % r[0])
	await _calm()
	await home()
	g = _dummy(Vector3(0, 0.05, 2.0))
	await wait(8)
	c.axe.vaulted = 0.5
	r = await _blow(g, func() -> void: p.attack())
	rows.append(r)
	await _calm()
	await home()
	g = _dummy(Vector3(0, 0.05, 2.0))
	await wait(8)
	c.axe.riposte = 1.0
	r = await _blow(g, func() -> void: p.attack())
	rows.append(r)
	await _calm()
	await home()
	g = _dummy(Vector3(0, 0.05, 2.0))
	await wait(8)
	c.dodger.after = 0.4
	r = await _blow(g, func() -> void: p.attack())
	rows.append(r)
	for q: Array in rows:
		var d: Dictionary = AxeMoveset.data()["coups"][q[0]]
		print("     %-15s %3d    %3d   %5.0f   %.2f m" % q)
		check(q[3] > 0 and absi(q[1] - int(d["depart"])) <= 6 and q[4] < 1.3, "   %s : impact prévu à %d, mesuré à %d" % [q[0], d["depart"], q[1]])
	# chargé
	await _calm()
	await home()
	g = _dummy(Vector3(0, 0.05, 2.0))
	await wait(8)
	var life := g.hp
	p.press_heavy()
	await wait(85)
	c.release_heavy()
	await wait(2)
	check(c.axe.id == "ecrase", "lourd tenu : %s" % c.axe.id)
	await until(func() -> bool: return g.hp < life, 90)
	check(life - g.hp > rows[4][3] * 1.5, "   chargé %.0f contre %.0f" % [life - g.hp, rows[4][3]])
	await _calm()
	# garde brisée
	await home()
	g = _dummy(Vector3(0, 0.05, 2.0))
	await wait(8)
	g.guarding = true
	g._guard_for = 9.0
	life = g.hp
	p.attack(true)
	await until(func() -> bool: return g.hp < life, 90)
	check(not g.guarding, "le bec ouvre une garde tenue")
	await _calm()
	# souffle
	c.axe.stamina = 100.0
	var least := 100.0
	for i in 12:
		p.attack(i % 2 == 0)
		await wait(8)
		await until(func() -> bool: return c._landed or c.state != ACCombatController.State.STRIKE, 90)
		least = minf(least, c.axe.stamina)
	check(least < 12.0 and least >= 0.0, "le souffle s'épuise (%.0f) sans jamais bloquer les coups" % least)
	await _calm()
	await wait(280)
	check(c.axe.stamina > 95.0, "   et revient seul (%.0f)" % c.axe.stamina)
	# armure du geste
	await home()
	p.attack(true)
	await wait(26)
	c.reel(0.75, false)
	check(c.state == ACCombatController.State.STRIKE, "un coup léger n'arrête pas le lourd")
	c.reel(0.75, true)
	check(c.state != ACCombatController.State.STRIKE, "un coup lourd ennemi, si")
	await wait(80)
	await _calm()
	# annulation
	await home()
	p.attack()
	await wait(4)
	check(c.can_dodge(), "le début du coup se coupe d'une esquive")
	await wait(14)
	check(not c.can_dodge(), "   le milieu non")
	await _calm()
	# deux ennemis
	await _clear()
	await home()
	var a := _dummy(Vector3(-0.8, 0.05, 2.2))
	var b := zone.place("neige", Vector3(0.9, 0.05, 2.2), 1.0, false)
	b._player = p
	b.max_hp = 1e6
	b.hp = 1e6
	b.max_posture = 1e6
	await wait(60)
	var la := a.hp
	var lb := b.hp
	p.attack()
	await wait(50)
	check(a.hp < la and b.hp < lb, "deux ennemis : un seul balayage touche les deux")
	await _calm()
	# mur étroit : colonnes de la zone, à droite et à gauche
	await _clear()
	zone._block(Vector3(-1.0, 1.5, 2.0), Vector3(0.4, 3, 9), zone._mat(Color(0.3, 0.3, 0.3)))
	zone._block(Vector3(1.0, 1.5, 2.0), Vector3(0.4, 3, 9), zone._mat(Color(0.3, 0.3, 0.3)))
	await home()
	g = _dummy(Vector3(0, 0.05, 2.2))
	await wait(60)
	r = await _blow(g, func() -> void: p.attack())
	check(r[0] == "couperet_court" and r[3] > 0, "couloir de 1,6 m : %s, touche l'ennemi" % r[0])
	await _calm()
	# face au mur
	await _clear()
	await home(Vector3(3.6, 0.02, 4), 0.0)
	zone._block(Vector3(3.6, 1.5, 2.6), Vector3(1.4, 3, 0.4), zone._mat(Color(0.3, 0.3, 0.3)))
	await wait(4)
	seen.clear()
	c.axe.last_impact = []
	p.attack()
	await wait(60)
	check(c.axe.last_impact.size() == 3 and c.axe.last_impact[0] == "pierre" and seen.any(func(q: Array) -> bool: return q[0] == "Rebound"), "contre un mur : étincelles au contact et rebond %s" % [c.axe.last_impact])
	await _calm()
	# marches
	await _clear()
	await home(Vector3(4, 0.7, -17.9), 0.0)
	g = _dummy(Vector3(4, 1.25, -20.6))
	await wait(40)
	r = await _blow(g, func() -> void: p.attack())
	check(r[3] > 0 and p.is_on_floor(), "en montant des marches : touche, pieds au sol (hauteur %.2f)" % p.global_position.y)
	await _calm()
	# événements toujours refermés
	seen.clear()
	await home()
	g = _dummy()
	await wait(5)
	p.attack(true)
	await wait(12)
	c.reel()
	await wait(3)
	var opened := seen.filter(func(q: Array) -> bool: return String(q[0]).ends_with("On")).size()
	var closed := seen.filter(func(q: Array) -> bool: return String(q[0]).ends_with("Off")).size()
	check(opened >= 2 and closed >= opened and not c.axe.camera_locked, "coup interrompu : cape, caméra et tranchant relâchés %s" % [seen])
	# exécutions
	await wait(80)
	var said := {}
	for where: String in ["face", "dos"]:
		await _clear()
		await home()
		g = _dummy(Vector3(0, 0.05, 2.4))
		await wait(3)
		var to := (p.global_position - g.global_position).slide(Vector3.UP).normalized()
		g.rotation.y = atan2(to.x, to.z) if where == "face" else atan2(-to.x, -to.z)
		said[where] = c.axe.finisher(g)
	check(said["face"] == &"fendoir" and said["dos"] == &"contre2", "exécution selon l'angle : %s" % said)
	# choix de l'arme du dos
	await _clear()
	await home()
	if c.two_hands:
		c.switch_stance()
	await wait(300)
	p.switch_back()
	check(not sh.axe and c.style() != ACCombatController.AXE, "au calme, l'espadon reprend sa place au dos")
	p.switch_back()
	check(sh.axe, "   et la hache revient")


# ---------------- musique (à lancer sans --fixed-fps : le son suit l'horloge réelle)

func _heard(seconds: float) -> float:
	var top := -200.0
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		top = maxf(top, AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index(&"Musique"), 0))
		await get_tree().process_frame
	return top


func _musique() -> void:
	var m := MusicManager
	await _heard(3.0)
	var calm := await _heard(3.0)
	check(m.voices[m._now].playing and calm > -45.0, "la musique joue en exploration (%.0f dB)" % calm)
	m._alarm = 5.0
	await _heard(2.0)
	var loud := await _heard(2.0)
	check(m.mood == &"danger" and loud > calm + 3.0, "danger : elle monte (%.0f dB)" % loud)
	m._alarm = 0.0
	p.hud.open_settings()
	await _heard(2.0)
	check(m.mood == &"paroles" and m._level < -23.0, "menus et paroles : elle s'efface (%.0f dB)" % m._level)
	p.touch.put("musique", 0.0)
	await _heard(0.5)
	check(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Musique")) < -70.0, "réglage à zéro : silence")
	p.touch.put("musique", 0.8)
	p.hud.settings.close()
	m.voices[m._now].seek(128.0)
	await _heard(3.0)
	check(m.loops == 1 and m.voices[0].playing and m.voices[1].playing, "fin du morceau : la reprise passe par-dessus")
	var least := 99.0
	for i in 6:
		least = minf(least, await _heard(0.8))
	check(least > -50.0 and not m.voices[1 - m._now].playing, "   sans trou (au plus bas %.0f dB), une seule voix ensuite" % least)
