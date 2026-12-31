class_name FootPlant
extends SkeletonModifier3D
## The clips are made on a flat floor. Here each foot looks for the ground that is really under it: the hips go down to the lower foot,
## the knee of the higher one folds, and the sole lies on the slope. It works over whatever clip is playing and changes no rule:
## the body of the physics stays where it was.

const SIDES: Array[String] = ["l", "r"]
## Only the world is a floor, never an enemy.
const WORLD: int = 1
## How far from the height of the body a foot looks for the ground, and how far it goes after it (metres).
const LOOK: float = 0.7
const FARTHEST: float = 0.34
## Steeper than this is a wall: the foot stays as the clip has it.
const FLATTEST: float = 0.62
## How fast the foot gets over a ledge, and how fast the hips and the whole effect follow (per second). On a slope the foot does not wait.
const FOLLOW: float = 20.0
const HIPS_FOLLOW: float = 13.0
const FADE: float = 9.0
## A foot this high in the clip is in the air, and its sole forgets the slope.
const LIFTED: float = 0.22
## A leg is never pulled fully straight.
const REACH: float = 0.995
## With soften() it gets straight little by little, or the knee would snap (metres before its whole length).
const SOFT: float = 0.06
const EASY: float = 0.96

## Set in each tick by who owns the body: false in the air, in a roll and on the floor.
var is_planted: bool = true

var _share: float = 0.0
var _hips: int = -1
var _bones: Array[Vector3i] = []
var _rest: PackedFloat32Array = [0.0, 0.0]
## Where the clip has each foot, in the space of the skeleton.
var _feet: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO]
## The ground that was found under each foot: a place of it, and what the foot still has to go to be there after a ledge.
var _found: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO]
var _has_ground: Array[bool] = [false, false]
var _late: PackedFloat32Array = [0.0, 0.0]
var _normals: PackedVector3Array = [Vector3.UP, Vector3.UP]
var _gaps: PackedFloat32Array = [0.0, 0.0]
var _slopes: PackedVector3Array = [Vector3.UP, Vector3.UP]
var _drop: float = 0.0
var _query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()


## The legs of our own skeleton. Without them nothing happens.
static func fits(skeleton: Skeleton3D) -> bool:
	for side: String in SIDES:
		for part: String in ["leg_", "shin_", "foot_"]:
			if skeleton.find_bone(part + side) < 0:
				return false
	return skeleton.find_bone(&"hips") >= 0


## How far the ground is from where the clip expects it, for each foot. For the tests and the tools.
func gaps() -> PackedFloat32Array:
	return _gaps


## Right after the body is put in another place, so that the legs do not travel there.
func let_go() -> void:
	_share = 0.0
	_drop = 0.0
	_gaps.fill(0.0)
	_has_ground.fill(false)
	_late.fill(0.0)
	_slopes.fill(Vector3.UP)
	_normals.fill(Vector3.UP)


