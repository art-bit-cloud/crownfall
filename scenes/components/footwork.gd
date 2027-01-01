class_name Footwork
extends SkeletonModifier3D
## Between standing and the steps. To start, the foot that is on the ground stays there and pushes, until the clip lifts it. To stop,
## each foot steps to its place, one after the other, instead of sliding there. It comes after the bridge, because it has to know where
## the feet really are, and it changes no rule: any command lets it go in the same tick.

enum Mode {FREE, START, STOP, BLOW}

## A foot of the clip higher than this over its place at rest has left the ground (metres).
const LEAVES: float = 0.06
## A held foot goes no farther than this from its clip.
const FARTHEST: float = 0.46
## Into a blow the steps are shorter in time, so that the foot lands with the blow. The other foot leaves when this much of the first one
## has gone, or at once if its place is this far: a lunge.
const BLOW_STEP: Vector3 = Vector3(0.08, 0.06, 0.12)
const FOLLOWS_AT: float = 0.55
const LUNGE: float = 0.24
## A blow that carries the body farther than this, in metres, is no step.
const FARTHEST_BLOW: float = 0.8
const MOST_TWIST: float = deg_to_rad(60.0)
## How far from its place a standing foot may stay, in metres and radians. More than that is a step.
const NEAR: float = 0.07
const NEAR_TWIST: float = deg_to_rad(16.0)
## With more than this the foot does not wait for the other one.
const TOO_FAR: float = 0.40
## Seconds of a step: the shortest, for each metre, and the longest.
const STEP: Vector3 = Vector3(0.16, 0.16, 0.30)
## Height of a step: the least, for each metre, and the most.
const LIFT: Vector3 = Vector3(0.03, 0.16, 0.12)
## A foot that was already in the air still rises this much for each metre, or it would scrape the ground.
const CARRIES: float = 0.14
## How fast a free leg goes back to its clip (per second). It begins softly, in EASES seconds.
const FORGETS: float = 16.0
const EASES: float = 0.08
const FASTEST: float = 7.0
const DEEPEST: float = 0.12

var mode: Mode = Mode.FREE
## Metres that the body will still go until it stands. Set in each tick.
var to_go: Vector3 = Vector3.ZERO
## What a standing body still has to turn, and how fast it does. It lasts one tick.
var to_turn: float = 0.0
var turn_speed: float = 0.0

var _hips: int = -1
var _legs: Array[Vector3i] = []
var _rest: PackedFloat32Array = [0.0, 0.0]
## A level way of each foot at rest, in its own space: only how it turns counts.
var _toes: PackedVector3Array = [Vector3.FORWARD, Vector3.FORWARD]
## Where each foot was in the last picture, in the world, how fast it went and where the toes pointed.
var _at: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO]
var _speed: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO]
var _yaw: PackedFloat32Array = [0.0, 0.0]
var _is_known: bool = false
var _off: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO]
var _twist: PackedFloat32Array = [0.0, 0.0]
## A foot that points down has no way on the ground: 1 when it is level.
var _level: PackedFloat32Array = [1.0, 1.0]
var _is_held: Array[bool] = [false, false]
var _free_for: PackedFloat32Array = [0.0, 0.0]
## The step of each foot: how long, how much of it has gone (1 when it stands), and from where.
var _long: PackedFloat32Array = [0.2, 0.2]
var _gone: PackedFloat32Array = [1.0, 1.0]
var _from: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO]
var _from_speed: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO]
var _from_twist: PackedFloat32Array = [0.0, 0.0]
var _lift: PackedFloat32Array = [0.0, 0.0]
## Height of the body in the last picture: on a slope the feet go up and down with it.
var _base: float = 0.0
var _begins: bool = false
var _sunk: float = 0.0


func start() -> void:
	_go(Mode.START)


func stop() -> void:
	_go(Mode.STOP)


## A blow out of the run: each foot steps to where the blow will have it when the body arrives. The blow does not wait.
func strike() -> void:
	_go(Mode.BLOW)


## A blow, a roll or a hit: the legs go to their clip.
func release() -> void:
	if mode != Mode.FREE:
		_go(Mode.FREE)


## The body was put in another place.
func let_go() -> void:
	mode = Mode.FREE
	_is_known = false
	_begins = false
	_sunk = 0.0
	_off.fill(Vector3.ZERO)
	_twist.fill(0.0)
	_speed.fill(Vector3.ZERO)


func is_stepping() -> bool:
	return mode == Mode.STOP and minf(_gone[0], _gone[1]) < 1.0


