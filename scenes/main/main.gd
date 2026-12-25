class_name Main
extends Node3D

@onready var arena: Arena = $World/Arena
@onready var player: Player = $World/Arena/Player
@onready var camera_rig: CameraRig = $CameraRig
@onready var camera: Camera3D = $CameraRig/Camera3D
@onready var hud: Hud = $GUI/Hud
@onready var inventory_screen: InventoryScreen = $GUI/InventoryScreen
@onready var pause_menu: PauseMenu = $GUI/PauseMenu
@onready var music: Music = $Music


func _ready() -> void:
	HitStop.clear()
	Engine.time_scale = 1.0
	Input.ignore_joypad_on_unfocused_application = true
	arena.set_camera(camera)
	camera_rig.follow(player)
	player.landed_hit.connect(func(heavy: bool) -> void: camera_rig.shake(0.12 if heavy else 0.04))
	player.was_hit.connect(func(heavy: bool) -> void: camera_rig.shake(0.35 if heavy else 0.2))
	arena.effects.shook.connect(camera_rig.shake)
	hud.setup(player, arena)
	music.follow(arena)
	get_viewport().gui_focus_changed.connect(func(_control: Control) -> void: arena.effects.play(&"ui_move"))
	if Bench.is_wanted():
		var bench: Bench = Bench.new()
		bench.arena = arena
		add_child(bench)
	inventory_screen.effects = arena.effects
	pause_menu.toggled.connect(_update_mouse)
	inventory_screen.toggled.connect(_update_mouse)
	_update_mouse()


func _physics_process(_delta: float) -> void:
	HitStop.advance()
	player.view_yaw = camera_rig.get_view_yaw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"equip") and not get_tree().paused:
		hud.equip_card()


## The camera turns with the mouse, so the game keeps it.
func _update_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if get_tree().paused else Input.MOUSE_MODE_CAPTURED
