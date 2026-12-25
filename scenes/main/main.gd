class_name Main
extends Node3D

@onready var player: Player = $World/TestArea/Player
@onready var camera_rig: CameraRig = $CameraRig
@onready var pause_menu: PauseMenu = $GUI/PauseMenu
@onready var _hud: Hud = $GUI/Hud


func _ready() -> void:
	camera_rig.mode_changed.connect(_hud.show_camera_mode)
	camera_rig.follow(player)
	_hud.show_camera_mode(camera_rig.mode)
	Input.ignore_joypad_on_unfocused_application = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(_delta: float) -> void:
	player.view_yaw = camera_rig.get_view_yaw()
