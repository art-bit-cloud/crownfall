class_name ScreenStack
extends Control
## The only one that opens and closes screens. Each one gives the focus back to the one below.

signal changed

const FADE_SECONDS: float = 0.2
## Held to a side, the stick and the arrows of the controller wait a little and then run.
const HOLD_SECONDS: float = 0.4
const REPEAT_SECONDS: float = 0.12
const STICK_IN: float = 0.5
const STICK_OUT: float = 0.35
const ARROWS: Dictionary[JoyButton, Vector2i] = {JOY_BUTTON_DPAD_UP: Vector2i.UP, JOY_BUTTON_DPAD_DOWN: Vector2i.DOWN, JOY_BUTTON_DPAD_LEFT: Vector2i.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2i.RIGHT}
const SIDES: Dictionary[Vector2i, Side] = {Vector2i.UP: SIDE_TOP, Vector2i.DOWN: SIDE_BOTTOM, Vector2i.LEFT: SIDE_LEFT, Vector2i.RIGHT: SIDE_RIGHT}

var effects: Effects
## With it, closing the first screen is not allowed: there is nothing below the main menu.
var has_root: bool = false

var _open: Array[GameScreen] = []
var _hints: KeyHints = KeyHints.new()
var _stick: Vector2 = Vector2.ZERO
var _arrow: Vector2i = Vector2i.ZERO
var _way: Vector2i = Vector2i.ZERO
var _wait: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hints.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_hints.offset_left = 82
	_hints.offset_top = -88
	_hints.offset_bottom = -44
	_hints.hide()
	add_child(_hints)


## A stick sends many events in the same frame, and the engine would take a step for each of them. Here one push is one step.
func _input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event
		if motion.axis == JOY_AXIS_LEFT_X:
			_stick.x = motion.axis_value
		elif motion.axis == JOY_AXIS_LEFT_Y:
			_stick.y = motion.axis_value
		if not _open.is_empty():
			Settings.notice_device(event)
			get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton:
		var button: InputEventJoypadButton = event
		if ARROWS.has(button.button_index):
			if button.pressed:
				_arrow = ARROWS[button.button_index]
			elif _arrow == ARROWS[button.button_index]:
				_arrow = Vector2i.ZERO


func _process(delta: float) -> void:
	var way: Vector2i = _pushed()
	if way != _way:
		_way = way
		_wait = HOLD_SECONDS
		# the first step of an arrow is already of the engine
		if way != Vector2i.ZERO and _arrow == Vector2i.ZERO:
			_step(way)
	elif way != Vector2i.ZERO:
		_wait -= delta
		if _wait <= 0.0:
			_wait = REPEAT_SECONDS
			_step(way)


func _pushed() -> Vector2i:
	if _arrow != Vector2i.ZERO:
		return _arrow
	if _stick.length() < (STICK_IN if _way == Vector2i.ZERO else STICK_OUT):
		return Vector2i.ZERO
	return Vector2i(int(signf(_stick.x)), 0) if absf(_stick.x) > absf(_stick.y) else Vector2i(0, int(signf(_stick.y)))


func _step(way: Vector2i) -> void:
	var focus: Control = get_viewport().gui_get_focus_owner()
	# the volume reads the sides by itself
	if _open.is_empty() or focus == null or (focus is VolumeOption and way.x != 0):
		return
	if focus is BladeWord and way.y != 0:
		(focus as BladeWord).turn(-way.y)
		return
	if focus is TitleWord and way.x != 0:
		(focus as TitleWord).turn(way.x)
		return
	var next: Control = focus.find_valid_focus_neighbor(SIDES[way])
	if next != null:
		next.grab_focus()


func top() -> GameScreen:
	return _open.back() if not _open.is_empty() else null


func is_open(screen: GameScreen) -> bool:
	return _open.has(screen)


func open(screen: GameScreen) -> void:
	if _open.has(screen):
		return
	if top() != null:
		top().last_focus = get_viewport().gui_get_focus_owner()
		if not screen.is_overlay():
			top().hide()
	_open.append(screen)
	screen.stack = self
	screen.opened()
	_show_top(screen.first_focus())
	if not Settings.reduced_motion:
		screen.modulate.a = 0.0
		screen.create_tween().tween_property(screen, ^"modulate:a", 1.0, FADE_SECONDS)


func back() -> void:
	if _open.size() <= (1 if has_root else 0):
		return
	var closed: GameScreen = _open.pop_back()
	closed.hide()
	if top() != null:
		top().returned()
		var focus: Control = top().last_focus
		_show_top(focus if is_instance_valid(focus) and top().is_ancestor_of(focus) else top().first_focus())
	else:
		_show_top(null)


func close_all() -> void:
	for screen: GameScreen in _open:
		screen.hide()
	_open.clear()
	_show_top(null)


func _show_top(focus: Control) -> void:
	var screen: GameScreen = top()
	_hints.visible = screen != null
	# who opens a screen while walking does not walk in it: the stick has to come back first
	_way = _pushed()
	_wait = INF
	if screen != null:
		screen.show()
		screen.modulate.a = 1.0
		_hints.show_hints(screen.hints())
		_hints.move_to_front()
		if focus != null:
			focus.grab_focus()
	else:
		get_viewport().gui_release_focus()
	changed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if _open.is_empty():
		return
	if event.is_action_pressed(&"ui_cancel"):
		if effects != null:
			effects.play(&"ui_back")
		top().go_back()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"pause") and not has_root:
		close_all()
		get_viewport().set_input_as_handled()
