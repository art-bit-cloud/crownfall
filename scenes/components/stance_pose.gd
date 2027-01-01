class_name StancePose
extends SkeletonModifier3D
## Takes or puts away the weapon over whatever the legs are doing: the back, the head and the arms follow the gesture, and the steps go on.
## It has no say in the rules: the weapon changes place when the hero says, and a blow or a dodge cuts it.

## How much of the gesture each bone takes. The back still swings with the steps.
const BONES: Dictionary[StringName, float] = {&"spine": 0.6, &"head": 0.7, &"arm_l": 1.0, &"fore_l": 1.0, &"hand_l": 1.0, &"grip_l": 1.0,
		&"arm_r": 1.0, &"fore_r": 1.0, &"hand_r": 1.0, &"grip_r": 1.0}
## Ticks to enter, to leave and to leave at a command.
const ENTER: float = 5.0
const LEAVE: float = 9.0
const CUT: float = 5.0

var player: AnimationPlayer

var _clip: StringName = &""
var _at: float = -1.0
var _ticks: float = 1.0
var _began: float = 0.0
var _cut: float = 1.0
var _is_cut: bool = false


func is_going() -> bool:
	return _at >= 0.0 and not _is_cut


func share() -> float:
	if _at < 0.0:
		return 0.0
	return smoothstep(0.0, ENTER, _at - _began) * (1.0 - smoothstep(0.0, LEAVE, _at - _ticks)) * _cut


## from: the tick of the gesture that is on the screen. is_whole: the whole body was already in it.
func start(clip: StringName, ticks: int, from: int, is_whole: bool) -> void:
	_clip = clip
	_ticks = ticks
	_at = from
	_began = from - ENTER if is_whole else float(from)
	_cut = 1.0
	_is_cut = false
	active = true


func stop() -> void:
	_is_cut = true


func let_go() -> void:
	_at = -1.0
	active = false


func _process_modification_with_delta(delta: float) -> void:
	if _at < 0.0:
		return
	if delta > 0.0 and not HitStop.is_active():
		_at += delta * 60.0
		if _is_cut:
			_cut -= delta * 60.0 / CUT
	if _at >= _ticks + LEAVE or _cut <= 0.0 or not player.has_animation(_clip):
		let_go()
		return
	var now: float = share()
	var skeleton: Skeleton3D = get_skeleton()
	var animation: Animation = player.get_animation(_clip)
	var moment: float = minf(_at / _ticks, 1.0) * animation.length
	for track: int in animation.get_track_count():
		var bone: int = skeleton.find_bone(animation.track_get_path(track).get_concatenated_subnames())
		if bone < 0 or not BONES.has(skeleton.get_bone_name(bone)):
			continue
		var part: float = BONES[skeleton.get_bone_name(bone)] * now
		if animation.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			var turn: Quaternion = animation.rotation_track_interpolate(track, moment)
			skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).normalized().slerp(turn.normalized(), part))
		elif animation.track_get_type(track) == Animation.TYPE_POSITION_3D:
			skeleton.set_bone_pose_position(bone, skeleton.get_bone_pose_position(bone).lerp(animation.position_track_interpolate(track, moment), part))
