class_name VharogLimbs
extends SkeletonModifier3D
## Over the clips: the sole that carries the weight stays where it landed, the soles follow the slope, the free hand stays on the
## handle while a clip gives way to another, and the head looks at someone.

signal stepped(side: int, where: Vector3)

const NAMES: Array[String] = ["r", "l"]
## A sole that has to go back to its place walks there.
const REACH: float = 0.995

## The blow says when each sole carries weight.
var down: Array[bool] = [true, true]
var is_on: bool = true
## Radians to his left. The owner limits it.
var look: float = 0.0
## 1 with both hands on the handle.
var two: float = 0.0
## Farther than this from where the clip wants it, the sole steps.
var patience: float = 0.10
var step_seconds: float = 0.24
var step_height: float = 0.07
## Height of the floor under each foot, from the body, and its slope. The owner measures them.
var floors: Array[float] = [0.0, 0.0]
var slopes: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]

var _bones: Dictionary[String, int] = {}
var _lock: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _yaw: Array[float] = [0.0, 0.0]
var _held: Array[bool] = [false, false]
var _weight: Array[float] = [0.0, 0.0]
var _shift: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _twist: Array[float] = [0.0, 0.0]
var _step: Array[float] = [-1.0, -1.0]
var _seen: float = 0.0
var _grip: float = 0.0
var _low: float = 0.0
## Where each sole is in the world, after everything. For the tests and for the sounds.
var soles: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]


func _ready() -> void:
	for bone: String in ["hips", "neck", "head", "arm_l", "fore_l", "hand_l", "grip_l", "prop", "leg_r", "shin_r", "foot_r", "toe_r", "leg_l", "shin_l", "foot_l", "toe_l"]:
		_bones[bone] = get_skeleton().find_bone(bone)


func forget() -> void:
	_held = [false, false]
	_weight = [0.0, 0.0]
	_step = [-1.0, -1.0]


func is_holding(side: int) -> bool:
	return _held[side] and _step[side] < 0.0


## The space where the body is drawn, not where the rules already have it: between two ticks they differ by some centimetres.
func _space() -> Transform3D:
	var skeleton: Skeleton3D = get_skeleton()
	return skeleton.get_global_transform_interpolated() if skeleton.is_inside_tree() else Transform3D.IDENTITY


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	var space: Transform3D = _space()
	var calm: float = 0.0 if HitStop.is_active() else delta
	_seen = lerpf(_seen, look, 1.0 - exp(-7.0 * calm))
	if absf(_seen) > 0.002:
		_turn(skeleton, _bones["neck"], _seen * 0.4)
		_turn(skeleton, _bones["head"], _seen * 0.6)
	# The lowest foot takes the pelvis with it.
	var low: float = minf(minf(floors[0], floors[1]), 0.0) if is_on else 0.0
	_low = lerpf(_low, low, 1.0 - exp(-10.0 * calm))
	if absf(_low) > 0.002:
		var hips: Transform3D = skeleton.get_bone_global_pose(_bones["hips"])
		hips.origin.y += _low
		# The feet come back to the floor below.
		skeleton.set_bone_global_pose(_bones["hips"], hips)
	for side: int in 2:
		_plant(skeleton, space, side, calm)
	_grip = move_toward(_grip, two, calm * 8.0)
	if _grip > 0.01:
		_hold(skeleton)


func _turn(skeleton: Skeleton3D, bone: int, angle: float) -> void:
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(Vector3.UP, angle) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)


