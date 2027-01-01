class_name StoryScene
extends Node3D
## A short scene that is watched, made with the world of the game: shots by one clock, the bars, and holding the key to skip.
## Whoever extends it writes the shots and what happens. Seeing it to the end and skipping it leave the same world behind.

signal ended

const SKIP_SECONDS: float = 0.8
const FADE_IN: float = 0.9
const FADE_OUT: float = 0.3

var clock: float = 0.0
var is_running: bool = false
var is_done: bool = false

var _rig: CameraRig
var _layer: StoryBars
var _player: Player
var _eye: Camera3D = Camera3D.new()
var _before: float = -0.001
var _is_leaving: bool = false
var _hint_time: float = 0.0
var _shaken: float = 0.0


func _ready() -> void:
	# after the clips and the camera of the game, so that what is written here is what is drawn
	process_priority = 50
	_eye.near = 0.05
	_eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_eye)


## Seconds, eye, where it looks, angle: two moments for each shot.
func _shots() -> Array[Array]:
	return []


func _length() -> float:
	return 0.0


## In the last seconds the lens goes to the one of the game, without a cut.
func _homing() -> float:
	return 1.4


## A place written in the shots, in the world.
func _place(where: Vector3) -> Vector3:
	return where


func _tick(_delta: float) -> void:
	pass


## The world as the person gets it, from whatever moment.
func _settle() -> void:
	pass


func play() -> void:
	_player.has_controls = false
	_player.velocity = Vector3.ZERO
	_layer.bars = 1.0
	_layer.black = 1.0
	_eye.far = (_rig.get_node(^"Camera3D") as Camera3D).far
	_eye.make_current()
	# each place is drawn once behind the black, so that no cut waits for the card
	for shot: Array in _shots():
		_see(shot[0][0] + 0.01)
		for i: int in 2:
			await get_tree().process_frame
	clock = 0.0
	_before = -0.001
	is_running = true


func _passed(moment: float) -> bool:
	return _before < moment and clock >= moment


func _process(delta: float) -> void:
	if not is_running or is_done:
		return
	_before = clock
	clock += minf(delta, 0.1)
	_shaken = move_toward(_shaken, 0.0, delta * 0.9)
	_tick(delta)
	_see(clock)
	if not _is_leaving:
		_layer.black = maxf(1.0 - clock / FADE_IN, 0.0)
	_layer.bars = 1.0 - smoothstep(_length() - 0.9, _length(), clock)
	_hold(delta)
	if clock >= _length() and not _is_leaving:
		_finish()


func _see(now: float) -> void:
	var shot: Array = _shots()[0]
	for one: Array in _shots():
		if now >= one[0][0]:
			shot = one
	var share: float = clampf((now - shot[0][0]) / (shot[1][0] - shot[0][0]), 0.0, 1.0)
	var spot: Vector3 = _place(shot[0][1]).lerp(_place(shot[1][1]), share)
	var aim: Vector3 = _place(shot[0][2]).lerp(_place(shot[1][2]), share)
	var from: Transform3D = Transform3D(Basis.IDENTITY, spot).looking_at(aim)
	var fov: float = lerpf(shot[0][3], shot[1][3], share)
	var home: float = smoothstep(_length() - _homing(), _length() - 0.05, now)
	if home > 0.0:
		var lens: Camera3D = _rig.get_node(^"Camera3D")
		from = from.interpolate_with(lens.global_transform, home)
		fov = lerpf(fov, lens.fov, home)
	_eye.global_transform = from
	_eye.fov = fov
	var shake: float = _shaken * Settings.shake
	_eye.h_offset = randf_range(-shake, shake) * 0.35
	_eye.v_offset = randf_range(-shake, shake) * 0.35


func _unhandled_input(event: InputEvent) -> void:
	if is_running and not is_done and event.is_pressed() and (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton):
		_hint_time = 3.0


func _hold(delta: float) -> void:
	_hint_time -= delta
	_layer.hint_shown = clampf(_hint_time * 3.0, 0.0, 1.0)
	if _is_leaving:
		return
	_layer.hold = clampf(_layer.hold + (delta / SKIP_SECONDS if Input.is_action_pressed(StoryBars.SKIP) else -delta * 3.0), 0.0, 1.0)
	if _layer.hold >= 1.0:
		skip()


func skip() -> void:
	if is_done or _is_leaving or not is_running:
		return
	_is_leaving = true
	var fade: Tween = create_tween()
	fade.tween_property(_layer, ^"black", 1.0, FADE_OUT)
	await fade.finished
	_finish()
	_layer.create_tween().tween_property(_layer, ^"black", 0.0, 0.5)


func _finish() -> void:
	if is_done:
		return
	is_done = true
	is_running = false
	_layer.bars = 0.0
	_layer.title_shown = 0.0
	_layer.hold = 0.0
	_layer.hint_shown = 0.0
	if not _is_leaving:
		_layer.black = 0.0
	_settle()
	(_rig.get_node(^"Camera3D") as Camera3D).make_current()
	_player.has_controls = true
	ended.emit()
