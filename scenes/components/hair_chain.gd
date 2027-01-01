class_name HairChain
extends SkeletonModifier3D
## Moves the "hair_0", "hair_1"... bones as a rope that hangs from the head and slides over the body.

const STEP: float = 1.0 / 90.0
const PASSES: int = 5
const GRAVITY: Vector3 = Vector3(0, -13.0, 0)
const AIR: float = 4.5
## Fast blows lift the hair a little and never over the head.
const RISE: float = 0.7
const FASTEST: float = 7.0
## How far under its root each joint stays, as a share of its length, and how much one part can fold over the one before.
const HANG: float = 0.35
const FOLD: float = 0.6
## How much the hair wants its own shape back, stronger next to the head.
const SHAPE: float = 70.0
const PASS_ON: float = 0.35
const TELEPORT: float = 2.0
## From bone, to bone, radius. The radius has the thickness of the hair.
const BODY: Array[Array] = [[&"hips", &"spine", 0.19], [&"spine", &"head", 0.185], [&"arm_l", &"arm_r", 0.135], [&"arm_r", &"fore_r", 0.105], [&"arm_l", &"fore_l", 0.105], [&"leg_r", &"shin_r", 0.15], [&"leg_l", &"shin_l", 0.15]]

## How much it wants its own shape back, and how much of that each joint passes to the next one. A plume is stiffer than hair.
var shape: float = SHAPE
var pass_on: float = PASS_ON
## Nearer to the back, as who has wings needs: radians that its own shape turns in, and how thick the body is taken to be.
var tuck: float = 0.0
var body_share: float = 1.0
## How long and thick it is after its first part.
var share: float = 1.0:
	set(value):
		if share == value:
			return
		share = value
		if not _bones.is_empty():
			_measure()

var _bones: PackedInt32Array = PackedInt32Array()
## Joints in the rest pose. The last one is the point of the hair, which has no bone.
var _rest: PackedVector3Array = PackedVector3Array()
var _whole: PackedVector3Array = PackedVector3Array()
var _points: PackedVector3Array = PackedVector3Array()
var _speeds: PackedVector3Array = PackedVector3Array()
var _lengths: PackedFloat32Array = PackedFloat32Array()
var _body: Array[PackedInt32Array] = []
var _head: int = -1
var _left: float = 0.0


func _ready() -> void:
	var skeleton: Skeleton3D = get_skeleton()
	_head = skeleton.find_bone(&"head")
	var bone: int = skeleton.find_bone(&"hair_0")
	while bone >= 0:
		_bones.append(bone)
		_whole.append(skeleton.get_bone_global_rest(bone).origin)
		bone = skeleton.find_bone("hair_%d" % _bones.size())
	var last: int = _whole.size() - 1
	_whole.append(_whole[last] * 2.0 - _whole[last - 1])
	_measure()
	for part: Array in BODY:
		_body.append(PackedInt32Array([skeleton.find_bone(part[0]), skeleton.find_bone(part[1])]))


func _measure() -> void:
	_rest = _whole.duplicate()
	_lengths.clear()
	for i: int in _rest.size() - 1:
		_rest[i + 1] = _rest[i] + (_whole[i + 1] - _whole[i]) * (share if i > 0 else 1.0)
		_lengths.append(_rest[i].distance_to(_rest[i + 1]))


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	var world: Transform3D = skeleton.get_global_transform_interpolated()
	var head: Transform3D = world * skeleton.get_bone_global_pose(_head) * skeleton.get_bone_global_rest(_head).affine_inverse()
	if _points.is_empty() or _points[0].distance_to(head * _rest[0]) > TELEPORT:
		_points = head * _rest
		_speeds.resize(_points.size())
		_speeds.fill(Vector3.ZERO)
	if not HitStop.is_active():
		_left = minf(_left + delta, STEP * 6.0)
	var steps: int = floori(_left / STEP)
	_left -= steps * STEP
	var from: PackedVector3Array = PackedVector3Array()
	var to: PackedVector3Array = PackedVector3Array()
	for part: PackedInt32Array in _body:
		from.append(world * skeleton.get_bone_global_pose(part[0]).origin)
		to.append(world * skeleton.get_bone_global_pose(part[1]).origin)
	var start: Vector3 = _points[0]
	for step: int in steps:
		_points[0] = start.lerp(head * _rest[0], float(step + 1) / steps)
		_step(head, from, to, world.origin.y + 0.03)
	_points[0] = head * _rest[0]
	var places: PackedVector3Array = world.affine_inverse() * _points
	var turn: Basis = (skeleton.get_bone_global_pose(_head).basis * skeleton.get_bone_global_rest(_head).basis.inverse()).orthonormalized()
	for i: int in _bones.size():
		var before: Vector3 = (turn * (_rest[i + 1] - _rest[i])).normalized()
		var now: Vector3 = (places[i + 1] - places[i]).normalized()
		if before.dot(now) > -0.999:
			turn = Basis(Quaternion(before, now)) * turn
		skeleton.set_bone_global_pose(_bones[i], Transform3D((turn * skeleton.get_bone_global_rest(_bones[i]).basis).scaled_local(Vector3.ONE * (share if i > 0 else 1.0)), places[i]))


func _step(head: Transform3D, from: PackedVector3Array, to: PackedVector3Array, floor_height: float) -> void:
	var before: PackedVector3Array = _points.duplicate()
	var count: int = _points.size()
	for i: int in range(1, count):
		var home: Vector3 = head * (_rest[0] + (_rest[i] - _rest[0]).rotated(Vector3.RIGHT, tuck))
		var pull: float = shape * pow(pass_on, i - 1)
		_speeds[i] += (GRAVITY - _speeds[i] * AIR + (home - _points[i]) * pull) * STEP
		_speeds[i].y = minf(_speeds[i].y, RISE)
		_points[i] += _speeds[i] * STEP
	for attempt: int in PASSES:
		for i: int in range(1, count):
			_points[i].y = minf(_points[i].y, _points[0].y - (_rest[0].y - _rest[i].y) * HANG)
		for part: int in from.size():
			var radius: float = BODY[part][2] * body_share
			for i: int in range(1, count):
				# the root of the hair is part of the head and may be nearer
				var near: Vector3 = Geometry3D.get_closest_point_to_segment(_points[i], from[part], to[part])
				var out: Vector3 = _points[i] - near
				if out.length_squared() < radius * radius:
					_points[i] = near + out.normalized() * radius
		var way: Vector3 = (head.basis * (_rest[1] - _rest[0])).normalized()
		for i: int in range(1, count):
			var gap: Vector3 = (_points[i] - _points[i - 1]).normalized()
			var angle: float = way.angle_to(gap)
			if angle > FOLD and angle < PI - 0.01:
				gap = way.slerp(gap, FOLD / angle)
			_points[i] = _points[i - 1] + gap * _lengths[i - 1]
			_points[i].y = maxf(_points[i].y, floor_height)
			way = gap
	for i: int in range(1, count):
		_speeds[i] = ((_points[i] - before[i]) / STEP).limit_length(FASTEST)
