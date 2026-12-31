class_name DollHead
extends SkeletonModifier3D
## The head of a doll of the circus, over its clips: it turns as far as it is told, even all the way back, and leans to one side.

const SPEED: float = 9.0

## Radians from the way of the body.
var goal: float = 0.0
var tilt: float = 0.0

var _turn: float = 0.0


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	var head: int = skeleton.find_bone(&"head") if skeleton != null else -1
	if head < 0:
		return
	_turn = lerpf(_turn, goal, 1.0 - exp(-SPEED * delta))
	if absf(_turn) < 0.01 and is_zero_approx(tilt):
		return
	var pose: Transform3D = skeleton.get_bone_global_pose(head)
	# clear of the bow and of the bent back: the face is brought up to look at him
	var up: Basis = Basis(Vector3.UP, _turn) * Basis(Vector3.BACK, tilt)
	skeleton.set_bone_global_pose(head, Transform3D(up * pose.basis, pose.origin))