func _plant(skeleton: Skeleton3D, space: Transform3D, side: int, delta: float) -> void:
	var tag: String = NAMES[side]
	var foot: Transform3D = skeleton.get_bone_global_pose(_bones["foot_" + tag])
	var toe: Vector3 = skeleton.get_bone_global_pose(_bones["toe_" + tag]).origin
	# Going down with the hips is not for the feet.
	foot.origin.y -= _low
	toe.y -= _low
	var ball: Vector3 = space * toe
	var way: Vector3 = space.basis * (toe - foot.origin)
	var yaw: float = atan2(-way.x, -way.z)
	if not is_on or not down[side]:
		_held[side] = false
		_step[side] = -1.0
	elif not _held[side]:
		_held[side] = true
		_step[side] = -1.0
		_lock[side] = ball
		_yaw[side] = yaw
		_weight[side] = 1.0
	if _held[side]:
		_shift[side] = _lock[side] - ball
		_shift[side].y = 0.0
		_twist[side] = angle_difference(yaw, _yaw[side])
		var far: float = _shift[side].length()
		var other: int = 1 - side
		if _step[side] < 0.0 and (far > patience or absf(_twist[side]) > 0.45) and _step[other] < 0.0:
			_step[side] = 0.0
		if _step[side] >= 0.0:
			_step[side] += delta / step_seconds
			if _step[side] >= 1.0:
				_step[side] = -1.0
				_lock[side] = ball
				_yaw[side] = yaw
				_shift[side] = Vector3.ZERO
				_twist[side] = 0.0
				stepped.emit(side, ball)
	else:
		_weight[side] = move_toward(_weight[side], 0.0, delta / 0.10)
	var share: float = _weight[side]
	var lift: float = 0.0
	if _step[side] >= 0.0:
		share *= 1.0 - smoothstep(0.0, 1.0, _step[side])
		lift = sin(_step[side] * PI) * step_height
	var ground: float = floors[side] if is_on else 0.0
	soles[side] = ball + _shift[side] * share + Vector3.UP * (lift + ground)
	if share < 0.001 and lift < 0.001 and absf(ground) < 0.002 and absf(_low) < 0.002:
		return
	var turned: Basis = Basis(Vector3.UP, _twist[side] * share)
	var tilt: Basis = Basis(space.basis.get_rotation_quaternion().inverse() * slopes[side] * space.basis.get_rotation_quaternion()) if is_on else Basis.IDENTITY
	var goal: Transform3D = foot
	var arm: Vector3 = foot.origin - toe
	goal.basis = tilt * turned * foot.basis
	goal.origin = toe + tilt * turned * arm + space.basis.inverse() * (_shift[side] * share) + Vector3.UP * (lift + ground)
	var short: float = bend(skeleton, _bones["leg_" + tag], _bones["shin_" + tag], _bones["foot_" + tag], goal)
	# The leg does not reach the old place any more: the sole leaves the floor instead of being dragged.
	if short > 0.004 and _held[side] and _step[side] < 0.0:
		_step[side] = 0.0


## Two bones reach a place, with the joint on the side where it already was. Gives back what is missing.
static func bend(skeleton: Skeleton3D, upper: int, lower: int, end: int, goal: Transform3D) -> float:
	var a: Transform3D = skeleton.get_bone_global_pose(upper)
	var b: Transform3D = skeleton.get_bone_global_pose(lower)
	var c: Transform3D = skeleton.get_bone_global_pose(end)
	var one: float = a.origin.distance_to(b.origin)
	var two_: float = b.origin.distance_to(c.origin)
	var way: Vector3 = goal.origin - a.origin
	var far: float = clampf(way.length(), absf(one - two_) + 0.02, (one + two_) * REACH)
	way = way.normalized()
	var pole: Vector3 = b.origin - a.origin
	pole = pole - way * pole.dot(way)
	if pole.length() < 0.002:
		pole = Vector3.FORWARD - way * Vector3.FORWARD.dot(way)
	pole = pole.normalized()
	var along: float = (one * one - two_ * two_ + far * far) / (2.0 * far)
	var joint: Vector3 = a.origin + way * along + pole * sqrt(maxf(one * one - along * along, 0.0))
	var tip: Vector3 = a.origin + way * far
	a.basis = Basis(_arc(b.origin - a.origin, joint - a.origin)) * a.basis
	var low: Basis = Basis(_arc(c.origin - b.origin, tip - joint)) * b.basis
	skeleton.set_bone_global_pose(upper, a)
	skeleton.set_bone_global_pose(lower, Transform3D(low, joint))
	skeleton.set_bone_global_pose(end, Transform3D(goal.basis, tip))
	return goal.origin.distance_to(tip)


static func _arc(from: Vector3, to: Vector3) -> Quaternion:
	from = from.normalized()
	to = to.normalized()
	if from.dot(to) > 0.99999:
		return Quaternion.IDENTITY
	return Quaternion(from, to)


## The free hand stays on the line of the handle.
func _hold(skeleton: Skeleton3D) -> void:
	var prop: Transform3D = skeleton.get_bone_global_pose(_bones["prop"])
	var line: Vector3 = (prop.basis * skeleton.get_bone_global_rest(_bones["prop"]).basis.inverse() * Vector3.FORWARD).normalized()
	var fist: Vector3 = skeleton.get_bone_global_pose(_bones["grip_l"]).origin
	var gap: Vector3 = prop.origin + line * (fist - prop.origin).dot(line) - fist
	if gap.length() > 0.45 or gap.length() < 0.004:
		return
	var hand: Transform3D = skeleton.get_bone_global_pose(_bones["hand_l"])
	hand.origin += gap * smoothstep(0.0, 1.0, _grip)
	bend(skeleton, _bones["arm_l"], _bones["fore_l"], _bones["hand_l"], hand)
