class_name StrideWarp
extends SkeletonModifier3D
## Avant les mains : le bassin suit la marche, le buste reste sur la cible ; le corps se penche avec l'élan.

var hips := 0.0 # radians, écart entre la marche et le regard du corps
var lean := Vector2.ZERO # x : vers l'avant, y : vers la gauche
## Démarche nonchalante, 0 à 1 : foulée longue, épaules qui roulent, menton haut. phase : 0 à 1, une foulée complète.
var swagger := 0.0
var phase := 0.0
const LONGER := 0.24


func _process_modification() -> void:
	var s := get_skeleton()
	if s == null:
		return
	if swagger > 0.01:
		_stroll(s)
	if absf(hips) + lean.length() < 0.002:
		return
	_turn(s, "bassin", Quaternion(Vector3.UP, hips))
	_turn(s, "torse", Quaternion(Vector3.UP, -hips * 0.55) * Quaternion(Vector3.RIGHT, lean.x) * Quaternion(Vector3.BACK, -lean.y))
	_turn(s, "haut", Quaternion(Vector3.UP, -hips * 0.45))
	_turn(s, "tete", Quaternion(Vector3.RIGHT, -lean.x * 0.8) * Quaternion(Vector3.BACK, lean.y * 0.7))


func _stroll(s: Skeleton3D) -> void:
	var w := swagger
	var step := sin(phase * TAU + _shift)
	var late := sin(phase * TAU + _shift - 0.7) # les épaules traînent derrière le bassin
	for side: String in ["D", "G"]:
		var leg := s.find_bone("jambe" + side)
		var still := s.get_bone_rest(leg).basis.get_rotation_quaternion()
		s.set_bone_pose_rotation(leg, still.slerp(s.get_bone_pose_rotation(leg), 1.0 + LONGER * w))
	_turn(s, "bassin", Quaternion(Vector3.UP, step * 0.07 * w) * Quaternion(Vector3.BACK, step * 0.045 * w))
	_turn(s, "torse", Quaternion(Vector3.RIGHT, -0.045 * w) * Quaternion(Vector3.UP, -late * 0.10 * w) * Quaternion(Vector3.BACK, -late * 0.05 * w))
	_turn(s, "haut", Quaternion(Vector3.UP, -late * 0.09 * w) * Quaternion(Vector3.BACK, late * 0.035 * w))
	_turn(s, "brasD", Quaternion(Vector3.RIGHT, late * 0.17 * w) * Quaternion(Vector3.BACK, -0.05 * w)) # bras lâches, à contre-jambe
	_turn(s, "brasG", Quaternion(Vector3.RIGHT, -late * 0.17 * w) * Quaternion(Vector3.BACK, 0.05 * w))
	_turn(s, "tete", Quaternion(Vector3.UP, late * 0.12 * w) * Quaternion(Vector3.RIGHT, -0.03 * w))


const _shift := -0.94 # jambe droite devant à 40 % du clip


func _turn(s: Skeleton3D, bone: String, q: Quaternion) -> void:
	var id := s.find_bone(bone)
	s.set_bone_pose_rotation(id, q * s.get_bone_pose_rotation(id))
