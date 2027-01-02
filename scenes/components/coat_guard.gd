class_name CoatGuard
extends SkeletonModifier3D
## Keeps a long coat out of the legs. The clips move the skirt as the short one of the first armor, and a knee ahead would come out through
## the cloth: here each strip that has a leg behind it goes out with the leg.

## Where each chain of the skirt (skirt0, skirt1...) hangs: degrees from the front, to his right (SKIRT in art/make_models.py).
const ANGLES: Array[float] = [48.0, 90.0, 128.0, 158.0, 202.0, 232.0, 270.0, 312.0]
## The coat at rest is an oval: half of the width and of the depth at the waist and at the hem.
const WAIST: Vector3 = Vector3(0.20, 0.97, 0.17)
const HEM: Vector3 = Vector3(0.35, 0.36, 0.26)
const MIDDLE: float = 0.04
## Heights that are looked at, for the upper and for the lower bone of each chain.
const UPPER: Array[float] = [0.88, 0.79]
const LOWER: Array[float] = [0.68, 0.56, 0.46, 0.36]
## The legs: bone, the next one, and the radius with its plates.
const LEGS: Array[Array] = [[&"leg_l", &"shin_l", 0.125], [&"leg_r", &"shin_r", 0.125], [&"shin_l", &"foot_l", 0.115], [&"shin_r", &"foot_r", 0.115]]
## A strip also gives way to a leg that is a little to its side, as the cloth between two strips follows both.
const SIDE: float = 0.66
const QUICK: float = 26.0
const MOST: float = 1.25

var _chains: Array[PackedInt32Array] = []
var _ways: PackedVector3Array = PackedVector3Array()
## What each place already has of the leg at rest, which is not a fault.
var _rests: Array[PackedFloat32Array] = []
var _pushes: PackedVector2Array = PackedVector2Array()
var _hips: int = -1
var _legs: Array[PackedInt32Array] = []


func _ready() -> void:
	var skeleton: Skeleton3D = get_skeleton()
	_hips = skeleton.find_bone(&"hips")
	for leg: Array in LEGS:
		_legs.append(PackedInt32Array([skeleton.find_bone(leg[0]), skeleton.find_bone(leg[1])]))
	var from: PackedVector3Array = PackedVector3Array()
	var to: PackedVector3Array = PackedVector3Array()
	for leg: PackedInt32Array in _legs:
		from.append(skeleton.get_bone_global_rest(leg[0]).origin)
		to.append(skeleton.get_bone_global_rest(leg[1]).origin)
	for i: int in ANGLES.size():
		_chains.append(PackedInt32Array([skeleton.find_bone("skirt%d_0" % i), skeleton.find_bone("skirt%d_1" % i)]))
		var angle: float = deg_to_rad(ANGLES[i])
		_ways.append(Vector3(sin(angle), 0.0, -cos(angle)))
		var rests: PackedFloat32Array = PackedFloat32Array()
		for height: float in UPPER + LOWER:
			rests.append(_need(_place(i, height), _ways[i], from, to))
		_rests.append(rests)
	_pushes.resize(ANGLES.size())


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	var turn: Basis = (skeleton.get_bone_global_pose(_hips).basis * skeleton.get_bone_global_rest(_hips).basis.inverse()).orthonormalized()
	var from: PackedVector3Array = PackedVector3Array()
	var to: PackedVector3Array = PackedVector3Array()
	for leg: PackedInt32Array in _legs:
		from.append(skeleton.get_bone_global_pose(leg[0]).origin)
		to.append(skeleton.get_bone_global_pose(leg[1]).origin)
	var share: float = 1.0 - exp(-QUICK * delta)
	for i: int in _chains.size():
		var way: Vector3 = turn * _ways[i]
		var wanted: Vector2 = Vector2.ZERO
		wanted.x = _most(skeleton, i, 0, way, from, to)
		_pushes[i].x = lerpf(_pushes[i].x, wanted.x, share)
		_open(skeleton, i, 0, way, _pushes[i].x)
		wanted.y = _most(skeleton, i, 1, way, from, to)
		_pushes[i].y = lerpf(_pushes[i].y, wanted.y, share)
		_open(skeleton, i, 1, way, _pushes[i].y)


## How far the strip has to go out, as an angle of its bone.
func _most(skeleton: Skeleton3D, chain: int, part: int, way: Vector3, from: PackedVector3Array, to: PackedVector3Array) -> float:
	var bone: int = _chains[chain][part]
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	var moved: Transform3D = pose * skeleton.get_bone_global_rest(bone).affine_inverse()
	var heights: Array[float] = UPPER if part == 0 else LOWER
	var most: float = 0.0
	for i: int in heights.size():
		var at: Vector3 = moved * _place(chain, heights[i])
		var push: float = _need(at, way, from, to) - _rests[chain][i + part * UPPER.size()]
		if push > 0.0:
			most = maxf(most, atan2(push, maxf(at.distance_to(pose.origin), 0.08)))
	return minf(most, MOST)


func _open(skeleton: Skeleton3D, chain: int, part: int, way: Vector3, angle: float) -> void:
	if angle < 0.002:
		return
	var bone: int = _chains[chain][part]
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	var moved: Transform3D = pose * skeleton.get_bone_global_rest(bone).affine_inverse()
	var hang: Vector3 = (moved * _place(chain, LOWER[-1] if part == 1 else UPPER[-1]) - pose.origin).normalized()
	var axis: Vector3 = hang.cross(way)
	if axis.length_squared() < 0.0004:
		return
	angle = minf(angle, hang.angle_to(way))
	skeleton.set_bone_global_pose(bone, Transform3D(Basis(axis.normalized(), angle) * pose.basis, pose.origin))


## Where the cloth of a chain is at rest.
func _place(chain: int, height: float) -> Vector3:
	var share: float = (WAIST.y - height) / (WAIST.y - HEM.y)
	var half: Vector3 = WAIST.lerp(HEM, share)
	return Vector3(_ways[chain].x * half.x, height, MIDDLE + _ways[chain].z * half.z)


## How far along the way this place has to go to leave every leg.
func _need(at: Vector3, way: Vector3, from: PackedVector3Array, to: PackedVector3Array) -> float:
	var most: float = 0.0
	for i: int in from.size():
		var gap: Vector3 = at - Geometry3D.get_closest_point_to_segment(at, from[i], to[i])
		var ahead: float = gap.dot(way)
		var side: float = (gap - way * ahead).length() * SIDE
		var radius: float = LEGS[i][2]
		if side < radius:
			most = maxf(most, sqrt(radius * radius - side * side) - ahead)
	return most
