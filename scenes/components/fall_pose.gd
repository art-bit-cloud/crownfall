class_name FallPose
extends SkeletonModifier3D
## Off the ground the run stops: the knees fold, the arms open and the legs look for the floor. On the floor the hips go down with the
## speed of the fall and come back, while the steps go on. Only the picture: no command waits for it. After the lean, before the feet.

const WORLD: int = 1
## The clip goes on for this long off the ground, so that a bump is not a fall (ticks).
const WAITS: int = 5
## Closer to the floor than this when it would begin, it is not a fall (metres).
const LEAST: float = 0.35
## How fast the pose of the air comes and goes, and how fast all of it goes at a command (per second).
const COMES: float = 5.5
const GOES: float = 9.0
const CUT: float = 12.0
## The legs begin to stretch this far from the floor (metres).
const SEARCHES: float = 1.7
## Each foot from the joint of its leg: to the side, ahead and below it, in shares of the whole leg. First the one ahead.
const AHEAD: Vector3 = Vector3(0.06, 0.30, 0.74)
const BEHIND: Vector3 = Vector3(0.08, -0.26, 0.80)
## And when the floor is near.
const LANDS_AHEAD: Vector3 = Vector3(0.07, 0.20, 0.93)
const LANDS_BEHIND: Vector3 = Vector3(0.08, -0.04, 0.90)
## The arm and the forearm, to the side, up and ahead.
const ARM: Vector3 = Vector3(0.74, -0.52, 0.06)
const FORE: Vector3 = Vector3(0.62, 0.10, 0.50)
## The spring of the landing: pull, what of the speed of the fall goes into the hips, and the deepest it goes (metres).
const PULL: float = 12.0
const TAKES: float = 0.95
const DEEPEST: float = 0.34
## Turn of the back and of the head for each metre that the hips go down.
const BENDS: float = 1.25
const LOOKS: float = 0.75
## A landing slower than this is only a step (metres in a second).
const SOFT: float = 2.4

## Set by the visual in each tick.
var body: Node3D
## The right arm carries a weapon and keeps its clip.
var is_right_busy: bool = false
var is_free: bool = true

var _air: float = 0.0
var _ticks: int = 0
var _is_falling: bool = false
var _far: float = 0.0
var _allowed: float = 1.0
## Where the hips are under their clip, and their speed.
var _low: Vector2 = Vector2.ZERO
var _left_ahead: bool = true
## How the arm with the weapon was when he left the ground, by bone: it does not go on swinging with the run.
var _grasp: Dictionary[int, Quaternion] = {}
var _hips: int = -1
var _spine: int = -1
var _head: int = -1
var _legs: Array[Vector3i] = []
var _query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()


func is_falling() -> bool:
	return _is_falling


## How much the hips are down because of a landing, in metres.
func depth() -> float:
	return _low.x * _allowed


func air_share() -> float:
	return _air * _allowed


func let_go() -> void:
	_air = 0.0
	_ticks = 0
	_is_falling = false
	_low = Vector2.ZERO


## Each tick. Returns the speed of a landing that counts, or 0.
func follow(is_on_floor: bool, speed: float) -> float:
	if is_on_floor:
		var hit: float = speed if _is_falling and is_free and speed > SOFT else 0.0
		_ticks = 0
		_is_falling = false
		if hit > 0.0:
			_low.y = maxf(_low.y, hit * TAKES)
		return hit
	_ticks += 1
	_far = _look_down()
	if not _is_falling and _ticks > WAITS and _far > LEAST and is_free:
		_is_falling = true
		_left_ahead = _foot_ahead()
		_grasp.clear()
	return 0.0


func _look_down() -> float:
	var from: Vector3 = body.global_position + Vector3.UP * 0.3
	_query.from = from
	_query.to = from + Vector3.DOWN * 6.0
	_query.collision_mask = WORLD
	var found: Dictionary = body.get_world_3d().direct_space_state.intersect_ray(_query)
	return from.y - 0.3 - (found.position as Vector3).y if not found.is_empty() else 6.0


