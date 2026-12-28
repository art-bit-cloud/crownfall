class_name SmithTalk
extends Node3D
## The first talk with Dornak: he ends the blow, rests the hammer, looks up and says three lines. Each one waits for the key.

signal answered

const LINES: Array[Array] = [[&"DORNAK_1", "dornak_1", 3.7], [&"DORNAK_2", "dornak_2", 6.3], [&"DORNAK_3", "dornak_3", 11.0]]
## In the space of the smith, who looks to +Z: eye, place, angle. The first one waits for him; then one for each line.
const VIEWS: Array[Array] = [
	[Vector3(1.45, 1.80, 4.75), Vector3(-0.10, 1.35, 0.2), 38.0],
	[Vector3(0.85, 1.55, 2.75), Vector3(0.0, 1.74, 0.0), 30.0],
	[Vector3(-0.80, 1.60, 2.55), Vector3(0.02, 1.76, 0.0), 28.0],
	[Vector3(0.45, 1.45, 2.60), Vector3(0.0, 1.76, 0.0), 30.0],
]
## Where the hero listens, so that the lens finds him in the same place from wherever he came.
const LISTENER: Vector3 = Vector3(0.10, 0.0, 2.62)
## A line without its voice waits this long before it goes on by itself.
const WAIT_MORE: float = 4.0
## The line about the mark begins on it. Eye and place in the space of the hero, angle, and for how long.
const MARK_LINE: int = 1
const MARK_VIEW: Array = [Vector3(-0.56, 1.62, -0.20), Vector3(-0.185, 1.25, -0.415), 34.0]
const MARK_SECONDS: float = 2.3

var _field: Battlefield
var _opening: Opening
var _is_on_mark: bool = false
var _player: Player
var _layer: StoryLayer
var _eye: Camera3D = Camera3D.new()
var _back: Camera3D
var _voice: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
var _view: int = 0
var _time: float = 0.0
var _can_answer: bool = false


func setup(field: Battlefield, opening: Opening, player: Player, layer: StoryLayer, back: Camera3D) -> void:
	_field = field
	_opening = opening
	_player = player
	_layer = layer
	_back = back


func _ready() -> void:
	transform = _field.dornak.transform
	_eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_eye.near = 0.03
	add_child(_eye)
	_voice.position = Vector3(0.0, 1.5, 0.3)
	_voice.bus = &"SFX"
	_voice.unit_size = 8.0
	_voice.volume_db = 3.0
	add_child(_voice)


func run() -> void:
	var dornak: Dornak = _field.dornak
	_player.has_controls = false
	_player.hush()
	dornak.call_him()
	await _dark(1.0, 0.22)
	_player.velocity = Vector3.ZERO
	_player.global_position = to_global(LISTENER)
	_player.reset_physics_interpolation()
	if _player.is_armed:
		_player.set_armed(false)
	_player.visual.rotation.y = ViewMath.facing_yaw(dornak.global_position - _player.global_position)
	_layer.bars = 1.0
	_look(0)
	_eye.make_current()
	await _dark(0.0, 0.30)
	while dornak.state != Dornak.State.LISTENING:
		await get_tree().process_frame
	for i: int in LINES.size():
		_look(i + 1)
		if i == MARK_LINE:
			_opening.show_mark()
			_is_on_mark = true
			_process(0.0)
		var long: float = LINES[i][2]
		_layer.say(LINES[i][0], &"DORNAK_NAME")
		dornak.speak(true)
		var path: String = Opening.SOUNDS + "voice/%s.wav" % LINES[i][1]
		if ResourceLoader.exists(path):
			_voice.stream = load(path)
			_voice.play()
		_layer.ask_next(true)
		_can_answer = true
		var waited: float = 0.0
		var is_speaking: bool = true
		while _can_answer and waited < long + WAIT_MORE:
			await get_tree().process_frame
			waited += get_process_delta_time()
			if _is_on_mark and waited > MARK_SECONDS:
				_leave_mark()
			if is_speaking and waited > long:
				is_speaking = false
				dornak.speak(false)
		_can_answer = false
		_leave_mark()
		_layer.ask_next(false)
		_voice.stop()
	_layer.hush()
	dornak.speak(false)


func _leave_mark() -> void:
	if _is_on_mark:
		_is_on_mark = false
		_opening.hide_mark()
		_process(0.0)


## The lens of the game again. Behind the curtain.
func stop() -> void:
	_back.make_current()


func is_waiting() -> bool:
	return _can_answer


func _unhandled_input(event: InputEvent) -> void:
	if _can_answer and _time > 0.35 and (event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept")):
		_can_answer = false
		answered.emit()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time += delta
	if _is_on_mark:
		var hero: Transform3D = _player.visual.get_global_transform_interpolated()
		_eye.global_transform = hero * Transform3D(Basis.looking_at((MARK_VIEW[1] as Vector3) - (MARK_VIEW[0] as Vector3)), MARK_VIEW[0])
		_eye.fov = MARK_VIEW[2]
		return
	var data: Array = VIEWS[_view]
	var eye: Vector3 = data[0]
	# it goes a little nearer while he speaks
	eye = eye.lerp(data[1], 0.10 * (1.0 - exp(-_time * 0.16)))
	eye += Vector3(sin(_time * 0.9), sin(_time * 1.1 + 2.0), 0.0) * 0.006
	_eye.transform = Transform3D(Basis.looking_at((data[1] as Vector3) - eye), eye)
	_eye.fov = data[2]


func _look(view: int) -> void:
	_view = view
	_time = 0.0
	_process(0.0)


func _dark(to: float, seconds: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_method(func(value: float) -> void: _layer.black = value, 1.0 - to, to, seconds)
	await tween.finished
