class_name Hud
extends Control

@onready var _camera_label: Label = %CameraLabel
@onready var _look_hint: Label = %LookHint


func show_camera_mode(mode: CameraRig.Mode) -> void:
	var is_third_person: bool = mode == CameraRig.Mode.THIRD_PERSON
	_camera_label.text = "CAMERA_THIRD_PERSON" if is_third_person else "CAMERA_TOP_DOWN"
	_look_hint.visible = is_third_person
