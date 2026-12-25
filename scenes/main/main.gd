class_name Main
extends Node3D

@onready var arena: Arena = $World/Arena
@onready var player: Player = $World/Arena/Player
@onready var camera_rig: CameraRig = $CameraRig
@onready var camera: Camera3D = $CameraRig/Camera3D
@onready var hud: Hud = $GUI/Hud
@onready var inventory_screen: InventoryScreen = $GUI/InventoryScreen
@onready var pause_menu: PauseMenu = $GUI/PauseMenu

var _mouse: Vector2 = Vector2.ZERO


func _ready() -> void:
	HitStop.clear()
	Engine.time_scale = 1.0
	Input.ignore_joypad_on_unfocused_application = true
	arena.set_camera(camera)
	camera_rig.follow(player)
	camera_rig.mode_changed.connect(func(_mode: CameraRig.Mode) -> void: _update_mouse())
	player.landed_hit.connect(func(heavy: bool) -> void: camera_rig.shake(0.12 if heavy else 0.04))
	player.was_hit.connect(func(heavy: bool) -> void: camera_rig.shake(0.35 if heavy else 0.2))
	arena.effects.shook.connect(camera_rig.shake)
	hud.setup(player, arena)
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
	player.aim_direction = _mouse_direction()


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = (event as InputEventMouse).position


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"equip") and not get_tree().paused:
		hud.equip_card()


## The free camera captures the mouse to turn; the view from above uses it to aim.
func _update_mouse() -> void:
	_mouse = get_viewport().get_mouse_position()
	if get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif camera_rig.mode == CameraRig.Mode.THIRD_PERSON:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED


func _mouse_direction() -> Vector3:
	if camera_rig.mode != CameraRig.Mode.TOP_DOWN or Settings.using_controller:
		return Vector3.ZERO
	var ground: Plane = Plane(Vector3.UP, player.global_position.y)
	var point: Variant = ground.intersects_ray(camera.project_ray_origin(_mouse), camera.project_ray_normal(_mouse))
	if point == null:
		return Vector3.ZERO
	var direction: Vector3 = (point as Vector3) - player.global_position
	direction.y = 0.0
	return direction.normalized() if direction.length() > 0.3 else Vector3.ZERO
