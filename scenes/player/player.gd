class_name Player
extends CharacterBody3D

@export var speed: float = 6.0
@export var acceleration: float = 80.0
@export var turn_speed: float = 22.0

## Yaw of the active camera. Main sets it every tick.
var view_yaw: float = 0.0

@onready var _visual: Node3D = $Visual


func _physics_process(delta: float) -> void:
	var input: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var direction: Vector3 = ViewMath.ground_direction(input, view_yaw)
	var ground: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(direction * speed, acceleration * delta)
	velocity = Vector3(ground.x, velocity.y, ground.z)
	if not is_on_floor():
		velocity += get_gravity() * delta
	if not direction.is_zero_approx():
		_visual.rotation.y = rotate_toward(_visual.rotation.y, ViewMath.facing_yaw(direction), turn_speed * delta)
	move_and_slide()


func get_facing() -> Vector3:
	return -_visual.global_basis.z