func _go(to: Mode) -> void:
	mode = to if _is_known else Mode.FREE
	_begins = true
	_free_for.fill(0.0)


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if _legs.is_empty() and not _know(skeleton):
		return
	var runs: bool = delta > 0.0 and not HitStop.is_active()
	var clip: PackedVector3Array = []
	var soles: Array[Basis] = []
	var yaws: PackedFloat32Array = []
	for i: int in 2:
		var foot: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(_legs[i].z)
		var toes: Vector3 = foot.basis.orthonormalized() * _toes[i]
		clip.append(foot.origin)
		soles.append(skeleton.get_bone_global_pose(_legs[i].z).basis)
		yaws.append(atan2(-toes.x, -toes.z))
		_level[i] = smoothstep(0.55, 0.85, Vector2(toes.x, toes.z).length())
	if runs:
		var climbs: float = skeleton.global_position.y - _base
		_base = skeleton.global_position.y
		for i: int in 2:
			_at[i].y += climbs
			_from[i].y += climbs
		match mode:
			Mode.STOP, Mode.BLOW:
				_step_to_stand(skeleton, clip, yaws, delta)
				if mode == Mode.BLOW and (_has_arrived(clip) or to_go.length() > FARTHEST_BLOW):
					_go(Mode.FREE)
			Mode.START:
				_push(skeleton, clip, yaws, delta)
			_:
				for i: int in 2:
					_forget(i, delta)
		_begins = false
		to_turn = 0.0
	if _off[0].length_squared() + _off[1].length_squared() > 0.000004 or absf(_twist[0]) + absf(_twist[1]) > 0.004 or _sunk > 0.002:
		_pose(skeleton, clip, soles, delta if runs else 0.0)
	if runs:
		for i: int in 2:
			var now: Vector3 = clip[i] + _off[i]
			_speed[i] = ((now - _at[i]) / delta).limit_length(FASTEST) if _is_known else Vector3.ZERO
			_at[i] = now
			_yaw[i] = yaws[i] + _twist[i]
		_is_known = true


func _know(skeleton: Skeleton3D) -> bool:
	if not FootPlant.fits(skeleton):
		return false
	_hips = skeleton.find_bone(&"hips")
	for side: String in FootPlant.SIDES:
		_legs.append(Vector3i(skeleton.find_bone("leg_" + side), skeleton.find_bone("shin_" + side), skeleton.find_bone("foot_" + side)))
		var rest: Transform3D = skeleton.get_bone_global_rest(_legs[-1].z)
		_rest[_legs.size() - 1] = rest.origin.y
		_toes[_legs.size() - 1] = (rest.basis.orthonormalized().inverse() * Vector3.FORWARD).normalized()
	return true


## Both feet are where the blow has them: from there on the legs are of the clip.
func _has_arrived(clip: PackedVector3Array) -> bool:
	return to_go.length() < 0.02 and range(2).all(func(i: int) -> bool: return _gone[i] >= 1.0 and Vector2(_off[i].x, _off[i].z).length() <= NEAR)


## How much the foot is turned from its clip, when it stays as it was.
func _turned(i: int, yaw: float) -> float:
	return clampf(angle_difference(yaw, _yaw[i]), -MOST_TWIST, MOST_TWIST) * _level[i]


func _forget(i: int, delta: float) -> void:
	_free_for[i] += delta
	var keeps: float = exp(-FORGETS * minf(_free_for[i] / EASES, 1.0) * delta)
	_off[i] *= keeps
	_twist[i] *= keeps


## The first steps: who is on the ground pushes from there.
func _push(skeleton: Skeleton3D, clip: PackedVector3Array, yaws: PackedFloat32Array, delta: float) -> void:
	var ground: float = skeleton.global_position.y
	for i: int in 2:
		if _begins:
			_is_held[i] = _at[i].y - ground - _rest[i] < LEAVES
			_off[i] = _at[i] - clip[i]
			_twist[i] = _turned(i, yaws[i])
		if _is_held[i] and clip[i].y - ground - _rest[i] < LEAVES:
			var off: Vector3 = _at[i] - clip[i]
			var high: float = _off[i].y * exp(-FORGETS * delta)
			off.y = 0.0
			_off[i] = off.limit_length(FARTHEST) + Vector3.UP * high
			_twist[i] = _turned(i, yaws[i])
		else:
			_is_held[i] = false
			_forget(i, delta)
	if not _is_held[0] and not _is_held[1]:
		mode = Mode.FREE


