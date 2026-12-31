class_name PhotoGaze
extends SkeletonModifier3D
## The face looks for the lens over any pose, as far as a neck goes.

const MOST: float = deg_to_rad(52.0)
const RATE: float = 7.0
## The faces of all the bodies look to -Z at rest.
const FACE: Vector3 = Vector3.FORWARD

## In the world.
var lens: Vector3 = Vector3.ZERO

var _turn: Quaternion = Quaternion.IDENTITY


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	var head: int = skeleton.find_bone(&"head")
	if head < 0:
		return
	var pose: Transform3D = skeleton.get_bone_global_pose(head)
	var now: Vector3 = (pose.basis * skeleton.get_bone_global_rest(head).basis.inverse() * FACE).normalized()
	var way: Vector3 = (skeleton.to_local(lens) - pose.origin).normalized()
	var goal: Quaternion = Quaternion.IDENTITY
	if now.dot(way) > -0.9:
		goal = Quaternion(now, way)
		var angle: float = goal.get_angle()
		if angle > MOST:
			goal = Quaternion.IDENTITY.slerp(goal, MOST / angle)
	_turn = _turn.slerp(goal, 1.0 - exp(-RATE * delta))
	skeleton.set_bone_global_pose(head, Transform3D(Basis(_turn) * pose.basis, pose.origin))
