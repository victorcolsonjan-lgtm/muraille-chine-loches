class_name ArticulatedLegs
extends SkeletonModifier3D
## Plaques des jambes : après l'animation, partage la flexion du genou entre sept lames,
## plie les orteils au contact du sol et écarte les tassettes devant la cuisse. Vaut pour tous les gestes.

## Part de la flexion prise par chaque lame, de la cuisse vers le tibia.
const LAMES := { "cuisse1": 0.125, "cuisse2": 0.25, "cuisse3": 0.375, "genou": 0.5, "greve1": 0.625, "greve2": 0.75, "greve3": 0.875 }
const SIDES := ["D", "G"]
const TOE_MAX := 1.05

## Flexion des genoux (radians), droite puis gauche, et vitesse de cette flexion.
var flex := [0.0, 0.0]
var speed := [0.0, 0.0]
var toes := [0.0, 0.0]
## Marche accroupie, 0 à 1 : bassin bas, genoux pliés, buste penché, tête relevée.
var crouch := 0.0

var _ids := {}
var _last := [0.0, 0.0]


func _process(delta: float) -> void:
	for i in 2:
		speed[i] = lerpf(speed[i], absf(flex[i] - _last[i]) / maxf(delta, 0.001), 0.5)
		_last[i] = flex[i]


func _process_modification() -> void:
	var s := get_skeleton()
	if s == null:
		return
	if _ids.is_empty():
		for c: String in SIDES:
			for b: String in LAMES.keys() + ["orteils", "tassette", "jambe", "tibia", "pied"]:
				_ids[b + c] = s.find_bone(b + c)
	if crouch > 0.001:
		_lower(s)
	for i in 2:
		var c: String = SIDES[i]
		var q := s.get_bone_pose_rotation(_ids["tibia" + c])
		flex[i] = wrapf(2.0 * atan2(q.x, q.w), -PI, PI)
		for l: String in LAMES:
			s.set_bone_pose_rotation(_ids[l + c], Quaternion(Vector3.RIGHT, flex[i] * LAMES[l]))
		# orteils : la pointe reste à plat tant qu'elle touche le sol
		var foot := s.get_bone_global_pose(_ids["pied" + c])
		var tip := (foot * s.get_bone_rest(_ids["orteils" + c]).origin).y
		var pitch := -asin(clampf(foot.basis.z.normalized().y, -1.0, 1.0))
		toes[i] = clampf(pitch, 0.0, TOE_MAX) * smoothstep(0.2, 0.07, tip)
		s.set_bone_pose_rotation(_ids["orteils" + c], Quaternion(Vector3.RIGHT, -toes[i]))
		# tassettes : la cuisse les soulève, elles s'écartent sans la traverser
		var thigh := s.get_bone_pose_rotation(_ids["jambe" + c])
		var down := thigh * Vector3.DOWN
		var lift := atan2(down.z, -down.y)
		var out := (1.0 if c == "G" else -1.0) * (0.05 + 0.20 * smoothstep(0.2, 1.4, absf(lift))) + 0.6 * asin(clampf(down.x, -1.0, 1.0))
		s.set_bone_pose_rotation(_ids["tassette" + c], Quaternion(Vector3.BACK, out) * Quaternion(Vector3.RIGHT, -lift * (0.80 if lift > 0.0 else 0.45)))


## Plie les deux jambes d'autant que le bassin descend : les pieds restent où l'animation les pose.
func _lower(s: Skeleton3D) -> void:
	var a := deg_to_rad(46.0) * crouch
	var hip := s.find_bone("bassin")
	var thigh := s.get_bone_rest(_ids["tibiaD"]).origin.length()
	var shin := s.get_bone_rest(_ids["piedD"]).origin.length()
	s.set_bone_pose_position(hip, s.get_bone_pose_position(hip) - Vector3(0, (thigh + shin) * (1.0 - cos(a)), 0))
	for c: String in SIDES:
		for q: Array in [["jambe", -a], ["tibia", 2.0 * a], ["pied", -a]]:
			var id: int = _ids[q[0] + c]
			s.set_bone_pose_rotation(id, Quaternion(Vector3.RIGHT, q[1]) * s.get_bone_pose_rotation(id))
	for q: Array in [["torse", 0.42], ["tete", -0.34]]:
		var id := s.find_bone(q[0])
		s.set_bone_pose_rotation(id, Quaternion(Vector3.RIGHT, float(q[1]) * crouch) * s.get_bone_pose_rotation(id))
