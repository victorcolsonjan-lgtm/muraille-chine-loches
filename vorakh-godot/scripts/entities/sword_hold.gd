class_name SwordHold
extends SkeletonModifier3D
## Tenue de l'épée, après l'animation : lame dans le canal du poing droit, main gauche verrouillée sur la poignée
## de l'espadon, pieds plantés dans le monde tant que le geste ne les lève pas. Vaut aussi pendant les transitions.

## Centre de la poignée dans le repère de la main ; la lame suit +Z, le tranchant -Y.
const BORE := Vector3(0, -0.07, 0.02)
const LEFT_ALONG := -0.17
## Gestes captés avant : l'épée y était inclinée dans la main ; c'est maintenant le poignet qui s'incline.
const OLD_TILT := deg_to_rad(38.0)
const OWN_WRIST: Array[StringName] = [&"garde1", &"pare1", &"taille", &"revers", &"estoc", &"estoc_long", &"garde2", &"pare2", &"fauche", &"fauche2", &"fendoir", &"atterrit", &"chute",
	&"charge1", &"brise1", &"elan1", &"suite1", &"contre1", &"cyclone1", &"aerien1", &"aplomb1", &"charge2", &"brise2", &"elan2", &"suite2", &"contre2", &"cyclone2", &"aerien2", &"aplomb2",
	&"esq_g", &"esq_d", &"esq_ar", &"esq_av", &"parfaite", &"roulade", &"demitour"]
## Gestes où le corps voyage ou pivote : les pieds suivent l'animation, rien ne les cloue.
const TRAVEL: Array[StringName] = [&"atterrit", &"chute", &"esq_g", &"esq_d", &"esq_ar", &"esq_av", &"parfaite", &"roulade", &"demitour", &"cyclone1", &"cyclone2", &"aerien1", &"aerien2", &"elan1", &"elan2"]
## Gestes du corps seul : les bras gardent la posture en cours.
const BODY_ONLY: Array[StringName] = [&"esq_g", &"esq_d", &"esq_ar", &"esq_av", &"demitour"]
## Hauteur de cheville au-dessous de laquelle un pied est posé.
const PLANTED := 0.106
const SIDES := ["D", "G"]

var clip: StringName = &""
var armed := 0.0
var two_hands := false
## Bras de la posture tenus par-dessus la marche : 0 à 1.
var carry := 0.0
var carry_pose := {} # os -> Quaternion
## Pieds verrouillés (gestes sur place).
var plant := false
## Geste du fourreau : prise de la main droite (0 à 1), et sa consigne dans l'os qui porte le fourreau.
var stow := 0.0
var stow_bone := "haut"
var stow_pose := Transform3D.IDENTITY
## D'un fourreau à l'autre : consigne de départ, et avancée vers la nouvelle (1 : arrivée).
var stow_from := "bassin"
var stow_from_pose := Transform3D.IDENTITY
var stow_mix := 1.0
## Mesure : écart entre la main et le fourreau, en mètres.
var stow_gap := 0.0

var _w := 0.0
var _foot := [null, null] # Transform3D monde
var _free := [0.0, 0.0]
var _step := [false, false]

## Mesures, pour les essais : écart main gauche/poignée et glissement des pieds, en mètres.
var grip_gap := 0.0
var slide := 0.0


## Prise de l'épée dans le repère d'une main.
static func held() -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, PI / 2.0), BORE)


## Prise de la hache : up, hauteur de la main au-dessus de la prise ; roll, rotation du manche dans le poing.
## À zéro, le tranchant est du côté des phalanges.
static func held_axe(up := 0.0, roll := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, PI + roll), BORE - Vector3(0, 0, up))


