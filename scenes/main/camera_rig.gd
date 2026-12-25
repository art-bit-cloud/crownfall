class_name CameraRig
extends Node3D
## Two switchable cameras: high free third person and fixed view from above.
## Runs in _process and follows the interpolated player, so it stays smooth above 60 Hz.
## Casts its own shape because SpringArm3D only updates the distance on physics ticks.

signal mode_changed(mode: Mode)

enum Mode { THIRD_PERSON, TOP_DOWN }

const WORLD_LAYER: int = 1
const PIVOT_HEIGHT: float = 1.3
const CAMERA_RADIUS: float = 0.25

@export_group("Third person")
@export var third_distance: float = 7.0
@export_range(-60.0, -15.0) var third_start_pitch: float = -35.0
@export var mouse_sensitivity: float = 0.003
@export var stick_speed: float = 3.0
@export_group("Top down")
@export var top_distance: float = 12.0
@export_range(-89.0, -30.0) var top_pitch: float = -55.0

## The fixed view is provisional until the camera is chosen.
@export var mode: Mode = Mode.TOP_DOWN
var target: Player

var _free_yaw: float = 0.0
var _free_pitch: float = 0.0
var _shake: float = 0.0
var _query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_free_pitch = deg_to_rad(third_start_pitch)
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = CAMERA_RADIUS
	_query.shape = shape
	_query.collision_mask = WORLD_LAYER
	set_mode(mode)


func _process(delta: float) -> void:
	if target == null:
		return
	if mode == Mode.THIRD_PERSON:
		var stick: Vector2 = Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
		_look(stick * stick_speed * delta)
	_apply()
	_shake = move_toward(_shake, 0.0, delta * 1.6)
	_camera.h_offset = randf_range(-_shake, _shake)
	_camera.v_offset = randf_range(-_shake, _shake)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"camera_toggle"):
		set_mode(Mode.TOP_DOWN if mode == Mode.THIRD_PERSON else Mode.THIRD_PERSON)
	elif event is InputEventMouseMotion and mode == Mode.THIRD_PERSON:
		_look((event as InputEventMouseMotion).screen_relative * mouse_sensitivity)


func follow(player: Player) -> void:
	target = player
	_apply()


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func set_mode(new_mode: Mode) -> void:
	mode = new_mode
	_apply()
	mode_changed.emit(mode)


func get_view_yaw() -> float:
	return _free_yaw if mode == Mode.THIRD_PERSON else 0.0


func _look(amount: Vector2) -> void:
	_free_yaw = wrapf(_free_yaw - amount.x, -PI, PI)
	_free_pitch = ViewMath.clamp_pitch(_free_pitch - amount.y)


func _apply() -> void:
	var pitch: float = _free_pitch if mode == Mode.THIRD_PERSON else deg_to_rad(top_pitch)
	rotation = Vector3(pitch, get_view_yaw(), 0.0)
	if target != null and target.is_inside_tree():
		position = target.get_global_transform_interpolated().origin + Vector3.UP * PIVOT_HEIGHT
	_camera.position.z = _free_distance() if mode == Mode.THIRD_PERSON else top_distance


## Third person distance, shortened when the world is in the way.
func _free_distance() -> float:
	_query.transform = Transform3D(Basis.IDENTITY, global_position)
	_query.motion = global_basis.z * third_distance
	return third_distance * get_world_3d().direct_space_state.cast_motion(_query)[0]
