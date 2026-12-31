class_name SeatPose
extends SkeletonModifier3D
## Sits the body of the king on top of whatever clip it plays. 1 is seated, 0 leaves the clip alone.

## Bone, and how much it turns in the space of the body, in degrees. The children go along.
const TURNS: Array[Array] = [
	["spine", Vector3(6.0, 0.0, 0.0)],
	["leg_l", Vector3(84.0, 0.0, -9.0)], ["shin_l", Vector3(-80.0, 0.0, 0.0)],
	["leg_r", Vector3(78.0, 0.0, 9.0)], ["shin_r", Vector3(-70.0, 0.0, 0.0)],
	["arm_l", Vector3(26.0, 0.0, -10.0)], ["fore_l", Vector3(48.0, 0.0, 0.0)],
	["arm_r", Vector3(26.0, 0.0, 10.0)], ["fore_r", Vector3(48.0, 0.0, 0.0)],
	["tabard", Vector3(58.0, 0.0, 0.0)],
	["head", Vector3(-12.0, 0.0, 0.0)],
]

var amount: float = 1.0


func _process_modification_with_delta(_delta: float) -> void:
	if amount <= 0.0:
		return
	var bones: Skeleton3D = get_skeleton()
	for turn: Array in TURNS:
		var bone: int = bones.find_bone(turn[0])
		if bone < 0:
			continue
		var pose: Transform3D = bones.get_bone_global_pose(bone)
		pose.basis = Basis.from_euler(turn[1] * (PI / 180.0) * amount) * pose.basis
		bones.set_bone_global_pose(bone, pose)
