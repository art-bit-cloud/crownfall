class_name HiltHand
extends SkeletonModifier3D
## Keeps the left hand of the warrior on the hilt. The clips were made for a long hilt, so on a shorter one it would close on nothing behind
## the pommel; and the mix of two clips would let go of it for a moment. Where the hand is already on the hilt this changes nothing.

const CLIPS: Array[StringName] = [&"idle", &"shoulder", &"hoist", &"spin", &"attack_1", &"attack_1_shoulder", &"attack_2", &"attack_3", &"skill_2", &"skill_3", &"skill_3_heavy", &"skill_4"]
## The middle of the left fist, in the space of its bone, and the first place of the hilt it takes, back from the right hand
## (tools/off_hand.gd measures both).
const PALM: Vector3 = Vector3(0.0306, -0.0441, -0.0180)
const FIRST: float = -0.02
## A hand that comes from elsewhere, as from the run: up to the first it comes all the way, from the second on it is still on its way.
## Once on the hilt it does not let go until a clip without both hands begins.
const NEAR: float = 0.20
const FAR: float = 0.40
## Share by second, to come and to leave.
const QUICK: float = 14.0

var is_holding: bool = false
## The last place of the hilt (GearMount.hilt).
var reach: float = 0.23

var _share: float = 0.0
var _has_it: bool = false
var _arm: int = -1
var _fore: int = -1
var _hand: int = -1
var _grip: int = -1


func _ready() -> void:
	var skeleton: Skeleton3D = get_skeleton()
	_arm = skeleton.find_bone(&"arm_l")
	_fore = skeleton.find_bone(&"fore_l")
	_hand = skeleton.find_bone(&"hand_l")
	_grip = skeleton.find_bone(&"grip_r")


func _process_modification_with_delta(delta: float) -> void:
	_share = move_toward(_share, 1.0 if is_holding else 0.0, QUICK * delta)
	if not is_holding:
		_has_it = false
	if _share <= 0.0:
		return
	var skeleton: Skeleton3D = get_skeleton()
	var hand: Transform3D = skeleton.get_bone_global_pose(_hand)
	var palm: Vector3 = hand.orthonormalized() * PALM
	var pull: Vector3 = to_hilt(skeleton.get_bone_global_pose(_grip).orthonormalized(), palm, reach)
	if is_holding and _share >= 1.0 and pull.length() < NEAR:
		_has_it = true
	pull *= _share * (1.0 if _has_it else 1.0 - smoothstep(NEAR, FAR, pull.length()))
	if pull.length_squared() < 0.000016:
		return
	var from: Vector3 = skeleton.get_bone_global_pose(_arm).origin
	var elbow: Vector3 = skeleton.get_bone_global_pose(_fore).origin
	var upper: float = from.distance_to(elbow)
	var lower: float = elbow.distance_to(hand.origin)
	var way: Vector3 = hand.origin + pull - from
	var far: float = clampf(way.length(), absf(upper - lower) + 0.01, upper + lower - 0.002)
	way = way.normalized()
	# the elbow stays on the side where the clip has it
	var side: Vector3 = (elbow - from).slide(way)
	if side.length_squared() < 0.000001:
		return
	var along: float = (upper * upper - lower * lower + far * far) / (2.0 * far)
	var bent: Vector3 = from + way * along + side.normalized() * sqrt(maxf(upper * upper - along * along, 0.0))
	_aim(skeleton, _arm, elbow - from, bent - from, from)
	_aim(skeleton, _fore, hand.origin - elbow, from + way * far - bent, bent)
	skeleton.set_bone_global_pose(_hand, Transform3D(hand.basis, from + way * far))


## From the palm to the nearest place of the hilt.
static func to_hilt(grip: Transform3D, palm: Vector3, last: float) -> Vector3:
	var at: Vector3 = grip.affine_inverse() * palm
	return grip * Vector3(0.0, 0.0, clampf(at.z, FIRST, last)) - palm


func _aim(skeleton: Skeleton3D, bone: int, before: Vector3, now: Vector3, at: Vector3) -> void:
	var turn: Basis = Basis(Quaternion(before.normalized(), now.normalized()))
	skeleton.set_bone_global_pose(bone, Transform3D(turn * skeleton.get_bone_global_pose(bone).basis, at))
