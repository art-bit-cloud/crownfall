class_name CameraRig
extends Node3D
## Third person camera. With the aim locked, it turns by itself to keep the target ahead of the hero.
## Runs in _process and follows the interpolated player, so it stays smooth above 60 Hz.
## Casts its own shape because SpringArm3D only updates the distance on physics ticks.

## Only the ground and the big things push the camera. It passes over low ones and over the border of the map.
const CAMERA_LAYER: int = 64
const PIVOT_HEIGHT: float = 1.3
const CAMERA_RADIUS: float = 0.25
## Meters per second to move away again after a wall. Coming near is immediate.
const BACK_OFF_SPEED: float = 4.0
## How fast it comes near when something is about to cover the hero, with soft_radius.
## How fast it goes after a hero that appeared in another place.
const SLIP_RATE: float = 5.0
const SOFT_RATE: float = 9.0
## Nearer than this, only a real touch counts.
const SOFT_NEAREST: float = 1.6
## With less room than this behind the hero, the camera climbs over him: nearer, the sword or the wings would cover the picture.
const ROOM: float = 2.6
const LIFT_STEP: float = deg_to_rad(5.0)
const STEEPEST: float = deg_to_rad(-84.0)
const LIFT_RATE: float = 7.0
const LIFT_BACK_RATE: float = 3.0
## Part of the climb that the lens gives back, to go on seeing what is ahead.
const LIFT_AHEAD: float = 0.4
## Room that a new view looks for, before it accepts the direction that was asked.
const OPEN_ROOM: float = 5.0
const LOCK_TURN: float = 7.0
## With the aim locked, a view steeper than this rises until the target fits in the picture.
const LOCK_PITCH: float = deg_to_rad(-23.0)

@export var distance: float = 7.0
@export_range(-60.0, -15.0) var start_pitch: float = -35.0
@export var mouse_sensitivity: float = 0.003
@export var stick_speed: float = 3.0
## Above zero, the camera feels this far around it and comes near before a pillar covers the hero. Zero: only when it touches.
@export var soft_radius: float = 0.0

## With two heroes: how near the camera may be, how much it goes away for each metre between them, and how fast.
const DUO_NEAREST: float = 8.0
const DUO_BASE: float = 5.5
const DUO_SPREAD: float = 0.72
const DUO_RATE: float = 6.0
const DUO_WIDEST: float = 95.0
const DUO_BACK_OFF: float = 18.0
const DUO_JUMP: float = 7.0
const DUO_PITCH: float = deg_to_rad(-20.0)
const DUO_MOUSE: float = 0.6

var target: Player
var _reach: float = 7.0
## The angle of the lens with room behind it. 0 until the first picture of the two.
var _lens: float = 0.0
var _middle: Vector3 = Vector3.INF

var _yaw: float = 0.0
var _pitch: float = 0.0
var _shake: float = 0.0
var _lift: float = 0.0
var _query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_pitch = deg_to_rad(start_pitch)
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = CAMERA_RADIUS
	_query.shape = shape
	_query.collision_mask = CAMERA_LAYER


func _process(delta: float) -> void:
	if target == null or not target.has_controls:
		return
	var stick: Vector2 = Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	_look(stick * stick_speed * delta)
	if _aimer() != null:
		_turn_to_lock(delta)
	_measure(delta)
	var lift: float = _needed_lift()
	_lift = lerpf(_lift, lift, 1.0 - exp(-(LIFT_RATE if lift > _lift else LIFT_BACK_RATE) * delta))
	for who: Player in Duo.heroes(target):
		who.camera_slip *= exp(-SLIP_RATE * delta)
	_place()
	var free: float = _free_distance()
	var soft: float = _free_distance(soft_radius) if soft_radius > 0.0 else free
	if soft < SOFT_NEAREST:
		soft = free
	if soft < _camera.position.z:
		soft = lerpf(_camera.position.z, soft, 1.0 - exp(-SOFT_RATE * delta))
	_camera.position.z = minf(minf(free, soft), _camera.position.z + (DUO_BACK_OFF if _is_duo() else BACK_OFF_SPEED) * delta)
	if _is_duo():
		_open_lens(delta)
	_shake = move_toward(_shake, 0.0, delta * 1.6)
	_camera.h_offset = randf_range(-_shake, _shake)
	_camera.v_offset = randf_range(-_shake, _shake)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and target != null and target.has_controls:
		_look((event as InputEventMouseMotion).screen_relative * mouse_sensitivity * (DUO_MOUSE if _is_duo() else 1.0))


func _is_duo() -> bool:
	return Duo.is_here() and target == Duo.lead


## Who has the aim locked. The first one comes first.
func _aimer() -> Player:
	for who: Player in Duo.heroes(target):
		if who.has_lock():
			return who
	return null


