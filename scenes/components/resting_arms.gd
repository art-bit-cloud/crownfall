class_name RestingArms
extends SkeletonModifier3D
## The clips at rest are the same for every set (art/library.py), and the thicker plates need more room. The arms leave the body as much
## as the set asks, with the fists turned in. In the pose with the sword up only the elbows open, to leave the plates of the
## chest, and the fists stay on the handle. The blows stay as they were, and so do the clips.

const CLIPS: Array[StringName] = [&"relax", &"walk_relax", &"stop_relax"]
## Degrees for each set, as near as its plates allow standing and walking (art/resting_arms.py measures it):
## the arm to the trunk (below zero, away from it), the forearm to the trunk, the elbow, the fist inwards.
const SETS: Dictionary[String, Vector4] = {
	"set_eagle_female": Vector4(0.0, 0.0, 0.0, 20.0),
	"set_steel_female": Vector4(-3.0, 0.0, 0.0, 10.0),
	"set_lava_female": Vector4(-5.0, 0.0, 0.0, 10.0),
	"set_eagle_male": Vector4(0.0, 0.0, 0.0, 10.0),
	"set_steel_male": Vector4(-4.0, 0.0, 4.0, 10.0),
	"set_lava_male": Vector4(-8.0, 3.0, 4.0, 10.0),
	"set_silver_male": Vector4(-4.0, 0.0, 4.0, 10.0),
}
## Degrees that the left and the right elbow open around the line from the shoulder to the fist (art/guard_elbows.py measures it).
const GUARD: Dictionary[String, Vector2] = {
	"set_eagle_female": Vector2(17.0, 0.0),
	"set_steel_female": Vector2(5.0, 0.0),
	"set_lava_female": Vector2(45.0, 0.0),
	"set_eagle_male": Vector2(20.0, 0.0),
	"set_steel_male": Vector2(0.0, 0.0),
	"set_lava_male": Vector2(60.0, 6.0),
	"set_silver_male": Vector2(20.0, 0.0),
}
const SECONDS: float = 0.22

## Set by the visual at each new clip.
var is_resting: bool = false
var is_on_guard: bool = false

var _turns: Vector4 = Vector4.ZERO
var _share: float = 0.0
var _elbows: Vector2 = Vector2.ZERO
var _guard_share: float = 0.0


func fit(look: BodyLook, rarity: int) -> void:
	_turns = SETS.get(look.set_path(rarity).get_file().get_basename(), Vector4.ZERO)
	_elbows = GUARD.get(look.set_path(rarity).get_file().get_basename(), Vector2.ZERO)
	active = _turns != Vector4.ZERO


## The body fell: the next clip starts from zero.
func let_go() -> void:
	is_resting = false
	is_on_guard = false
	_share = 0.0
	_guard_share = 0.0


func _process_modification_with_delta(delta: float) -> void:
	_share = move_toward(_share, 1.0 if is_resting else 0.0, delta / SECONDS)
	_guard_share = move_toward(_guard_share, 1.0 if is_on_guard else 0.0, delta / SECONDS)
	if _guard_share > 0.0:
		_open_elbow("l", -_elbows.x * smoothstep(0.0, 1.0, _guard_share))
		_open_elbow("r", _elbows.y * smoothstep(0.0, 1.0, _guard_share))
	if _share == 0.0:
		return
	var turns: Vector4 = _turns * smoothstep(0.0, 1.0, _share) * (PI / 180.0)
	var skeleton: Skeleton3D = get_skeleton()
	var spine: int = skeleton.find_bone(&"spine")
	var chest: Basis = (skeleton.get_bone_global_pose(spine).basis * skeleton.get_bone_global_rest(spine).basis.inverse()).orthonormalized()
	for side: String in ["r", "l"]:
		var inwards: float = -1.0 if side == "r" else 1.0
		var arm: int = skeleton.find_bone("arm_" + side)
		var fore: int = skeleton.find_bone("fore_" + side)
		_turn(skeleton, arm, chest * Basis(Vector3.BACK, inwards * turns.x) * chest.inverse())
		_turn(skeleton, fore, chest * Basis(Vector3.BACK, inwards * turns.y) * Basis(Vector3.RIGHT, turns.z) * chest.inverse())
		var way: Vector3 = skeleton.get_bone_global_pose(skeleton.find_bone("hand_" + side)).origin - skeleton.get_bone_global_pose(fore).origin
		_turn(skeleton, fore, Basis(way.normalized(), -inwards * turns.w))


func _open_elbow(side: String, degrees: float) -> void:
	if degrees == 0.0:
		return
	var skeleton: Skeleton3D = get_skeleton()
	var arm: int = skeleton.find_bone("arm_" + side)
	var hand: int = skeleton.find_bone("hand_" + side)
	var fist: Transform3D = skeleton.get_bone_global_pose(hand)
	var line: Vector3 = (fist.origin - skeleton.get_bone_global_pose(arm).origin).normalized()
	_turn(skeleton, arm, Basis(line, deg_to_rad(-degrees)))
	skeleton.set_bone_global_pose(hand, fist)


## Around its own joint, in the space of the skeleton.
func _turn(skeleton: Skeleton3D, bone: int, by: Basis) -> void:
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	skeleton.set_bone_global_pose(bone, Transform3D(by * pose.basis, pose.origin))
