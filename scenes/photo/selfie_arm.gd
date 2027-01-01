class_name SelfieArm
extends SkeletonModifier3D
## The left arm holds the camera out in front of the face, over any pose.

const SECONDS: float = 0.3
## The elbow stays a little open, below the line to the lens.
const ELBOW: float = 0.28

## In the world.
var lens: Vector3 = Vector3.ZERO

var _share: float = 0.0


func _process_modification_with_delta(delta: float) -> void:
	_share = move_toward(_share, 1.0, delta / SECONDS)
	var skeleton: Skeleton3D = get_skeleton()
	var goal: Vector3 = skeleton.to_local(lens)
	_aim(skeleton, &"arm_l", &"fore_l", goal + Vector3.DOWN * ELBOW)
	_aim(skeleton, &"fore_l", &"hand_l", goal)


func _aim(skeleton: Skeleton3D, from: StringName, to: StringName, goal: Vector3) -> void:
	var bone: int = skeleton.find_bone(from)
	var end: int = skeleton.find_bone(to)
	if bone < 0 or end < 0:
		return
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	var now: Vector3 = (skeleton.get_bone_global_pose(end).origin - pose.origin).normalized()
	var turn: Quaternion = Quaternion.IDENTITY.slerp(Quaternion(now, (goal - pose.origin).normalized()), smoothstep(0.0, 1.0, _share))
	skeleton.set_bone_global_pose(bone, Transform3D(Basis(turn) * pose.basis, pose.origin))