func _process_modification() -> void:
	var s := get_skeleton()
	if s == null:
		return
	var dt := get_process_delta_time()
	if carry > 0.001:
		for bone: String in carry_pose:
			if two_hands or not bone.ends_with("G"):
				var id := s.find_bone(bone)
				s.set_bone_pose_rotation(id, s.get_bone_pose_rotation(id).slerp(carry_pose[bone], carry))
	var hand := s.find_bone("mainD")
	if not clip in OWN_WRIST:
		var tilt := Quaternion(Vector3.RIGHT, OLD_TILT * armed)
		s.set_bone_pose_rotation(hand, tilt.slerp(carry_pose["mainD"], carry) if carry_pose.has("mainD") else tilt)
	_plant_feet(s, dt)
	_w = move_toward(_w, 1.0 if two_hands and armed > 0.5 and stow < 0.02 else 0.0, dt * 7.0)
	grip_gap = 0.0
	if _w > 0.001:
		var h := s.get_bone_global_pose(hand)
		var grip := h * (BORE + Vector3(0, 0, LEFT_ALONG))
		_reach(s, "G", grip, h.basis.z.normalized(), Vector3.ZERO, _w)
		grip_gap = (s.get_bone_global_pose(s.find_bone("mainG")) * BORE).distance_to(grip)
	if stow > 0.001:
		var hip := (1.0 if stow_bone == "bassin" else 0.0) * stow_mix + (1.0 if stow_from == "bassin" else 0.0) * (1.0 - stow_mix)
		var chest := s.find_bone("torse")
		if hip > 0.001: # l'épaule droite va chercher la hanche gauche
			s.set_bone_pose_rotation(chest, s.get_bone_pose_rotation(chest) * Quaternion(Vector3.UP, 0.5 * stow * hip) * Quaternion(Vector3.RIGHT, 0.14 * stow * hip))
		var goal := s.get_bone_global_pose(s.find_bone(stow_bone)) * stow_pose
		if stow_mix < 1.0: # la main passe devant la poitrine puis par-dessus l'épaule, sans traverser le corps
			var start := s.get_bone_global_pose(s.find_bone(stow_from)) * stow_from_pose
			var mid := s.get_bone_global_pose(chest) * Vector3(-0.42, 0.30, 0.24)
			var way := start.interpolate_with(goal, stow_mix)
			way.origin = start.origin.lerp(mid, stow_mix).lerp(mid.lerp(goal.origin, stow_mix), stow_mix)
			goal = way
		var at := goal * BORE
		_reach(s, "D", at, goal.basis.z.normalized(), Vector3(-0.75, 0.6, 0.35).lerp(Vector3(-0.35, -0.5, 0.35), hip), stow, goal.basis.y)
		stow_gap = (s.get_bone_global_pose(hand) * BORE).distance_to(at)


static func _solve(s: Skeleton3D, a: int, b: int, goal: Vector3, l1: float, l2: float, pole: Vector3, way: float, w: float) -> void:
	var up := s.get_bone_global_pose(s.get_bone_parent(a))
	var from := s.get_bone_global_pose(a).origin
	var d := goal - from
	var l := clampf(d.length(), 0.05, (l1 + l2) * 0.9995)
	var u := d.normalized()
	var ang := acos(clampf((l1 * l1 + l * l - l2 * l2) / (2.0 * l1 * l), -1.0, 1.0))
	var flex := PI - acos(clampf((l1 * l1 + l2 * l2 - l * l) / (2.0 * l1 * l2), -1.0, 1.0))
	var p := (pole - u * pole.dot(u)).normalized()
	var bone := u * cos(ang) + p * sin(ang)
	var x := u.cross(p) * -way
	x = (x - bone * x.dot(bone)).normalized()
	var q := Basis(x, -bone, x.cross(-bone)).get_rotation_quaternion()
	s.set_bone_pose_rotation(a, s.get_bone_pose_rotation(a).slerp(up.basis.get_rotation_quaternion().inverse() * q, w))
	s.set_bone_pose_rotation(b, s.get_bone_pose_rotation(b).slerp(Quaternion(Vector3.RIGHT, flex * way), w))


