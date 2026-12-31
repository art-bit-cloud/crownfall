class_name DragonBody
extends SkeletonModifier3D
## What the clips cannot know: the tail, the neck and the points of the wings arrive late and swing past when the body turns or stops,
## each bone after the one before it, and the feet stay where they step, at the height of the ground under each one.

## A foot came down there.
signal stepped(where: Vector3)

## How fast each part comes back (radians in a second), how much of the swing it loses, and how far it goes from the clip.
const TAIL: Vector3 = Vector3(11.0, 0.38, deg_to_rad(20.0))
const NECK: Vector3 = Vector3(17.0, 0.55, deg_to_rad(7.0))
const POINTS: Vector3 = Vector3(20.0, 0.45, deg_to_rad(13.0))
const JUMP: float = 4.0
const LEG: Array[String] = ["hind_up_", "hind_low_", "hind_shank_", "hind_foot_"]
## Over this height the foot is in the air, in the clip.
const LIFTED: float = 0.05
## How far the body may go from a foot on the ground before the foot takes a step by itself.
const REACH: float = 0.42
const STEP_SECONDS: float = 0.30
const STEP_HIGH: float = 0.20
## A ground higher or lower than this is not for the foot.
const UNEVEN: float = 0.75
const DEEPEST: float = 0.5


class Link:
	var bone: int
	var long: float
	var feel: Vector3
	var tip: Vector3
	var speed: Vector3
	var goal: Vector3
	var is_new: bool = true


class Foot:
	var bones: PackedInt32Array
	var rest_height: float
	var is_down: bool = false
	## Where it is, in the world, and how far it still is from the clip after it left the ground.
	var at: Vector3
	var left: Vector3
	var step: float = -1.0
	var from: Vector3
	var now: Vector3


## The dragon says when it stands on its feet.
var is_standing: bool = false
var feet: Array[Foot] = []

var _links: Array[Link] = []
var _hips: int = -1
var _share: float = 0.0
var _drop: float = 0.0
var _dragon: Dragon


func _init(dragon: Dragon) -> void:
	_dragon = dragon


func _ready() -> void:
	var skeleton: Skeleton3D = get_skeleton()
	_hips = skeleton.find_bone(&"hips")
	for bone: String in ["neck", "neck2", "neck3"]:
		_link(skeleton, bone, NECK)
	for i: int in 5:
		_link(skeleton, "tail_%d" % i, TAIL)
	for side: String in ["r", "l"]:
		for i: int in 5:
			_link(skeleton, "point_%d_%s" % [i, side], POINTS)
		var foot: Foot = Foot.new()
		for part: String in LEG:
			foot.bones.append(skeleton.find_bone(part + side))
		foot.rest_height = skeleton.get_bone_global_rest(foot.bones[3]).origin.y
		feet.append(foot)


func _link(skeleton: Skeleton3D, bone: String, feel: Vector3) -> void:
	var link: Link = Link.new()
	link.bone = skeleton.find_bone(bone)
	link.long = 0.9
	link.feel = feel
	_links.append(link)


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	var passed: float = 0.0 if HitStop.is_active() else minf(delta, 0.05)
	_stand(skeleton, passed)
	for link: Link in _links:
		_swing(skeleton, link, passed)


# ---- what follows behind

func _swing(skeleton: Skeleton3D, link: Link, delta: float) -> void:
	var place: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(link.bone)
	var way: Vector3 = place.basis.y.normalized()
	var goal: Vector3 = place.origin + way * link.long
	if link.is_new or goal.distance_to(link.goal) > JUMP:
		link.is_new = false
		link.tip = goal
		link.goal = goal
		link.speed = Vector3.ZERO
	if delta > 0.0:
		var goal_speed: Vector3 = (goal - link.goal) / delta
		var steps: int = ceili(delta * 120.0)
		var part: float = delta / steps
		for i: int in steps:
			var here: Vector3 = link.goal.lerp(goal, float(i + 1) / steps)
			link.speed += ((here - link.tip) * link.feel.x * link.feel.x + (goal_speed - link.speed) * 2.0 * link.feel.y * link.feel.x) * part
			link.tip += link.speed * part
	else:
		link.tip += goal - link.goal
	link.goal = goal
	var late: Vector3 = (link.tip - place.origin).normalized()
	var angle: float = way.angle_to(late)
	if angle < 0.0005:
		return
	# near the limit it gives less and less, and never stops at a wall
	var kept: float = link.feel.z * tanh(angle / link.feel.z)
	_turn(skeleton, link.bone, Quaternion(way.cross(late).normalized(), kept))


## Turns a bone, with all that hangs from it. turn: in the world.
func _turn(skeleton: Skeleton3D, bone: int, turn: Quaternion) -> void:
	var whole: Basis = skeleton.global_basis.orthonormalized()
	_set_basis(skeleton, bone, whole.inverse() * Basis(turn) * whole * skeleton.get_bone_global_pose(bone).basis.orthonormalized())


func _set_basis(skeleton: Skeleton3D, bone: int, goal: Basis) -> void:
	var parent: Basis = skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone)).basis.orthonormalized()
	skeleton.set_bone_pose_rotation(bone, (parent.inverse() * goal).orthonormalized().get_rotation_quaternion())


# ---- the feet