## The point between the two, and the distance that keeps both in the picture.
func _measure(delta: float) -> void:
	if not _is_duo():
		_reach = distance
		_middle = Vector3.INF
		return
	var a: Vector3 = Duo.lead.get_global_transform_interpolated().origin + Duo.lead.camera_slip
	var b: Vector3 = Duo.partner.get_global_transform_interpolated().origin + Duo.partner.camera_slip
	var goal: Vector3 = (a + b) * 0.5
	# from the higher one, so that stairs do not come between them and the lens
	goal.y = maxf(a.y, b.y)
	var wanted: float = maxf(DUO_NEAREST, DUO_BASE + a.distance_to(b) * DUO_SPREAD)
	var is_new: bool = _middle == Vector3.INF or _middle.distance_to(goal) > DUO_JUMP or delta <= 0.0
	_middle = goal if is_new else _middle.lerp(goal, 1.0 - exp(-DUO_RATE * 1.6 * delta))
	_reach = wanted if is_new else lerpf(_reach, wanted, 1.0 - exp(-DUO_RATE * delta))


func follow(player: Player) -> void:
	target = player
	_measure(0.0)
	_lift = _needed_lift()
	_place()
	_camera.position.z = _free_distance()


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount * Settings.shake)


func look_to(direction: Vector3, pitch: float = start_pitch) -> void:
	_yaw = ViewMath.facing_yaw(direction)
	_pitch = deg_to_rad(pitch)
	_measure(0.0)
	if _is_duo():
		_pitch = minf(_pitch, DUO_PITCH)
	_lift = _needed_lift()
	_place()
	_camera.position.z = _free_distance()


## The same, but turned to the side as little as it takes to have room behind the hero.
func look_to_open(direction: Vector3, pitch: float = start_pitch) -> void:
	var best: Vector3 = direction
	var most: float = 0.0
	_pitch = deg_to_rad(pitch)
	_lift = 0.0
	for i: int in 13:
		var turned: Vector3 = direction.rotated(Vector3.UP, deg_to_rad(10.0) * ceilf(i / 2.0) * (1.0 if i % 2 == 1 else -1.0))
		_yaw = ViewMath.facing_yaw(turned)
		_place()
		var free: float = _free_distance()
		if free > most + 0.1:
			most = free
			best = turned
		if free >= OPEN_ROOM:
			break
	look_to(best, pitch)


func get_view_yaw() -> float:
	return _yaw


## While the aim is locked, the player only tilts the camera.
func _look(amount: Vector2) -> void:
	if target == null or _aimer() == null:
		_yaw = wrapf(_yaw - amount.x, -PI, PI)
	_pitch = ViewMath.clamp_pitch(_pitch - amount.y)


## Slower with the target very near, where one step would swing the whole view.
func _turn_to_lock(delta: float) -> void:
	var from: Vector3 = _middle if _is_duo() and _middle != Vector3.INF else target.get_global_transform_interpolated().origin
	var way: Vector3 = _aimer().locked.get_global_transform_interpolated().origin - from
	var rate: float = LOCK_TURN * clampf((Vector2(way.x, way.z).length() - 0.5) / 3.0, 0.0, 1.0)
	_yaw = lerp_angle(_yaw, ViewMath.facing_yaw(way), 1.0 - exp(-rate * delta))
	if _pitch < LOCK_PITCH:
		_pitch = lerpf(_pitch, LOCK_PITCH, 1.0 - exp(-4.0 * delta))


## Against a wall there is no room to go back: the lens opens instead, so that both stay in the picture.
func _open_lens(delta: float) -> void:
	if _lens == 0.0:
		_lens = _camera.fov
	var lack: float = maxf(_reach / maxf(_camera.position.z, 1.0), 1.0)
	var wanted: float = minf(rad_to_deg(atan(tan(deg_to_rad(_lens) * 0.5) * lack)) * 2.0, DUO_WIDEST)
	_camera.fov = lerpf(_camera.fov, wanted, 1.0 - exp(-DUO_RATE * delta))


func _place() -> void:
	rotation = Vector3(maxf(_pitch - _lift, minf(_pitch, STEEPEST)), _yaw, 0.0)
	_camera.rotation.x = (_pitch - rotation.x) * (0.0 if _is_duo() else LIFT_AHEAD)
	if _is_duo() and _middle != Vector3.INF:
		position = _middle + Vector3.UP * PIVOT_HEIGHT
	elif target.is_inside_tree():
		position = target.get_global_transform_interpolated().origin + Vector3.UP * PIVOT_HEIGHT + target.camera_slip


## How much higher the camera has to be to keep its room. Zero in the open.
func _needed_lift() -> float:
	var now: float = _lift
	var best: float = 0.0
	var most: float = 0.0
	var lift: float = 0.0
	while lift <= maxf(_pitch - STEEPEST, 0.0):
		_lift = lift
		_place()
		var free: float = _free_distance()
		if free > most + 0.1:
			most = free
			best = lift
		if free >= (_reach * 0.85 if _is_duo() else minf(ROOM, distance)):
			break
		lift += LIFT_STEP
	_lift = now
	return best


## The whole distance, or less when the world is in the way.
func _free_distance(radius: float = CAMERA_RADIUS) -> float:
	(_query.shape as SphereShape3D).radius = radius
	_query.transform = Transform3D(Basis.IDENTITY, global_position)
	_query.motion = global_basis.z * _reach
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	# something solid may stand between the two: then the camera looks over it
	if _is_duo() and not space.intersect_shape(_query, 1).is_empty():
		return _reach
	return _reach * space.cast_motion(_query)[0]