## Each foot goes to where the clip will have it when the body stands.
func _step_to_stand(skeleton: Skeleton3D, clip: PackedVector3Array, yaws: PackedFloat32Array, delta: float) -> void:
	var ground: float = skeleton.global_position.y
	var goals: PackedVector3Array = []
	var gaps: PackedFloat32Array = []
	var turns: PackedFloat32Array = []
	for i: int in 2:
		# where the clip will be when this step ends
		var lasts: float = (1.0 - _gone[i]) * _long[i] if _gone[i] < 1.0 else STEP.x + STEP.y * 0.3
		turns.append(clampf(to_turn, -turn_speed * lasts, turn_speed * lasts))
		var goal: Vector3 = skeleton.global_position + (clip[i] - skeleton.global_position).rotated(Vector3.UP, turns[i]) + to_go
		goal.y = ground + _rest[i] + clampf(clip[i].y - ground - _rest[i], 0.0, 0.03) if mode == Mode.STOP else clip[i].y
		goals.append(goal)
		gaps.append(Vector2(goal.x - _at[i].x, goal.z - _at[i].z).length())
	if _begins:
		# Who is in the air goes on with its step.
		for i: int in 2:
			_gone[i] = 1.0
			if _at[i].y - ground - _rest[i] > LEAVES:
				_begin_step(i, gaps[i], 0.0, false)
	var first: int = 0 if gaps[0] >= gaps[1] else 1
	for i: int in [first, 1 - first]:
		var is_off: bool = gaps[i] > NEAR or absf(_turned(i, yaws[i] + turns[i])) > NEAR_TWIST
		if _gone[i] >= 1.0 and is_off and (_gone[1 - i] >= (1.0 if mode == Mode.STOP else FOLLOWS_AT) or gaps[i] > (TOO_FAR if mode == Mode.STOP else LUNGE)):
			_begin_step(i, gaps[i], _turned(i, yaws[i]), true)
	for i: int in 2:
		var now: Vector3 = _at[i]
		var twist: float = _turned(i, yaws[i])
		if _gone[i] < 1.0:
			_gone[i] = minf(_gone[i] + delta / _long[i], 1.0)
			var t: float = _gone[i]
			var smooth: float = t * t * (3.0 - 2.0 * t)
			now = _from[i].lerp(goals[i], smooth) + _from_speed[i] * _long[i] * t * (1.0 - t) * (1.0 - t)
			now.y = maxf(now.y, ground + _rest[i]) + _lift[i] * sin(PI * t)
			twist = lerpf(_from_twist[i], turns[i], smooth)
		else:
			now.y = lerpf(now.y, goals[i].y, 1.0 - exp(-20.0 * delta))
		_off[i] = now - clip[i]
		_twist[i] = twist


func _begin_step(i: int, far: float, twist: float, is_from_ground: bool) -> void:
	_gone[i] = 0.0
	var pace: Vector3 = BLOW_STEP if mode == Mode.BLOW else STEP
	_long[i] = minf(pace.x + pace.y * far, pace.z)
	_lift[i] = minf(LIFT.x + LIFT.y * far, LIFT.z) if is_from_ground else minf(CARRIES * far, LIFT.x * 2.0)
	_from[i] = _at[i]
	_from_speed[i] = Vector3.ZERO if is_from_ground else _speed[i]
	_from_twist[i] = twist


func _pose(skeleton: Skeleton3D, clip: PackedVector3Array, soles: Array[Basis], delta: float) -> void:
	var into: Transform3D = skeleton.global_transform.affine_inverse()
	var up: Vector3 = (into.basis * Vector3.UP).normalized()
	var goals: PackedVector3Array = [into * (clip[0] + _off[0]), into * (clip[1] + _off[1])]
	if delta > 0.0:
		var wanted: float = 0.0
		for i: int in 2:
			if (mode == Mode.START and _is_held[i]) or (mode in [Mode.STOP, Mode.BLOW] and _gone[i] >= 1.0):
				wanted = maxf(wanted, FootPlant.too_far(skeleton, _legs[i], goals[i], up))
		_sunk = lerpf(_sunk, minf(wanted, DEEPEST), 1.0 - exp(-16.0 * delta))
	var hips: Transform3D = skeleton.get_bone_global_pose(_hips)
	hips.origin -= up * _sunk
	skeleton.set_bone_global_pose(_hips, hips)
	for i: int in 2:
		var thigh: Transform3D = skeleton.get_bone_global_pose(_legs[i].x)
		thigh.basis = Basis(up, _twist[i] * 0.5) * thigh.basis
		skeleton.set_bone_global_pose(_legs[i].x, thigh)
		FootPlant.reach(skeleton, _hips, _legs[i], FootPlant.soften(skeleton, _legs[i], goals[i], minf(_off[i].length() * 10.0, 1.0)))
		var foot: Transform3D = skeleton.get_bone_global_pose(_legs[i].z)
		foot.basis = Basis(up, _twist[i]) * soles[i]
		skeleton.set_bone_global_pose(_legs[i].z, foot)
