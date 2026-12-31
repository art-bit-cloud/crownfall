class_name TurnSteps
extends SkeletonModifier3D
## The clips of the steps only go straight ahead. When the body turns, the feet here go where the body really goes, and the foot that is
## on the ground stays there while the hips turn over it. Then the leg swings to the new way. Straight ahead nothing is changed.
## It comes right after the mix of the steps, so that the bridge to a blow or a roll starts from this pose.

## A foot of the clip lower than this over its place at rest is on the ground, and higher than the second one it has left (metres).
const LANDS: float = 0.045
const LEAVES: float = 0.065
## How far a held foot stays behind its clip, in metres, and how much the hips turn over it.
const FARTHEST: float = 0.34
const MOST_TWIST: float = deg_to_rad(52.0)
## How fast the leg that swings forgets where it was (it begins softly, in EASES seconds), and how fast the whole effect comes and goes (per second).
const FORGETS: float = 16.0
const EASES: float = 0.10
const COMES: float = 8.0
const GOES: float = 5.0
## The turn that asks for the whole effect, in radians per second.
const FULL_TURN: float = 3.0
## The hips go down over the leg that holds the weight, and more when a foot is out of reach (metres).
const SINK: float = 0.045
const DEEPEST: float = 0.13
## Who steps back does not lift the knee: this much of the height of the step is taken.
const LOWER: float = 0.5
## And the steps back are shorter than the ones ahead.
const BACKWARD: float = 0.6
## How far a foot goes past the middle of the body to the other side, in metres.
const CROSSES: float = 0.05
## A leg gets straight little by little, or the knee would snap (metres before its whole length).
const SOFT: float = 0.06
const REACH: float = 0.96

var is_on: bool = false

var _begins: bool = false
var _drift: Vector3 = Vector3.ZERO
var _ahead: Vector3 = Vector3.FORWARD
var _turning: float = 0.0
var _share: float = 0.0
var _sunk: float = 0.0
var _hips: int = -1
var _legs: Array[Vector3i] = []
var _rest: PackedFloat32Array = [0.0, 0.0]
var _is_down: Array[bool] = [false, false]
## Where each foot is held, and where the body looked when it landed.
var _held: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO]
var _held_yaw: PackedFloat32Array = [0.0, 0.0]
## What each foot is away from its clip, in the world.
var _off: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO]
var _twist: PackedFloat32Array = [0.0, 0.0]
## Seconds since each foot left the ground.
var _swings: PackedFloat32Array = [0.0, 0.0]


## Told in each tick of the steps. ahead: where the body looks. drift: where it goes, as a share of the pace of the clip.
## turning: radians per second.
func steer(ahead: Vector3, drift: Vector3, turning: float) -> void:
	if not is_on:
		let_go()
		is_on = true
		_begins = true
	_ahead = ahead
	_drift = drift.limit_length(1.0)
	var back: float = minf(_drift.dot(_ahead), 0.0)
	_drift -= _ahead * back * (1.0 - BACKWARD)
	_turning = turning


func let_go() -> void:
	is_on = false
	_share = 0.0
	_sunk = 0.0
	_is_down.fill(false)
	_off.fill(Vector3.ZERO)
	_twist.fill(0.0)


## For the tests and the tools.
func share() -> float:
	return _share if is_on else 0.0


func is_down(side: int) -> bool:
	return _is_down[side]


