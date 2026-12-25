class_name ScreenStack
extends Control
## The only one that opens and closes screens. Each one gives the focus back to the one below.

signal changed

const FADE_SECONDS: float = 0.2

var effects: Effects
## With it, closing the first screen is not allowed: there is nothing below the main menu.
var has_root: bool = false

var _open: Array[GameScreen] = []
var _hints: KeyHints = KeyHints.new()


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
