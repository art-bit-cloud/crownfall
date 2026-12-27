class_name VolumeOption
extends MenuOption
## The volume of the whole game, from 0 to 100. Left and right change it on the keys and on the controller; the mouse drags the bar.

const STEP: int = 5
## Held down, it waits a little and then runs.
const HOLD_SECONDS: float = 0.4
const REPEAT_SECONDS: float = 0.07
const TRACK_LEFT: float = 190.0
const TRACK_RIGHT: float = 112.0
const TRACK_HEIGHT: float = 6.0
## The mouse may miss the ends of the bar by this much.
const REACH: float = 16.0
const TRACK: Color = Color(0.85, 0.83, 0.8, 0.2)

var _direction: int = 0
var _wait: float = 0.0
var _is_dragging: bool = false
var _is_unsaved: bool = false


func _init() -> void:
	super()
	text = &"OPTION_SOUND"


func _ready() -> void:
	super()
	Settings.volume_changed.connect(queue_redraw)


func _exit_tree() -> void:
	_save()


func _process(delta: float) -> void:
	super(delta)
	_follow_buttons(delta)
	if not is_visible_in_tree():
		_is_dragging = false
	if _direction == 0 and not _is_dragging:
		_save()


func _follow_buttons(delta: float) -> void:
	var direction: int = 0
	if has_focus() and is_visible_in_tree():
		direction = int(_is_down(&"ui_right")) - int(_is_down(&"ui_left"))
	if direction != _direction:
		_direction = direction
		_wait = HOLD_SECONDS
	elif direction != 0:
		_wait -= delta
		if _wait > 0.0:
			return
		_wait = REPEAT_SECONDS
	if direction != 0:
		_change(snappedi(Settings.volume, STEP) + direction * STEP)


## A tap shorter than a frame counts too.
func _is_down(action: StringName) -> bool:
	return Input.is_action_pressed(action) or Input.is_action_just_pressed(action)


func _gui_input(event: InputEvent) -> void:
	if event.is_action(&"ui_left") or event.is_action(&"ui_right"):
		# The focus stays here.
		accept_event()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = (event as InputEventMouseButton).position
		if event.is_pressed() and at.x >= TRACK_LEFT - REACH and at.x <= size.x - TRACK_RIGHT + REACH:
			_is_dragging = true
			_drag(at.x)
			accept_event()
		elif _is_dragging and not event.is_pressed():
			_is_dragging = false
			accept_event()
	elif event is InputEventMouseMotion and _is_dragging:
		_drag((event as InputEventMouseMotion).position.x)
		accept_event()


func _drag(x: float) -> void:
	_change(roundi((x - TRACK_LEFT) / (size.x - TRACK_RIGHT - TRACK_LEFT) * 100.0))


func _change(volume: int) -> void:
	volume = clampi(volume, 0, 100)
	if volume != Settings.volume:
		Settings.volume = volume
		_is_unsaved = true


func _save() -> void:
	if _is_unsaved:
		_is_unsaved = false
		Settings.save()


func _draw() -> void:
	super()
	var middle: float = size.y * 0.5
	var width: float = size.x - TRACK_RIGHT - TRACK_LEFT
	var filled: float = width * Settings.volume / 100.0
	var top: float = middle - TRACK_HEIGHT * 0.5
	draw_rect(Rect2(TRACK_LEFT, top, width, TRACK_HEIGHT), TRACK)
	draw_rect(Rect2(TRACK_LEFT, top, filled, TRACK_HEIGHT), BAR)
	var at: Vector2 = Vector2(TRACK_LEFT + filled, middle)
	var reach: float = lerpf(9.0, 13.0, _glow)
	draw_colored_polygon([at + Vector2(0, -reach), at + Vector2(reach, 0), at + Vector2(0, reach), at + Vector2(-reach, 0)], DIAMOND)
	var font: Font = get_theme_font(&"font")
	var font_size: int = get_theme_font_size(&"font_size")
	var base: float = middle + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	var color: Color = get_theme_color(&"font_focus_color" if has_focus() else &"font_color")
	draw_string(font, Vector2(size.x - 86.0, base), str(Settings.volume), HORIZONTAL_ALIGNMENT_RIGHT, 72.0, font_size, color)
