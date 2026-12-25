class_name PauseMenu
extends Control

signal toggled

@onready var _continue_button: Button = %ContinueButton
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	_continue_button.pressed.connect(set_paused.bind(false))
	_quit_button.pressed.connect(func() -> void: get_tree().quit())


func _unhandled_input(event: InputEvent) -> void:
	# Another screen may own the pause.
	if get_tree().paused != visible:
		return
	if event.is_action_pressed(&"pause"):
		set_paused(not visible)
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed(&"ui_cancel"):
		set_paused(false)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not get_tree().paused:
		set_paused(true)


func set_paused(paused: bool) -> void:
	get_tree().paused = paused
	visible = paused
	toggled.emit()
	if paused:
		_continue_button.grab_focus()
