class_name HitReactionController
extends SkeletonModifier3D
## Moves the skeleton over whatever clip is playing: the struck part gives in to a blow, and a body that was on the floor
## goes from the pose of the physics to the clip without a jump.

const STIFFNESS: float = 230.0
const DAMPING: float = 19.0
const WIDEST: float = 0.65
## Share of the blow that goes on to the parts above.
const PASSES_ON: float = 0.5

## bone: turn, as axis times angle in the space of the skeleton
var _turns: Dictionary[int, Vector3] = {}
var _speeds: Dictionary[int, Vector3] = {}
var _from: Dictionary[int, Transform3D] = {}
var _ticks: int = 0
var _length: int = 1


func _init() -> void:
	active = false


## direction in the world, strength from 0 to 1.
func flinch(bone: StringName, direction: Vector3, strength: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	var index: int = skeleton.find_bone(bone)
	var way: Vector3 = (skeleton.global_basis.inverse() * direction).normalized()
	var share: float = strength * GameFeel.now().flinch_scale * 15.0
	var middle: Vector3 = skeleton.get_bone_global_pose(index).origin
	while index >= 0 and share > 0.3 and skeleton.get_bone_name(index) != &"root":
		var pose: Transform3D = skeleton.get_bone_global_pose(index)
		# A limb turns around its own joint, so the arm of the blow is the bone itself.
		var arm: Vector3 = middle - pose.origin if middle.distance_to(pose.origin) > 0.05 else pose.basis.y * (-1.0 if String(bone).contains("_") else 1.0)
		_speeds[index] = (_speeds.get(index, Vector3.ZERO) as Vector3 + arm.normalized().cross(way) * share).limit_length(16.0)
		if not _turns.has(index):
			_turns[index] = Vector3.ZERO
		share *= PASSES_ON
		index = skeleton.get_bone_parent(index)
	active = true


## pose: local pose of the parts, already seen from where the skeleton is now.
func recover(pose: Dictionary[int, Transform3D], ticks: int) -> void:
	_from = pose
	_ticks = ticks
	_length = maxi(ticks, 1)
	_turns.clear()
	_speeds.clear()
	active = true


func _physics_process(delta: float) -> void:
	if not active or HitStop.is_active():
		return
	_ticks = maxi(_ticks - 1, 0)
	if _ticks == 0:
		_from.clear()
	for index: int in _turns.keys():
		_speeds[index] += (-_turns[index] * STIFFNESS - _speeds[index] * DAMPING) * delta
		_turns[index] = (_turns[index] + _speeds[index] * delta).limit_length(WIDEST)
		if _turns[index].length() < 0.003 and _speeds[index].length() < 0.03:
			_turns.erase(index)
			_speeds.erase(index)
	active = not _turns.is_empty() or _ticks > 0


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if _ticks > 0:
		var share: float = smoothstep(0.0, 1.0, float(_ticks) / _length)
		for index: int in _from:
			skeleton.set_bone_pose_rotation(index, skeleton.get_bone_pose_rotation(index).slerp(_from[index].basis.get_rotation_quaternion(), share))
			skeleton.set_bone_pose_position(index, skeleton.get_bone_pose_position(index).lerp(_from[index].origin, share))
	for index: int in _turns:
		var turn: Vector3 = _turns[index]
		if turn.length() < 0.001:
			continue
		var parent: int = skeleton.get_bone_parent(index)
		var base: Quaternion = skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
		skeleton.set_bone_pose_rotation(index, base.inverse() * Quaternion(turn.normalized(), turn.length()) * base * skeleton.get_bone_pose_rotation(index))
