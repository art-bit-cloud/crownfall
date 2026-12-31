class_name HangingCloth
extends SpringBoneSimulator3D
## Moves the strips "cloth0_0", "cloth0_1"... that hang from the hips and stay out of the legs.

const STRIPS: int = 3
const BONES: int = 4
## The legs: bone, the next one and the radius.
const LEGS: Array[Array] = [[&"leg_l", &"shin_l", 0.11], [&"leg_r", &"shin_r", 0.11], [&"shin_l", &"foot_l", 0.09], [&"shin_r", &"foot_r", 0.09]]


func _ready() -> void:
	setting_count = STRIPS
	for i: int in STRIPS:
		set_root_bone_name(i, "cloth%d_0" % i)
		set_end_bone_name(i, "cloth%d_%d" % [i, BONES - 1])
		set_extend_end_bone(i, true)
		set_end_bone_length(i, 0.2)
		set_stiffness(i, 1.3)
		set_drag(i, 0.4)
		set_gravity(i, 1.6)
		set_radius(i, 0.04)
		set_enable_all_child_collisions(i, true)
	var skeleton: Skeleton3D = get_skeleton()
	for leg: Array in LEGS:
		var from: int = skeleton.find_bone(leg[0])
		var line: Vector3 = skeleton.get_bone_global_rest(from).affine_inverse() * skeleton.get_bone_global_rest(skeleton.find_bone(leg[1])).origin
		var round_leg: SpringBoneCollisionCapsule3D = SpringBoneCollisionCapsule3D.new()
		round_leg.radius = leg[2]
		round_leg.height = line.length() + leg[2] * 2.0
		add_child(round_leg)
		round_leg.bone_name = leg[0]
		round_leg.position_offset = line * 0.5
		round_leg.rotation_offset = Quaternion(Vector3.UP, line.normalized())
