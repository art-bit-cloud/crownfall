class_name DrinkPose
extends SkeletonModifier3D
## Drinks a potion over whatever the body is doing: the left arm brings the bottle to the mouth, the head goes back and the empty glass is
## thrown away. The legs and the right hand go on with their clip. It has no say in the rules: a blow or a dodge cuts it.

signal gulped
## The empty bottle leaves the hand. from: where it is, in the world.
signal thrown(from: Transform3D, way: Vector3)
## The left hand takes the bottle, or is free again for the weapon it had.
signal hand_taken(is_taken: bool)

const TAKE: DrinkTake = preload("res://data/drink_take.tres")
## Tick of ours, frame of the take.
const BEATS: Array[Vector2] = [Vector2(0, 4), Vector2(7, 34), Vector2(14, 78), Vector2(20, 110), Vector2(43, 176), Vector2(49, 204), Vector2(60, 234)]
const TICKS: float = 60.0
const ENTER: float = 8.0
const LEAVE: float = 10.0
const CUT: float = 5.0
const SHOWN: float = 4.0
const LIPS: float = 17.0
## The life enters when he has had most of it.
const GULP: float = 31.0
const EMPTY: float = 42.0
const THROW: float = 49.0
## From the joint of the hand to the middle of the fist.
const PALM: float = 0.085
## From the middle of the fist to the lips.
const NECK: float = 0.165
## From the joint of the head to the lips.
const MOUTH: Vector3 = Vector3(0.0, 0.085, -0.135)

var _at: float = -1.0
var _cut: float = 1.0
var _is_cut: bool = false
var _bottle: PotionBottle
var _has_hand: bool = false


func is_drinking() -> bool:
	return _at >= 0.0 and not _is_cut


func start(color: Color = PotionBottle.RED) -> void:
	_at = 0.0
	_cut = 1.0
	_is_cut = false
	if _bottle == null:
		_bottle = PotionBottle.new()
		_bottle.top_level = true
		add_child(_bottle)
	_bottle.visible = false
	_bottle.paint(color)
	_bottle.fill(1.0)
	active = true


## Something more urgent came: the bottle falls and the arm goes back to its clip.
func stop() -> void:
	if not is_drinking():
		return
	_is_cut = true
	_take_hand(false)
	if _at < GULP:
		gulped.emit()
	_let_go_of_it()


func _take_hand(is_taken: bool) -> void:
	if _has_hand != is_taken:
		_has_hand = is_taken
		hand_taken.emit(is_taken)


func _let_go_of_it() -> void:
	if _bottle != null and _bottle.visible:
		_bottle.visible = false
		var chest: Basis = get_skeleton().global_basis.orthonormalized()
		thrown.emit(_bottle.global_transform, (chest * Vector3(-1.0, 0.35, 0.25)).normalized())


func _process_modification_with_delta(delta: float) -> void:
	if _at < 0.0:
		return
	if not HitStop.is_active():
		var before: float = _at
		_at += delta * 60.0
		if _is_cut:
			_cut -= delta * 60.0 / CUT
		elif before < GULP and _at >= GULP:
			gulped.emit()
	if not _is_cut:
		_take_hand(_at >= SHOWN - 2.0 and _at < TICKS - 4.0)
	if _at >= TICKS or _cut <= 0.0:
		_at = -1.0
		active = false
		return
	var share: float = smoothstep(0.0, ENTER, _at) * (1.0 - smoothstep(TICKS - LEAVE, TICKS, _at)) * _cut
	_bend(_frame(), share)
	if _is_cut:
		return
	if _at >= THROW:
		_let_go_of_it()
	elif _at >= SHOWN:
		_seat_bottle()


func _frame() -> float:
	for i: int in range(1, BEATS.size()):
		if _at <= BEATS[i].x:
			return remap(_at, BEATS[i - 1].x, BEATS[i].x, BEATS[i - 1].y, BEATS[i].y)
	return BEATS[-1].y


func _turned(skeleton: Skeleton3D, bone: int) -> Basis:
	return (skeleton.get_bone_global_pose(bone).basis * skeleton.get_bone_global_rest(bone).basis.inverse()).orthonormalized()