func _process_modification_with_delta(delta: float) -> void:
	if not is_on:
		return
	var skeleton: Skeleton3D = get_skeleton()
	if _legs.is_empty():
		if not FootPlant.fits(skeleton):
			return
		_hips = skeleton.find_bone(&"hips")
		for side: String in FootPlant.SIDES:
			_legs.append(Vector3i(skeleton.find_bone("leg_" + side), skeleton.find_bone("shin_" + side), skeleton.find_bone("foot_" + side)))
			_rest[_legs.size() - 1] = skeleton.get_bone_global_rest(_legs[-1].z).origin.y
	var runs: bool = delta > 0.0 and not HitStop.is_active()
	var astray: float = (_drift - _ahead).length()
	if runs:
		var goal: float = clampf(maxf(absf(_turning) / FULL_TURN, astray * 1.6 - 0.1), 0.0, 1.0)
		_share = move_toward(_share, goal, (COMES if goal > _share else GOES) * delta)
		# The first pose has all of it already: the bridge takes the body there.
		if _begins:
			_share = goal
			_begins = false
	var into: Basis = skeleton.global_basis.inverse()
	var right: Vector3 = _ahead.cross(Vector3.UP)
	var yaw: float = atan2(-_ahead.x, -_ahead.z)
	var lower: float = LOWER * smoothstep(0.1, 0.7, -_drift.dot(_ahead)) * _share
	var soles: Array[Transform3D] = []
	var goals: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO]
	for i: int in 2:
		var foot: Transform3D = skeleton.get_bone_global_pose(_legs[i].z)
		soles.append(foot)
		# What the clip does along its own way, the foot does along the way of the body.
		var from: Vector3 = skeleton.global_basis * foot.origin
		var moved: Vector3 = (_drift - _ahead) * from.dot(_ahead) * _share
		# Each foot keeps to its side: the left one is -1.
		var side: float = -1.0 if i == 0 else 1.0
		var past: float = -CROSSES - (from + moved).dot(right) * side
		moved += right * side * maxf(past, 0.0) * _share
		var place: Vector3 = skeleton.global_position + from + moved
		if runs:
			_hold(i, place, yaw, foot.origin.y - _rest[i], delta)
		goals[i] = foot.origin + into * (place + _off[i] * _share - skeleton.global_position - from)
		goals[i].y -= maxf(foot.origin.y - _rest[i], 0.0) * lower
	if _share < 0.002:
		return
	var up: Vector3 = (into * Vector3.UP).normalized()
	var hips: Transform3D = skeleton.get_bone_global_pose(_hips)
	if runs:
		var wanted: float = SINK * clampf(absf(_turning) / 6.0, 0.0, 1.0)
		for i: int in 2:
			if _is_down[i]:
				wanted = maxf(wanted, _too_far(skeleton, _legs[i], goals[i], up))
		_sunk = lerpf(_sunk, minf(wanted, DEEPEST), 1.0 - exp(-16.0 * delta))
	hips.origin -= up * _sunk * _share
	skeleton.set_bone_global_pose(_hips, hips)
	for i: int in 2:
		# The knee goes half of the way with the foot.
		var thigh: Transform3D = skeleton.get_bone_global_pose(_legs[i].x)
		thigh.basis = Basis(up, _twist[i] * _share * 0.5) * thigh.basis
		skeleton.set_bone_global_pose(_legs[i].x, thigh)
		FootPlant.reach(skeleton, _hips, _legs[i], _soften(skeleton, _legs[i], goals[i]))
		var foot: Transform3D = skeleton.get_bone_global_pose(_legs[i].z)
		foot.basis = Basis(up, _twist[i] * _share) * soles[i].basis
		skeleton.set_bone_global_pose(_legs[i].z, foot)


## Lands, stays, or swings back to the clip.
func _hold(i: int, place: Vector3, yaw: float, height: float, delta: float) -> void:
	if height > (LEAVES if _is_down[i] else LANDS):
		_is_down[i] = false
		_swings[i] += delta
		var keeps: float = exp(-FORGETS * minf(_swings[i] / EASES, 1.0) * delta)
		_off[i] *= keeps
		_twist[i] *= keeps
		return
	if not _is_down[i]:
		_is_down[i] = true
		_swings[i] = 0.0
		_held[i] = place + _off[i]
		_held_yaw[i] = yaw + _twist[i]
	var off: Vector3 = _held[i] - place
	off.y = 0.0
	# Too far for the leg: the foot is dragged only by what is too much.
	_off[i] = off.limit_length(FARTHEST)
	_held[i] = place + _off[i]
	_twist[i] = clampf(angle_difference(yaw, _held_yaw[i]), -MOST_TWIST, MOST_TWIST)
	_held_yaw[i] = yaw + _twist[i]


## How much the hips have to go down for the leg to get there.
func _too_far(skeleton: Skeleton3D, leg: Vector3i, goal: Vector3, up: Vector3) -> float:
	var top: Vector3 = skeleton.get_bone_global_pose(leg.x).origin
	var knee: Vector3 = skeleton.get_bone_global_pose(leg.y).origin
	var most: float = ((knee - top).length() + (skeleton.get_bone_global_pose(leg.z).origin - knee).length()) * REACH
	var way: Vector3 = top - goal
	var high: float = way.dot(up)
	var aside: float = (way - up * high).length()
	return maxf(high - sqrt(maxf(most * most - aside * aside, 0.0)), 0.0)


## The goal, a little nearer when the leg would be almost straight.
func _soften(skeleton: Skeleton3D, leg: Vector3i, goal: Vector3) -> Vector3:
	var top: Vector3 = skeleton.get_bone_global_pose(leg.x).origin
	var knee: Vector3 = skeleton.get_bone_global_pose(leg.y).origin
	var whole: float = (knee - top).length() + (skeleton.get_bone_global_pose(leg.z).origin - knee).length()
	var far: float = (goal - top).length()
	var over: float = far - (whole - SOFT)
	if over <= 0.0:
		return goal
	var soft: float = whole - SOFT * exp(-over / SOFT)
	return top + (goal - top) * lerpf(1.0, soft / far, _share)
