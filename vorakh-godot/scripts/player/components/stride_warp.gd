class_name StrideWarp
extends SkeletonModifier3D
## Avant les mains : le bassin suit la marche, le buste reste sur la cible ; le corps se penche avec l'élan.

var hips := 0.0 # radians, écart entre la marche et le regard du corps
var lean := Vector2.ZERO # x : vers l'avant, y : vers la gauche


func _process_modification() -> void:
	var s := get_skeleton()
	if s == null or absf(hips) + lean.length() < 0.002:
		return
	_turn(s, "bassin", Quaternion(Vector3.UP, hips))
	_turn(s, "torse", Quaternion(Vector3.UP, -hips * 0.55) * Quaternion(Vector3.RIGHT, lean.x) * Quaternion(Vector3.BACK, -lean.y))
	_turn(s, "haut", Quaternion(Vector3.UP, -hips * 0.45))
	_turn(s, "tete", Quaternion(Vector3.RIGHT, -lean.x * 0.8) * Quaternion(Vector3.BACK, lean.y * 0.7))


func _turn(s: Skeleton3D, bone: String, q: Quaternion) -> void:
	var id := s.find_bone(bone)
	s.set_bone_pose_rotation(id, q * s.get_bone_pose_rotation(id))
