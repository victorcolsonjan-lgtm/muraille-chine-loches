class_name GroundFeet
extends SkeletonModifier3D
## Après les mains : chaque pied épouse le relief (marche, pente, gravats), le bassin descend de ce qu'il faut.

signal stepped(side: int, at: Vector3)

const SIDES := ["D", "G"]
const REACH := 0.42

var body: CollisionObject3D
var weight := 0.0 # 0 : en l'air, à cheval, en roulade
var offset := [0.0, 0.0]
var drop := 0.0
## Écart mesuré entre la semelle posée et le sol, en mètres (essais).
var gap := [0.0, 0.0]
var _normal := [Vector3.UP, Vector3.UP]
var _want := [0.0, 0.0]
var _down := [true, true]


func _physics_process(_delta: float) -> void:
	var s := get_skeleton()
	if s == null or body == null or weight < 0.01:
		_want = [0.0, 0.0]
		return
	var space := s.get_world_3d().direct_space_state
	var ground := s.global_position.y
	for i in 2:
		var foot := s.global_transform * s.get_bone_global_pose(s.find_bone("pied" + SIDES[i])).origin
		var ray := PhysicsRayQueryParameters3D.create(Vector3(foot.x, ground + 0.55, foot.z), Vector3(foot.x, ground - 0.55, foot.z), 1)
		ray.exclude = [body.get_rid()]
		var hit := space.intersect_ray(ray)
		var h: float = hit["position"].y - ground if hit else 0.0
		if hit.is_empty() or absf(h) > REACH or hit["normal"].y < 0.6:
			_want[i] = 0.0
			_normal[i] = Vector3.UP
		else:
			_want[i] = h
			_normal[i] = hit["normal"]


func _process_modification() -> void:
	var s := get_skeleton()
	if s == null:
		return
	var k := 1.0 - exp(-get_process_delta_time() * 16.0)
	for i in 2:
		offset[i] = lerpf(offset[i], float(_want[i]) * weight, k)
	drop = lerpf(drop, minf(minf(_want[0], _want[1]), 0.0) * weight, k)
	var poses: Array[Transform3D] = []
	for i in 2:
		var pose := s.get_bone_global_pose(s.find_bone("pied" + SIDES[i]))
		poses.append(pose)
		var low := pose.origin.y < 0.135
		if low and not _down[i] and weight > 0.5:
			stepped.emit(i, s.global_transform * pose.origin)
		_down[i] = low or _down[i] and pose.origin.y < 0.17
	if absf(offset[0]) + absf(offset[1]) + absf(drop) < 0.004:
		return
	var hip := s.find_bone("bassin")
	s.set_bone_pose_position(hip, s.get_bone_pose_position(hip) + Vector3(0, drop, 0))
	var turn := s.global_basis.get_rotation_quaternion().inverse()
	for i in 2:
		var c: String = SIDES[i]
		var goal := poses[i]
		goal.origin.y += offset[i]
		var planted := smoothstep(0.24, 0.11, poses[i].origin.y) * weight
		var up: Vector3 = turn * (_normal[i] as Vector3)
		if up.y < 0.999:
			goal.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP, up), planted)) * goal.basis
		SwordHold._solve(s, s.find_bone("jambe" + c), s.find_bone("tibia" + c), goal.origin, 0.44, 0.40, goal.basis * Vector3(0, 0.15, 1.0), 1.0, 1.0)
		var foot := s.find_bone("pied" + c)
		s.set_bone_pose_rotation(foot, (s.get_bone_global_pose(s.find_bone("tibia" + c)).basis.inverse() * goal.basis).get_rotation_quaternion())
		gap[i] = s.get_bone_global_pose(foot).origin.y - goal.origin.y
