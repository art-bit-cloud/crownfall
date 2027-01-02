class_name ShoulderPlates
extends SkeletonModifier3D
## The plate of each shoulder is one stiff piece ("pad_r", "pad_l"): it goes up with the arm, half of the way, and never bends.

const SHARE: float = 0.45
## Any higher and it would go into the helm.
const MOST: float = 0.85
const QUICK: float = 30.0

var _turns: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	var spine: int = skeleton.find_bone(&"spine")
	var trunk: Basis = (skeleton.get_bone_global_pose(spine).basis * skeleton.get_bone_global_rest(spine).basis.inverse()).orthonormalized()
	for i: int in 2:
		var side: String = ["r", "l"][i]
		var arm: int = skeleton.find_bone("arm_" + side)
		var fore: int = skeleton.find_bone("fore_" + side)
		var pad: int = skeleton.find_bone("pad_" + side)
		var hangs: Vector3 = (skeleton.get_bone_global_rest(fore).origin - skeleton.get_bone_global_rest(arm).origin).normalized()
		var from: Vector3 = skeleton.get_bone_global_pose(arm).origin
		var goes: Vector3 = trunk.inverse() * (skeleton.get_bone_global_pose(fore).origin - from).normalized()
		var wanted: Quaternion = Quaternion.IDENTITY
		var axis: Vector3 = hangs.cross(goes)
		if axis.length_squared() > 0.0004:
			wanted = Quaternion(axis.normalized(), minf(hangs.angle_to(goes) * SHARE, MOST))
		_turns[i] = _turns[i].slerp(wanted, 1.0 - exp(-QUICK * delta))
		skeleton.set_bone_global_pose(pad, Transform3D(trunk * Basis(_turns[i]) * skeleton.get_bone_global_rest(pad).basis, from))
