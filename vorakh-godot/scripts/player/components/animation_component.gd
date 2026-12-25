class_name AnimationComponent
extends Node
## Relie le mouvement au squelette : allures, bassin orienté vers la marche, inclinaison, pieds sur le relief, bruits de pas.
## Les gestes eux-mêmes vivent dans models/vaelen.glb ; pour en remplacer un, y mettre un clip du même nom (voir COMBAT_MOBILE.md).

## Clip attendu pour chaque action, vérifié au lancement : un geste absent est signalé, jamais inventé.
const SLOTS := {
	"repos": &"repos", "marche": &"marche", "course": &"course", "sprint": &"sprint", "demi-tour": &"demitour",
	"garde une main": &"garde1", "garde deux mains": &"garde2", "pas à gauche": &"esq_g", "pas à droite": &"esq_d", "recul": &"esq_ar", "avancée": &"esq_av",
	"roulade": &"roulade", "esquive parfaite": &"parfaite", "impact reçu": &"vacille", "réception": &"atterrit", "chute": &"chute",
	"chargé": &"charge2", "frappe chargée": &"brise2", "élan": &"elan2", "après esquive": &"suite2", "contre": &"contre2", "circulaire": &"cyclone2", "aérien": &"aerien2", "aplomb": &"aplomb2",
	"escalade": &"grimpe", "rétablissement": &"hisse",
}

var player: Player
var knight: Knight
var warp := StrideWarp.new()
var feet := GroundFeet.new()
var _hips := 0.0


func setup(p: Player, k: Knight) -> void:
	player = p
	knight = k
	knight.warp_with(warp, feet)
	feet.body = p
	feet.stepped.connect(_on_step)
	for what: String in SLOTS:
		if not knight.has_clip(SLOTS[what]):
			push_warning("Geste manquant : %s (clip « %s » de models/vaelen.glb)" % [what, SLOTS[what]])


func missing() -> Array:
	return SLOTS.values().filter(func(c: StringName) -> bool: return not knight.has_clip(c))


## twist : angle entre la marche et le regard du corps, nul s'il marche droit devant lui.
func update(twist: float, delta: float) -> void:
	var k := 1.0 - exp(-delta * 11.0)
	_hips = lerpf(_hips, clampf(twist, -1.0, 1.0), k)
	warp.hips = _hips
	var calm := knight._anim.current_animation == &"marche" and not player.crouched and player.combat.state == ACCombatController.State.FREE and not player.combat.engaged()
	knight.swagger = move_toward(knight.swagger, 1.0 if calm else 0.0, delta * 3.0)
	warp.swagger = knight.swagger
	if calm:
		warp.phase = knight._anim.current_animation_position / knight._anim.current_animation_length
	var local := knight.global_basis.inverse() * player.mover.felt
	var free := player.combat.state in [ACCombatController.State.FREE, ACCombatController.State.GUARD] and player.is_on_floor()
	var lean := Vector2(clampf(local.z * 0.007, -0.12, 0.15), clampf(local.x * 0.008, -0.13, 0.13)) if free else Vector2.ZERO
	warp.lean = warp.lean.lerp(lean, 1.0 - exp(-delta * 8.0))
	var planted := player.is_on_floor() and player.horse == null and player.combat.dodger.kind != DodgeComponent.Kind.ROLL and not player.combat.state in [ACCombatController.State.VAULT, ACCombatController.State.PLUNGE, ACCombatController.State.CLIMB]
	feet.weight = move_toward(feet.weight, 1.0 if planted else 0.0, delta * 8.0)


func _on_step(_side: int, at: Vector3) -> void:
	var v := player.velocity.slide(Vector3.UP).length()
	if v < 0.8 or player.horse:
		return
	Sfx.play(knight, &"pas_bas" if player.crouched else &"pas")
	if v > 5.0 and not player.crouched:
		Sfx.play(knight, &"armure")
	if player.mover.sprinting():
		ImpactFx.dust(player.get_parent(), Vector3(at.x, player.global_position.y, at.z), 0.18, Color(0.5, 0.47, 0.43))