func _physics_process(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null or not is_planted or _bones.is_empty() or not skeleton.is_inside_tree():
		return
	var space: PhysicsDirectSpaceState3D = skeleton.get_world_3d().direct_space_state
	var base: float = skeleton.global_position.y
	_query.collision_mask = WORLD
	for i: int in 2:
		var foot: Vector3 = skeleton.global_transform * _feet[i]
		_query.from = Vector3(foot.x, base + LOOK, foot.z)
		_query.to = Vector3(foot.x, base - LOOK, foot.z)
		var found: Dictionary = space.intersect_ray(_query)
		var had: bool = _has_ground[i]
		var before: float = _ground_at(i, foot, base)
		_has_ground[i] = not found.is_empty() and (found.normal as Vector3).y >= FLATTEST
		_normals[i] = found.normal if _has_ground[i] else Vector3.UP
		_found[i] = found.position if _has_ground[i] else Vector3.ZERO
		if _share > 0.0 and (had or _has_ground[i]):
			_late[i] = clampf(_late[i] + before - _ground_at(i, foot, base), -FARTHEST, FARTHEST)


## Height of the ground under a place, from the base of the body. The plane that was found goes on under the foot.
func _ground_at(i: int, place: Vector3, base: float) -> float:
	if not _has_ground[i]:
		return 0.0
	var way: Vector3 = place - _found[i]
	return clampf(_found[i].y - (_normals[i].x * way.x + _normals[i].z * way.z) / _normals[i].y - base, -FARTHEST, FARTHEST)


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if _bones.is_empty():
		if not fits(skeleton):
			return
		_hips = skeleton.find_bone(&"hips")
		for i: int in 2:
			_bones.append(Vector3i(skeleton.find_bone("leg_" + SIDES[i]), skeleton.find_bone("shin_" + SIDES[i]), skeleton.find_bone("foot_" + SIDES[i])))
			_rest[i] = skeleton.get_bone_global_rest(_bones[i].z).origin.y
	for i: int in 2:
		_feet[i] = skeleton.get_bone_global_pose(_bones[i].z).origin
	# A blow stops the time of the picture too: what was found stays.
	if delta > 0.0 and not HitStop.is_active():
		_share = move_toward(_share, 1.0 if is_planted else 0.0, FADE * delta)
		for i: int in 2:
			_late[i] *= exp(-FOLLOW * delta)
			# Up a ledge it only waits as much as the step is high, or it would go through the edge.
			_late[i] = maxf(_late[i], -maxf(_feet[i].y - _rest[i], 0.0))
			_gaps[i] = _ground_at(i, skeleton.global_transform * _feet[i], skeleton.global_position.y) + _late[i]
			_slopes[i] = _slopes[i].lerp(_normals[i], 1.0 - exp(-FOLLOW * delta)).normalized()
		_drop = lerpf(_drop, minf(_gaps[0], _gaps[1]), 1.0 - exp(-HIPS_FOLLOW * delta))
	if _share <= 0.0 or (absf(_gaps[0]) + absf(_gaps[1]) + absf(_drop) < 0.002 and _slopes[0].y + _slopes[1].y > 1.9999):
		return
	var into: Basis = skeleton.global_basis.inverse()
	var up: Vector3 = into * Vector3.UP
	var soles: Array[Basis] = [skeleton.get_bone_global_pose(_bones[0].z).basis, skeleton.get_bone_global_pose(_bones[1].z).basis]
	var place: Transform3D = skeleton.get_bone_global_pose(_hips)
	place.origin += up * _drop * _share
	skeleton.set_bone_global_pose(_hips, place)
	for i: int in 2:
		reach(skeleton, _hips, _bones[i], _feet[i] + up * _gaps[i] * _share)
		var low: float = 1.0 - smoothstep(0.03, LIFTED, _feet[i].y - _rest[i])
		var tilt: Quaternion = Quaternion.IDENTITY.slerp(Quaternion(up.normalized(), (into * _slopes[i]).normalized()), low * _share)
		var foot: Transform3D = skeleton.get_bone_global_pose(_bones[i].z)
		foot.basis = Basis(tilt) * soles[i]
		skeleton.set_bone_global_pose(_bones[i].z, foot)


## The knee folds in the plane that the clip gave it, then the whole leg turns until the foot is there.
static func reach(skeleton: Skeleton3D, hips: int, leg: Vector3i, goal: Vector3) -> void:
	var thigh: Transform3D = skeleton.get_bone_global_pose(leg.x)
	var shin: Transform3D = skeleton.get_bone_global_pose(leg.y)
	var above: Vector3 = shin.origin - thigh.origin
	var below: Vector3 = skeleton.get_bone_global_pose(leg.z).origin - shin.origin
	var a: float = above.length()
	var b: float = below.length()
	var far: float = clampf((goal - thigh.origin).length(), absf(a - b) + 0.01, (a + b) * REACH)
	var axis: Vector3 = above.cross(below)
	# A straight leg does not say where the knee points: ahead.
	axis = axis.normalized() if axis.length() > 0.004 else -skeleton.get_bone_global_pose(hips).basis.x.normalized()
	var is_folded: float = above.signed_angle_to(below, axis)
	var folds: float = PI - acos(clampf((a * a + b * b - far * far) / (2.0 * a * b), -1.0, 1.0))
	shin.basis = Basis(axis, folds - is_folded) * shin.basis
	skeleton.set_bone_global_pose(leg.y, shin)
	var now: Vector3 = skeleton.get_bone_global_pose(leg.z).origin - thigh.origin
	thigh.basis = Basis(Quaternion(now.normalized(), (goal - thigh.origin).normalized())) * thigh.basis
	skeleton.set_bone_global_pose(leg.x, thigh)


static func whole(skeleton: Skeleton3D, leg: Vector3i) -> float:
	var knee: Vector3 = skeleton.get_bone_global_pose(leg.y).origin
	return (knee - skeleton.get_bone_global_pose(leg.x).origin).length() + (skeleton.get_bone_global_pose(leg.z).origin - knee).length()


## How much the hips have to go down for the leg to get there.
static func too_far(skeleton: Skeleton3D, leg: Vector3i, goal: Vector3, up: Vector3) -> float:
	var most: float = whole(skeleton, leg) * EASY
	var way: Vector3 = skeleton.get_bone_global_pose(leg.x).origin - goal
	var high: float = way.dot(up)
	var aside: float = (way - up * high).length()
	return maxf(high - sqrt(maxf(most * most - aside * aside, 0.0)), 0.0)


## The goal, a little nearer when the leg would be almost straight.
static func soften(skeleton: Skeleton3D, leg: Vector3i, goal: Vector3, share: float) -> Vector3:
	var top: Vector3 = skeleton.get_bone_global_pose(leg.x).origin
	var most: float = whole(skeleton, leg)
	var far: float = (goal - top).length()
	var over: float = far - (most - SOFT)
	if over <= 0.0:
		return goal
	return top + (goal - top) * lerpf(1.0, (most - SOFT * exp(-over / SOFT)) / far, share)
