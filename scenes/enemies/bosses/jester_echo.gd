class_name JesterEcho
extends SkeletonModifier3D
## The hat and the tails of a false king: they hang as those of the real one do in the same moment. Springs do not work in a mirror.

var mother: JesterKing


func _process_modification_with_delta(_delta: float) -> void:
	if not is_instance_valid(mother):
		return
	var skeleton: Skeleton3D = get_skeleton()
	for bone: int in mother.hanging:
		skeleton.set_bone_pose_rotation(bone, mother.hanging[bone])
