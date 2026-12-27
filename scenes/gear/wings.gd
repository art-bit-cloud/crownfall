class_name Wings
extends Node3D
## Moves the bones of a pair of wings: they breathe, drag behind the movement and close in a roll.
## The points follow the base late, so the whole wing bends as one thing.

const STIFFNESS: float = 90.0
const DAMPING: float = 11.0
const TIP_STIFFNESS: float = 42.0
const TIP_DAMPING: float = 7.0
## Size while the hero rolls: nothing crosses the ground.
const FOLDED: float = 0.22

## How far each wing is swept back when nothing moves: the shoulders and the hair stay free.
const SWEEP: float = 0.62

## Turn that the right wing adds, back and up, while the weapon lies on that shoulder.
const ASIDE: Vector2 = Vector2(0.8, 0.0)

## Set by the body in each frame.
var is_folded: bool = false
var is_busy: bool = false
var is_shouldered: bool = false

var _skeleton: Skeleton3D
var _bones: Dictionary[StringName, int] = {}
var _time: float = 0.0
var _size: float = 1.0
var _before: Vector3
var _speed: Vector3
## Back and up, for the base and for the points.
var _angle: Vector2 = Vector2(SWEEP, 0.0)
var _pace: Vector2
var _tip: Vector2 = Vector2(SWEEP, 0.0)
var _tip_pace: Vector2
var _aside: float = 0.0


func setup(model: Node3D) -> void:
	add_child(model)
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for bone: StringName in [&"wing_r", &"wing_l", &"high_r", &"high_l", &"low_r", &"low_l"]:
		_bones[bone] = _skeleton.find_bone(bone)


func _ready() -> void:
	_before = global_position


func _process(delta: float) -> void:
	var step: float = minf(delta, 0.05)
	if step <= 0.0:
		return
	_time += step
	var moved: Vector3 = (global_position - _before) / step
	_before = global_position
	# A teleport is not a gust of wind.
	if moved.length() < 25.0:
		_speed = _speed.lerp(moved, 1.0 - exp(-9.0 * step))
	var local: Vector3 = global_basis.orthonormalized().inverse() * _speed
	var run: float = clampf(-local.z / 6.0, -0.4, 1.2)
	var breath: float = sin(_time * 1.7)
	var goal: Vector2 = Vector2(SWEEP + 0.05 * breath + 0.2 * maxf(run, 0.0), 0.03 + 0.045 * sin(_time * 1.7 - 0.6) - 0.012 * local.y)
	if absf(run) > 0.3:
		goal += Vector2(0.05, 0.05) * sin(_time * 9.0)
	if is_busy:
		goal.x = maxf(goal.x, 0.72)
	if is_folded:
		goal = Vector2(1.25, -0.1)
	_pace += ((goal - _angle) * STIFFNESS - _pace * DAMPING) * step
	_angle += _pace * step
	_tip_pace += ((_angle - _tip) * TIP_STIFFNESS - _tip_pace * TIP_DAMPING) * step
	_tip += _tip_pace * step
	var late: Vector2 = (_tip - _angle).clampf(-0.5, 0.5)
	_size = lerpf(_size, FOLDED if is_folded else 1.0, 1.0 - exp((-26.0 if is_folded else -9.0) * step))
	scale = Vector3.ONE * _size
	# Small as they are in the roll, they lie on the back.
	position.z = -0.06 * (1.0 - _size)
	_aside = lerpf(_aside, 1.0 if is_shouldered else 0.0, 1.0 - exp(-14.0 * step))
	for side: StringName in [&"r", &"l"]:
		var sign: float = 1.0 if side == &"r" else -1.0
		var base: Vector2 = _angle + (ASIDE * _aside if side == &"r" else Vector2.ZERO)
		_turn("wing_" + side, base.x * sign, base.y * sign)
		_turn("high_" + side, (late.x * 0.9 + 0.04 * breath) * sign, late.y * 0.8 * sign)
		_turn("low_" + side, (late.x * 1.2 + 0.05 * sin(_time * 1.7 - 1.2)) * sign, late.y * sign)


func _turn(bone: String, back: float, up: float) -> void:
	var index: int = _bones[StringName(bone)]
	var axes: Basis = _skeleton.get_bone_global_rest(index).basis.orthonormalized()
	var turn: Basis = Basis(Vector3.UP, -back) * Basis(Vector3.BACK, up)
	_skeleton.set_bone_pose_rotation(index, (_skeleton.get_bone_rest(index).basis * axes.inverse() * turn * axes).get_rotation_quaternion())
