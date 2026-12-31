class_name TurnLead
extends SkeletonModifier3D
## Nobody turns in one piece. The head looks at once to where the body will go, the chest goes after it with the arms and the weapon,
## and the hips and the feet come last. When the feet arrive, what went ahead settles back with a small sway.

## Share of the turn that is left which each part takes ahead of the hips, and the most it takes.
const CHEST: float = 0.36
const CHEST_LIMIT: float = deg_to_rad(24.0)
const HEAD: float = 0.40
const HEAD_LIMIT: float = deg_to_rad(34.0)
## How fast each one follows (radians per second of the spring), and how much of the sway is taken from it. 1 has no sway.
const CHEST_PULL: float = 13.0
const HEAD_PULL: float = 19.0
const CALM: float = 0.72
## What the head and the chest take of a look, their limits, and how fast they go: slowly, without sway.
const LOOK_HEAD: float = 0.72
const LOOK_HEAD_LIMIT: float = deg_to_rad(48.0)
const LOOK_CHEST: float = 0.16
const LOOK_CHEST_LIMIT: float = deg_to_rad(12.0)
const LOOK_PULL: float = 7.0

## What the hips still have to turn, in radians. Set in each tick; zero when nothing leads.
var left: float = 0.0

## Who stands looks at something without moving the feet: how far it is from ahead, in radians.
var look: float = 0.0

var _chest: Vector2 = Vector2.ZERO
var _head: Vector2 = Vector2.ZERO
var _look_chest: Vector2 = Vector2.ZERO
var _look_head: Vector2 = Vector2.ZERO


## The body fell or changed: the next turn starts from zero.
func let_go() -> void:
	left = 0.0
	_chest = Vector2.ZERO
	_head = Vector2.ZERO
	look = 0.0
	_look_chest = Vector2.ZERO
	_look_head = Vector2.ZERO


## A weight on a spring. x is where it is and y how fast it goes.
static func spring(now: Vector2, goal: float, pull: float, calm: float, delta: float) -> Vector2:
	var speed: float = now.y + ((goal - now.x) * pull * pull - 2.0 * calm * pull * now.y) * delta
	return Vector2(now.x + speed * delta, speed)


func _physics_process(delta: float) -> void:
	if HitStop.is_active():
		return
	_chest = spring(_chest, clampf(left * CHEST, -CHEST_LIMIT, CHEST_LIMIT), CHEST_PULL, CALM, delta)
	_head = spring(_head, clampf(left * HEAD, -HEAD_LIMIT, HEAD_LIMIT), HEAD_PULL, CALM, delta)
	_look_chest = spring(_look_chest, clampf(look * LOOK_CHEST, -LOOK_CHEST_LIMIT, LOOK_CHEST_LIMIT), LOOK_PULL, 1.0, delta)
	_look_head = spring(_look_head, clampf(look * LOOK_HEAD, -LOOK_HEAD_LIMIT, LOOK_HEAD_LIMIT), LOOK_PULL, 1.0, delta)


func _process_modification_with_delta(_delta: float) -> void:
	var chest: float = _chest.x + _look_chest.x
	var head: float = _head.x + _look_head.x
	if absf(chest) + absf(head) < 0.002:
		return
	var skeleton: Skeleton3D = get_skeleton()
	_turn(skeleton, skeleton.find_bone(&"spine"), chest)
	_turn(skeleton, skeleton.find_bone(&"head"), head)


func _turn(skeleton: Skeleton3D, bone: int, radians: float) -> void:
	if bone < 0:
		return
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	skeleton.set_bone_global_pose(bone, Transform3D(Basis(Vector3.UP, radians) * pose.basis, pose.origin))