## Une main vient saisir une poignée, pouce vers la garde. side : coude (repère du torse), ou zéro pour garder celui du geste.
## palm : sens de la paume, ou zéro pour suivre l'avant-bras.
func _reach(s: Skeleton3D, which: String, grip: Vector3, blade: Vector3, side: Vector3, w: float, palm := Vector3.ZERO) -> void:
	var a := s.find_bone("bras" + which)
	var b := s.find_bone("avant" + which)
	var c := s.find_bone("main" + which)
	var chest := s.get_bone_global_pose(s.get_bone_parent(a)).basis
	var elbow := s.get_bone_global_pose(b).origin
	var from := s.get_bone_global_pose(a).origin
	# le coude reste où le geste l'a mis, sinon bas et dehors
	var pole := (elbow - from).normalized() * 0.6 + chest * Vector3(0.5, -0.45, 0.0) if side == Vector3.ZERO else chest * side
	var along := (s.get_bone_global_pose(c).origin - elbow).normalized()
	var hold := Basis.IDENTITY
	var before := [s.get_bone_pose_rotation(a), s.get_bone_pose_rotation(b), s.get_bone_pose_rotation(c)]
	for i in 5:
		var edge := (along - blade * along.dot(blade)).normalized()
		if palm != Vector3.ZERO:
			edge = -palm.normalized()
		hold = Basis((-edge).cross(blade), -edge, blade)
		_solve(s, a, b, grip - hold * BORE, 0.30, 0.265, pole, -1.0, 1.0)
		along = (s.get_bone_global_pose(c).origin - s.get_bone_global_pose(b).origin).normalized()
	var rel := s.get_bone_global_pose(b).basis.get_rotation_quaternion().inverse() * hold.get_rotation_quaternion()
	var twist := Quaternion(0, rel.y, 0, rel.w).normalized()
	var turn := Quaternion.IDENTITY.slerp(twist, 0.7)
	s.set_bone_pose_rotation(a, (before[0] as Quaternion).slerp(s.get_bone_pose_rotation(a), w))
	s.set_bone_pose_rotation(b, (before[1] as Quaternion).slerp(s.get_bone_pose_rotation(b) * turn, w))
	s.set_bone_pose_rotation(c, (before[2] as Quaternion).slerp(turn.inverse() * rel, w))


func reset_feet() -> void:
	_foot = [null, null]
	_step = [false, false]


## Un pied posé garde sa place dans le monde, même si le corps avance ou pivote.
func _plant_feet(s: Skeleton3D, dt: float) -> void:
	slide = 0.0
	var here := s.global_transform
	for i in 2:
		var c: String = SIDES[i]
		var id := s.find_bone("pied" + c)
		var pose := s.get_bone_global_pose(id)
		var down: bool = plant and pose.origin.y < PLANTED and not _step[i]
		if not down:
			_free[i] = minf(1.0, _free[i] + dt * 9.0)
			if _free[i] >= 1.0 or _foot[i] == null:
				_foot[i] = null
				_step[i] = false
				continue
		elif _foot[i] == null:
			_foot[i] = here * pose
			_free[i] = 0.0
		var kept: Transform3D = here.affine_inverse() * (_foot[i] as Transform3D)
		if down:
			_free[i] = 0.0
			# trop tendu : il fait un pas plutôt que de s'étirer
			if (kept.origin - s.get_bone_global_pose(s.find_bone("jambe" + c)).origin).length() > 0.838 or kept.origin.distance_to(pose.origin) > 0.75:
				_step[i] = true
				down = false
		var goal := kept.interpolate_with(pose, smoothstep(0.0, 1.0, _free[i]))
		if not down:
			goal.origin.y = maxf(goal.origin.y, pose.origin.y) + 0.05 * sin(_free[i] * PI)
		var knee := goal.basis * Vector3(0, 0.15, 1.0)
		_solve(s, s.find_bone("jambe" + c), s.find_bone("tibia" + c), goal.origin, 0.44, 0.40, knee, 1.0, 1.0)
		s.set_bone_pose_rotation(id, (s.get_bone_global_pose(s.find_bone("tibia" + c)).basis.inverse() * goal.basis).get_rotation_quaternion())
		if down:
			slide = maxf(slide, (s.get_bone_global_pose(id).origin - kept.origin).slide(Vector3.UP).length())


## Pose des bras d'une garde, à tenir par-dessus la marche.
static func arms_of(anim: Animation, at := 0.0) -> Dictionary:
	var out := {}
	for t in anim.get_track_count():
		var bone := String(anim.track_get_path(t).get_concatenated_subnames())
		if anim.track_get_type(t) == Animation.TYPE_ROTATION_3D and bone in ["brasD", "avantD", "mainD", "brasG", "avantG", "mainG"]:
			out[bone] = anim.rotation_track_interpolate(t, at)
	return out
