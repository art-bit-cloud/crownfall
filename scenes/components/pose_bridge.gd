class_name PoseBridge
extends SkeletonModifier3D
## A clip that begins takes the body from the pose where it is, with the speed it has. The clip runs from its first tick, so the blow
## arrives when the rules say: only the distance between the two poses dies out in some ticks.

## Faster than this the body would overshoot (radians and metres in a second).
const FASTEST: float = 9.0
const FASTEST_HIPS: float = 1.5
## Height of the middle of a knee that rests on the ground, in metres.
const KNEE: float = 0.1

## What was on the screen in the last two ticks, by bone.
var _now: Array[Quaternion] = []
var _before: Array[Quaternion] = []
var _place: Vector3 = Vector3.ZERO
var _place_before: Vector3 = Vector3.ZERO
var _hips: int = -1
## A roll carries the whole body by the root: without it who gets up would float for a moment.
var _root: int = -1
var _root_place: Vector3 = Vector3.ZERO
var _root_off: Vector3 = Vector3.ZERO
## bone: axis of the way from the clip to the old pose. The angle and its speed are apart.
var _axes: Array[Vector3] = []
var _angles: PackedFloat32Array = []
var _speeds: PackedFloat32Array = []
var _off: Vector3 = Vector3.ZERO
var _off_speed: Vector3 = Vector3.ZERO
var _is_asked: bool = false
var _stands: bool = false
var _seconds: float = 0.0
var _length: float = 0.0


## Call right before the clip changes. stands: the feet or the knees look for the ground on the way, for who gets up from a crouch.
func cross(seconds: float, stands: bool = false) -> void:
	if _now.is_empty():
		return
	_stands = stands
	_is_asked = true
	_length = seconds
	_seconds = 0.0


func let_go() -> void:
	_is_asked = false
	_length = 0.0
	_now.clear()
	_before.clear()


func _process_modification_with_delta(delta: float) -> void:
	if delta <= 0.0 or HitStop.is_active():
		if not _now.is_empty():
			_paint_last()
		return
	var skeleton: Skeleton3D = get_skeleton()
	if _hips < 0:
		_hips = skeleton.find_bone(&"hips")
		_root = skeleton.find_bone(&"root")
	if _is_asked:
		_measure(skeleton, delta)
	_seconds += delta
	if _seconds < _length:
		var share: float = _seconds / _length
		for bone: int in _axes.size():
			var angle: float = _fade(_angles[bone], _speeds[bone], share)
			if absf(angle) > 0.0005:
				skeleton.set_bone_pose_rotation(bone, (Quaternion(_axes[bone], angle) * skeleton.get_bone_pose_rotation(bone)).normalized())
		var off: Vector3 = Vector3(_fade(_off.x, _off_speed.x, share), _fade(_off.y, _off_speed.y, share), _fade(_off.z, _off_speed.z, share))
		skeleton.set_bone_pose_position(_hips, skeleton.get_bone_pose_position(_hips) + off)
		if _root >= 0:
			skeleton.set_bone_pose_position(_root, skeleton.get_bone_pose_position(_root) + _root_off * _fade(1.0, 0.0, share))
		if _stands:
			_reach_the_ground(skeleton, 1.0 - smoothstep(0.6, 1.0, share))
	_before = _now
	_now = []
	for bone: int in skeleton.get_bone_count():
		_now.append(skeleton.get_bone_pose_rotation(bone))
	if _root >= 0:
		_root_place = skeleton.get_bone_pose_position(_root)
	_place_before = _place
	_place = skeleton.get_bone_pose_position(_hips)


## Folded legs that open without the weight on them would leave the body in the air.
func _reach_the_ground(skeleton: Skeleton3D, share: float) -> void:
	var gap: float = INF
	for side: String in ["l", "r"]:
		var foot: int = skeleton.find_bone("foot_" + side)
		var shin: int = skeleton.find_bone("shin_" + side)
		if foot < 0 or shin < 0:
			return
		gap = minf(gap, skeleton.get_bone_global_pose(foot).origin.y - skeleton.get_bone_global_rest(foot).origin.y)
		gap = minf(gap, skeleton.get_bone_global_pose(shin).origin.y - KNEE)
	if gap <= 0.0:
		return
	var place: Transform3D = skeleton.get_bone_global_pose(_hips)
	place.origin.y -= gap * share
	skeleton.set_bone_global_pose(_hips, place)


## Holds the picture while the time is stopped by a blow.
func _paint_last() -> void:
	var skeleton: Skeleton3D = get_skeleton()
	for bone: int in _now.size():
		skeleton.set_bone_pose_rotation(bone, _now[bone])
	skeleton.set_bone_pose_position(_hips, _place)
	if _root >= 0:
		skeleton.set_bone_pose_position(_root, _root_place)


func _measure(skeleton: Skeleton3D, delta: float) -> void:
	_is_asked = false
	_axes.clear()
	_angles.clear()
	_speeds.clear()
	for bone: int in _now.size():
		var way: Vector3 = _turn_of(_now[bone] * skeleton.get_bone_pose_rotation(bone).inverse())
		var angle: float = way.length()
		var axis: Vector3 = way / angle if angle > 0.0001 else Vector3.UP
		_axes.append(axis)
		_angles.append(angle)
		var speed: float = _turn_of(_now[bone] * _before[bone].inverse()).dot(axis) / delta if _before.size() == _now.size() else 0.0
		_speeds.append(clampf(speed, -FASTEST, FASTEST))
	if _root >= 0:
		_root_off = _root_place - skeleton.get_bone_pose_position(_root)
	_off = _place - skeleton.get_bone_pose_position(_hips)
	_off_speed = ((_place - _place_before) / delta).limit_length(FASTEST_HIPS) if _before.size() == _now.size() else Vector3.ZERO


func _turn_of(by: Quaternion) -> Vector3:
	var short: Quaternion = by.normalized() if by.w >= 0.0 else -by.normalized()
	return short.get_axis() * short.get_angle() if short.w < 0.9999999 else Vector3.ZERO


## From x with the speed v to zero without any speed, in _length seconds.
func _fade(x: float, v: float, share: float) -> float:
	var left: float = 1.0 - share
	var speed: float = v * _length
	# it never goes away from the clip for more than a moment
	if speed * x > 0.0:
		speed = signf(speed) * minf(absf(speed), absf(x) * 1.5)
	return left * left * left * (x * (1.0 + 3.0 * share + 6.0 * share * share) + speed * share * (1.0 + 3.0 * share))