func _stand(skeleton: Skeleton3D, delta: float) -> void:
	_share = move_toward(_share, 1.0 if is_standing else 0.0, delta * (9.0 if is_standing else 6.0))
	if _share <= 0.0:
		_drop = 0.0
		for foot: Foot in feet:
			foot.is_down = false
			foot.left = Vector3.ZERO
			foot.step = -1.0
		return
	var whole: Transform3D = skeleton.global_transform
	var plane: float = _dragon.global_position.y
	var goals: Array[Vector3] = []
	var lowest: float = 0.0
	for i: int in feet.size():
		var foot: Foot = feet[i]
		var clip: Vector3 = whole * skeleton.get_bone_global_pose(foot.bones[3]).origin
		var lift: float = maxf(clip.y - plane - foot.rest_height, 0.0)
		var flat: Vector3 = _place_foot(foot, feet[1 - i], clip, lift, delta)
		if foot.step >= 0.0:
			lift = maxf(lift, sin(foot.step * PI) * STEP_HIGH)
		var ground: float = _dragon.floor_under(Vector3(flat.x, plane, flat.z)).y
		if absf(ground - plane) > UNEVEN:
			ground = plane
		var goal: Vector3 = Vector3(flat.x, ground + foot.rest_height + lift, flat.z)
		goals.append(goal)
		if foot.is_down:
			lowest = minf(lowest, _too_high(skeleton, foot, goal))
	# the body goes down at once until the lower foot arrives, and comes up slowly
	_drop = lerpf(_drop, maxf(lowest, -DEEPEST), 1.0 - exp(-(40.0 if lowest < _drop else 7.0) * delta))
	var hips: Vector3 = skeleton.get_bone_global_pose(_hips).origin + whole.basis.inverse() * Vector3(0.0, _drop * _share, 0.0)
	skeleton.set_bone_pose_position(_hips, skeleton.get_bone_global_pose(skeleton.get_bone_parent(_hips)).affine_inverse() * hips)
	for i: int in feet.size():
		_reach(skeleton, feet[i], goals[i])


## How much the hip has to go down for the leg to arrive there, below zero.
func _too_high(skeleton: Skeleton3D, foot: Foot, goal: Vector3) -> float:
	var whole: Transform3D = skeleton.global_transform
	var up: Vector3 = whole * skeleton.get_bone_global_pose(foot.bones[0]).origin
	var low: Vector3 = whole * skeleton.get_bone_global_pose(foot.bones[1]).origin
	var shank: Vector3 = whole * skeleton.get_bone_global_pose(foot.bones[2]).origin
	var hock: Vector3 = goal - (whole * skeleton.get_bone_global_pose(foot.bones[3]).origin - shank)
	var long: float = (up.distance_to(low) + low.distance_to(shank)) * 0.99
	var aside: float = minf(Vector2(hock.x - up.x, hock.z - up.z).length(), long * 0.95)
	return minf(hock.y + sqrt(long * long - aside * aside) - up.y, 0.0)


## Where the foot is over the ground. On it, it does not move, whatever the body does.
func _place_foot(foot: Foot, other: Foot, clip: Vector3, lift: float, delta: float) -> Vector3:
	if foot.step >= 0.0:
		foot.step += delta / STEP_SECONDS
		foot.at = foot.from.lerp(clip, smoothstep(0.0, 1.0, minf(foot.step, 1.0)))
		if foot.step >= 1.0:
			foot.step = -1.0
			foot.is_down = lift < LIFTED
			foot.left = Vector3.ZERO
			stepped.emit(Vector3(foot.at.x, _dragon.global_position.y, foot.at.z))
		return foot.at
	if lift >= LIFTED:
		if foot.is_down:
			foot.is_down = false
			foot.left = foot.at - clip
		foot.left *= exp(-9.0 * delta)
		foot.at = clip + foot.left
		return foot.at
	if not foot.is_down:
		foot.is_down = true
		foot.at = clip + foot.left
		if _share >= 1.0:
			stepped.emit(Vector3(foot.at.x, _dragon.global_position.y, foot.at.z))
	elif Vector2(foot.at.x - clip.x, foot.at.z - clip.z).length() > REACH and other.step < 0.0 and other.is_down:
		foot.from = foot.at
		foot.step = 0.0
	return foot.at


## The hip and the knee turn until the foot is there. The shank and the foot keep the turn they have in the clip.
func _reach(skeleton: Skeleton3D, foot: Foot, goal_in_world: Vector3) -> void:
	var up: Transform3D = skeleton.get_bone_global_pose(foot.bones[0])
	var low: Transform3D = skeleton.get_bone_global_pose(foot.bones[1])
	var shank: Transform3D = skeleton.get_bone_global_pose(foot.bones[2])
	var end: Transform3D = skeleton.get_bone_global_pose(foot.bones[3])
	var ankle: Vector3 = end.origin.lerp(skeleton.global_transform.affine_inverse() * goal_in_world, _share)
	var hock: Vector3 = ankle - (end.origin - shank.origin)
	var first: float = up.origin.distance_to(low.origin)
	var second: float = low.origin.distance_to(shank.origin)
	var way: Vector3 = hock - up.origin
	var far: float = clampf(way.length(), absf(first - second) * 1.02, (first + second) * 0.998)
	way = way.normalized()
	var side: Vector3 = low.origin - up.origin
	side = (side - way * side.dot(way)).normalized()
	var along: float = (first * first - second * second + far * far) / (2.0 * far)
	var knee: Vector3 = up.origin + way * along + side * sqrt(maxf(first * first - along * along, 0.0))
	hock = up.origin + way * far
	_set_basis(skeleton, foot.bones[0], Basis(Quaternion((low.origin - up.origin).normalized(), (knee - up.origin).normalized())) * up.basis.orthonormalized())
	_set_basis(skeleton, foot.bones[1], Basis(Quaternion((shank.origin - low.origin).normalized(), (hock - knee).normalized())) * low.basis.orthonormalized())
	_set_basis(skeleton, foot.bones[2], shank.basis.orthonormalized())
	_set_basis(skeleton, foot.bones[3], end.basis.orthonormalized())
	foot.now = skeleton.global_transform * skeleton.get_bone_global_pose(foot.bones[3]).origin