func _foot_ahead() -> bool:
	if _legs.is_empty():
		return true
	var skeleton: Skeleton3D = get_skeleton()
	var way: Vector3 = skeleton.global_basis.inverse() * -body.global_basis.z
	return skeleton.get_bone_global_pose(_legs[0].z).origin.dot(way) > skeleton.get_bone_global_pose(_legs[1].z).origin.dot(way)


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if _legs.is_empty():
		if not FootPlant.fits(skeleton):
			return
		_hips = skeleton.find_bone(&"hips")
		_spine = skeleton.find_bone(&"spine")
		_head = skeleton.find_bone(&"head")
		for side: String in FootPlant.SIDES:
			_legs.append(Vector3i(skeleton.find_bone("leg_" + side), skeleton.find_bone("shin_" + side), skeleton.find_bone("foot_" + side)))
	if delta > 0.0 and not HitStop.is_active():
		_air = move_toward(_air, 1.0 if _is_falling else 0.0, (COMES if _is_falling else GOES) * delta)
		_allowed = move_toward(_allowed, 1.0 if is_free else 0.0, CUT * delta)
		_low = TurnLead.spring(_low, 0.0, PULL, 0.9, delta)
		_low.x = clampf(_low.x, -0.02, DEEPEST)
	var air: float = smoothstep(0.0, 1.0, _air) * _allowed
	var low: float = _low.x * _allowed
	if air < 0.001 and absf(low) < 0.001:
		return
	var into: Basis = skeleton.global_basis.orthonormalized().inverse() * body.global_basis.orthonormalized()
	var right: Vector3 = into.x
	var up: Vector3 = into.y
	var ahead: Vector3 = -into.z
	var feet: Array[Transform3D] = [skeleton.get_bone_global_pose(_legs[0].z), skeleton.get_bone_global_pose(_legs[1].z)]
	var hips: Transform3D = skeleton.get_bone_global_pose(_hips)
	hips.origin -= up * low
	skeleton.set_bone_global_pose(_hips, hips)
	_turn(skeleton, _spine, Basis(right, -low * BENDS - 0.10 * air))
	_turn(skeleton, _head, Basis(right, low * LOOKS - 0.12 * air))
	var near: float = 1.0 - smoothstep(0.1, SEARCHES, _far)
	for i: int in 2:
		var leads: bool = (i == 0) == _left_ahead
		var place: Vector3 = (AHEAD if leads else BEHIND).lerp(LANDS_AHEAD if leads else LANDS_BEHIND, near)
		var out: float = -1.0 if i == 0 else 1.0
		var hang: Vector3 = skeleton.get_bone_global_pose(_legs[i].x).origin + (right * place.x * out + ahead * place.y - up * place.z) * FootPlant.whole(skeleton, _legs[i])
		FootPlant.reach(skeleton, _hips, _legs[i], feet[i].origin.lerp(hang, air))
		var foot: Transform3D = skeleton.get_bone_global_pose(_legs[i].z)
		# In the air the toes hang a little. On the floor the sole is the one of the clip.
		var flat: Basis = Basis(right, lerpf(-0.45 if leads else -0.75, 0.0, near)) * skeleton.get_bone_global_rest(_legs[i].z).basis
		foot.basis = Basis(feet[i].basis.get_rotation_quaternion().slerp(flat.get_rotation_quaternion(), air))
		skeleton.set_bone_global_pose(_legs[i].z, foot)
	# On the floor the arms come down with the weight.
	_open_arm(skeleton, "l", -right, up, ahead, air)
	if is_right_busy:
		_hold_arm(skeleton, air)
	else:
		_open_arm(skeleton, "r", right, up, ahead, air)


func _hold_arm(skeleton: Skeleton3D, share: float) -> void:
	if share <= 0.0:
		return
	for part: StringName in [&"arm_r", &"fore_r", &"hand_r", &"grip_r"]:
		var bone: int = skeleton.find_bone(part)
		if bone < 0:
			continue
		var now: Quaternion = skeleton.get_bone_pose_rotation(bone).normalized()
		if not _grasp.has(bone):
			_grasp[bone] = now
		skeleton.set_bone_pose_rotation(bone, now.slerp(_grasp[bone], share))


func _open_arm(skeleton: Skeleton3D, side: String, out: Vector3, up: Vector3, ahead: Vector3, share: float) -> void:
	if share <= 0.0:
		return
	var bones: Array[int] = [skeleton.find_bone("arm_" + side), skeleton.find_bone("fore_" + side), skeleton.find_bone("hand_" + side)]
	if bones.has(-1):
		return
	for i: int in 2:
		var way: Vector3 = ARM if i == 0 else FORE
		var goal: Vector3 = (out * way.x + up * way.y + ahead * way.z).normalized()
		var now: Vector3 = (skeleton.get_bone_global_pose(bones[i + 1]).origin - skeleton.get_bone_global_pose(bones[i]).origin).normalized()
		_turn(skeleton, bones[i], Basis(Quaternion.IDENTITY.slerp(Quaternion(now, goal), share * 0.85)))


func _turn(skeleton: Skeleton3D, bone: int, by: Basis) -> void:
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	skeleton.set_bone_global_pose(bone, Transform3D(by * pose.basis, pose.origin))
