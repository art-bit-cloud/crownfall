class_name StrideBlend
extends SkeletonModifier3D
## Walking, running and the steps to the sides are one movement: every clip of it is read at the same moment of the step, and the body is
## the mix of them. So nothing changes from one clip to another at once, and no foot loses its turn. The AnimationPlayer goes on with the
## clip that counts the most, and is the clock of the others. With a single clip the pose is the one of that clip, untouched.

## Seconds from one mix to a quite different one.
const SECONDS: float = 0.14
const LEAST: float = 0.004

var is_on: bool = false
var player: AnimationPlayer
## Where the left foot lands in each clip, as a share of the loop.
var lands: Dictionary[StringName, float] = {}

var _now: Dictionary[StringName, float] = {}
var _goal: Dictionary[StringName, float] = {}
## Metres that the body goes in one loop of each clip.
var _lengths: Dictionary[StringName, float] = {}
## clip: {bone: track}, of the turns and of the places.
var _turns: Dictionary[StringName, Dictionary] = {}
var _places: Dictionary[StringName, Dictionary] = {}


## first: the mix that is on the screen now, when the steps begin.
func begin(first: Dictionary[StringName, float]) -> void:
	is_on = true
	_now = first.duplicate()


## goal: the share of each clip, one in all. speeds: metres in a second that the feet have in each one.
func aim(goal: Dictionary[StringName, float], speeds: Dictionary[StringName, float]) -> void:
	_goal = goal
	for clip: StringName in speeds:
		_lengths[clip] = speeds[clip] * player.get_animation(clip).length


## Metres that the body goes in one loop of the mix of now.
func loop_length() -> float:
	var length: float = 0.0
	var all: float = 0.0
	for clip: StringName in _now:
		if _lengths.has(clip):
			length += _lengths[clip] * _now[clip]
			all += _now[clip]
	return length / all if all > 0.0 else 1.0


func share_of(clip: StringName) -> float:
	return _now.get(clip, 0.0)


func _process_modification_with_delta(delta: float) -> void:
	if not is_on:
		return
	if delta > 0.0 and not HitStop.is_active():
		_go_on(delta)
	var clock: StringName = player.current_animation
	if not lands.has(clock) or (_now.size() == 1 and _now.has(clock)):
		return
	var step: float = player.current_animation_position / player.current_animation_length - lands[clock]
	var turns: Dictionary[int, Quaternion] = {}
	var places: Dictionary[int, Vector3] = {}
	var skeleton: Skeleton3D = get_skeleton()
	var all: float = 0.0
	for clip: StringName in _now:
		var share: float = _now[clip]
		var animation: Animation = player.get_animation(clip)
		var at: float = fposmod(step + lands[clip], 1.0) * animation.length
		_read(clip, animation, skeleton)
		all += share
		# What each clip adds counts by its part of what was added until now: the order does not matter for poses that are near.
		for bone: int in _turns[clip]:
			var turn: Quaternion = animation.rotation_track_interpolate(_turns[clip][bone], at)
			turns[bone] = turns[bone].slerp(turn, share / all) if turns.has(bone) else turn
		for bone: int in _places[clip]:
			var place: Vector3 = animation.position_track_interpolate(_places[clip][bone], at)
			places[bone] = places[bone].lerp(place, share / all) if places.has(bone) else place
	for bone: int in turns:
		skeleton.set_bone_pose_rotation(bone, turns[bone].normalized())
	for bone: int in places:
		skeleton.set_bone_pose_position(bone, places[bone])


func _go_on(delta: float) -> void:
	var all: float = 0.0
	for clip: StringName in _goal:
		if not _now.has(clip):
			_now[clip] = 0.0
	for clip: StringName in _now.keys():
		_now[clip] = move_toward(_now[clip], _goal.get(clip, 0.0), delta / SECONDS)
		if _now[clip] < LEAST and _goal.get(clip, 0.0) < LEAST:
			_now.erase(clip)
		else:
			all += _now[clip]
	for clip: StringName in _now:
		_now[clip] /= all


func _read(clip: StringName, animation: Animation, skeleton: Skeleton3D) -> void:
	if _turns.has(clip):
		return
	_turns[clip] = {}
	_places[clip] = {}
	for track: int in animation.get_track_count():
		var bone: int = skeleton.find_bone(animation.track_get_path(track).get_concatenated_subnames())
		if bone < 0:
			continue
		if animation.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			_turns[clip][bone] = track
		elif animation.track_get_type(track) == Animation.TYPE_POSITION_3D:
			_places[clip][bone] = track