## goal: the turn from the rest pose, in the space of the skeleton.
func _set_turn(skeleton: Skeleton3D, bone: int, goal: Basis, share: float) -> void:
	var parent: Basis = skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone)).basis.orthonormalized()
	var local: Quaternion = (parent.inverse() * goal * skeleton.get_bone_global_rest(bone).basis.orthonormalized()).get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(local, share))


func _opened(skeleton: Skeleton3D, bone: int, end: int, theirs: Vector3) -> Basis:
	var ours: Vector3 = (skeleton.get_bone_global_rest(end).origin - skeleton.get_bone_global_rest(bone).origin).normalized()
	return Basis(Quaternion(ours, theirs))


func _bend(frame: float, share: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	var spine: int = skeleton.find_bone(&"spine")
	var head: int = skeleton.find_bone(&"head")
	var arm: int = skeleton.find_bone(&"arm_l")
	var fore: int = skeleton.find_bone(&"fore_l")
	var hand: int = skeleton.find_bone(&"hand_l")
	_set_turn(skeleton, spine, _turned(skeleton, spine) * Basis(TAKE.turn(3, frame)), share * 0.7)
	var chest: Basis = _turned(skeleton, spine)
	_set_turn(skeleton, head, chest * Basis(TAKE.turn(2, frame)), share)
	_set_turn(skeleton, arm, chest * Basis(TAKE.turn(0, frame)) * _opened(skeleton, arm, fore, TAKE.arm_way), share)
	var bent: Basis = chest * Basis(TAKE.turn(1, frame)) * _opened(skeleton, fore, hand, TAKE.fore_way)
	_set_turn(skeleton, fore, bent, share)
	_set_turn(skeleton, hand, _turned(skeleton, fore), share)
	# Each body has its own arms: the last bit brings the neck of the bottle to these lips.
	var near: float = share * smoothstep(13.0, 19.0, _at) * (1.0 - smoothstep(EMPTY, THROW, _at))
	if near > 0.0:
		for i: int in 4:
			var lips: Vector3 = _lips(skeleton)
			var palm: Vector3 = _palm(skeleton)
			var goal: Vector3 = lips + (palm - lips).normalized() * NECK
			for bone: int in [fore, arm]:
				var from: Vector3 = skeleton.get_bone_global_pose(bone).origin
				var turn: Quaternion = Quaternion((_palm(skeleton) - from).normalized(), (goal - from).normalized())
				_set_turn(skeleton, bone, Basis(turn) * _turned(skeleton, bone), near)


func _palm(skeleton: Skeleton3D) -> Vector3:
	var hand: Vector3 = skeleton.get_bone_global_pose(skeleton.find_bone(&"hand_l")).origin
	return hand + (hand - skeleton.get_bone_global_pose(skeleton.find_bone(&"fore_l")).origin).normalized() * PALM


func _lips(skeleton: Skeleton3D) -> Vector3:
	var head: int = skeleton.find_bone(&"head")
	return skeleton.get_bone_global_pose(head).origin + _turned(skeleton, head) * MOUTH


func _seat_bottle() -> void:
	var skeleton: Skeleton3D = get_skeleton()
	var palm: Vector3 = _palm(skeleton)
	var to_lips: Vector3 = _lips(skeleton) - palm
	var up: Vector3 = (_turned(skeleton, skeleton.find_bone(&"spine")) * Vector3.UP).slerp(to_lips.normalized(), 1.0 - smoothstep(NECK + 0.04, NECK + 0.28, to_lips.length())).normalized()
	var side: Vector3 = up.cross(Vector3.FORWARD if absf(up.z) < 0.8 else Vector3.RIGHT).normalized()
	var grown: float = smoothstep(SHOWN - 1.0, SHOWN + 3.0, _at)
	_bottle.visible = true
	_bottle.global_transform = skeleton.global_transform * Transform3D(Basis(side, up, side.cross(up)).scaled(Vector3.ONE * lerpf(0.4, 0.86, grown)), palm)
	_bottle.fill(1.0 - smoothstep(LIPS, EMPTY, _at))
