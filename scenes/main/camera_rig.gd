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
## With the aim on who flies: the camera goes low and away, the lens looks up as much as it takes, and the view only turns
## when the target leaves the middle of the picture, or else it would go round with it.
const SKY_PITCH: float = deg_to_rad(-8.0)
const SKY_FAR: float = 7.5
const SKY_FREE: float = deg_to_rad(14.0)
const SKY_TURN: float = 7.0
const SKY_RATE: float = 4.0
## Room over the target, and how high the middle of the picture may go before the hero leaves it.
const SKY_ROOM: float = deg_to_rad(8.0)
const SKY_MOST: float = deg_to_rad(17.0)
## Degrees that the lens opens when that is not enough, with who flies almost over the hero.
const SKY_WIDE: float = 21.0
## Where the lens points when a rite asks to see what comes from above.
const GAZE_PITCH: float = deg_to_rad(-15.0)
## Without the lock, how much more he can look up while somebody flies near.
const SKY_LOOK: float = deg_to_rad(30.0)
const ZOOM_STEP: float = 0.5
const ZOOM_RATE: float = 10.0
## The shake is a wave, not a new place at each frame, that looked like a stutter.
const SHAKE_SHARE: float = 0.6
const SHAKE_WAVE: Vector2 = Vector2(58.0, 83.0)
## High above the square (OverheadView): a narrow lens from far away, almost without perspective.
const HIGH_YAW: float = deg_to_rad(-32.0)
const HIGH_PITCH: float = deg_to_rad(-48.0)
const HIGH_FOV: float = 26.0
const HIGH_NEAREST: float = 42.0
const HIGH_FAREST: float = 78.0
const HIGH_STEP: float = 6.0
const HIGH_START: float = 60.0
const RISE_SECONDS: float = 0.9
## Notches past the last one of the zoom, without a rest between them, before the camera climbs.
const NOTCHES: int = 3
const NOTCH_REST: float = 0.8

@export var distance: float = 7.0
@export_range(-60.0, -15.0) var start_pitch: float = -35.0
@export var mouse_sensitivity: float = 0.003
@export var stick_speed: float = 3.0
## Above zero, the camera feels this far around it and comes near before a pillar covers the hero. Zero: only when it touches.
@export var soft_radius: float = 0.0
## With the aim locked, a view steeper than this rises until the target fits in the picture.
@export_range(-60.0, -5.0) var lock_pitch: float = -23.0
## Degrees that the lens looks above the hero, for the places with a horizon. He goes down in the picture.
@export_range(0.0, 12.0) var lens_up: float = 0.0

## The wheel went past the last notch, or came back from above.
signal rise_wanted
signal fall_wanted

var target: Player
## Only the square can be seen from above.
var can_rise: bool = false
var is_high: bool = false
## How far the view from above is from the hero.
var pan: Vector3 = Vector3.ZERO

var _yaw: float = 0.0
var _pitch: float = 0.0
var _shake: float = 0.0
var _shake_time: float = 0.0
var _lift: float = 0.0
## Distance in use: the one of the place plus the zoom of the player.
var _far: float = 7.0
## From 0, behind the hero, to 1, high above him.
var _rise: float = 0.0
var _high_far: float = HIGH_START
var _high_goal: float = HIGH_START
## How much the lens looks up to who flies: by itself, and by the hand of who plays.
var _up: float = 0.0
var _free_up: float = 0.0
var _wide: float = 0.0
var _sky: Enemy
var _notches: int = 0
var _notch_time: float = 0.0
## Where the lens is behind the hero, while the picture is from above.
var _low: Transform3D
var _low_fov: float = 60.0
var _query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_pitch = deg_to_rad(start_pitch)
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = CAMERA_RADIUS
	_query.shape = shape
	_query.collision_mask = CAMERA_LAYER
	_low_fov = _camera.fov


func _process(delta: float) -> void:
	if target == null or not target.has_controls:
		return
	_notch_time = maxf(_notch_time - delta, 0.0)
	if _rise > 0.0:
		_camera.transform = _low
	var stick: Vector2 = Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	_sky = target.sky_foe()
	_look(stick * stick_speed * delta)
	if target.has_lock():
		_turn_to_lock(delta)
	var lift: float = _needed_lift()
	_lift = lerpf(_lift, lift, 1.0 - exp(-(LIFT_RATE if lift > _lift else LIFT_BACK_RATE) * delta))
	target.camera_slip *= exp(-SLIP_RATE * delta)
	_look_at_sky(delta)
	var far: float = distance + Settings.zoom
	_far = lerpf(_far, maxf(far, SKY_FAR) if _is_sky_locked() else far, 1.0 - exp(-ZOOM_RATE * delta))
	_place()
	var free: float = _free_distance()
	var soft: float = _free_distance(soft_radius) if soft_radius > 0.0 else free
	if soft < SOFT_NEAREST:
		soft = free
	if soft < _camera.position.z:
		soft = lerpf(_camera.position.z, soft, 1.0 - exp(-SOFT_RATE * delta))
	_camera.position.z = minf(minf(free, soft), _camera.position.z + BACK_OFF_SPEED * delta)
	_shake = move_toward(_shake, 0.0, delta * 1.6)
	_shake_time = _shake_time + delta if _shake > 0.0 else 0.0
	_camera.h_offset = sin(_shake_time * SHAKE_WAVE.x) * _shake * SHAKE_SHARE
	_camera.v_offset = sin(_shake_time * SHAKE_WAVE.y) * _shake * SHAKE_SHARE
	_climb(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and target != null and target.has_controls:
		_look((event as InputEventMouseMotion).screen_relative * mouse_sensitivity)
	elif is_high and target != null and target.has_controls and event is InputEventMouseButton:
		_wheel_above(int(event.is_action_pressed(&"zoom_out")) - int(event.is_action_pressed(&"zoom_in")))
	elif target != null and target.has_controls and not (event is InputEventMouseButton and target.has_lock()):
		# With the aim locked, the wheel changes the target.
		var steps: int = int(event.is_action_pressed(&"zoom_out")) - int(event.is_action_pressed(&"zoom_in"))
		if event is InputEventJoypadButton and Input.is_action_pressed(&"pad_shift"):
			steps = int(event.is_action_pressed(&"next_amulet")) - int(event.is_action_pressed(&"next_weapon"))
		if steps != 0:
			if event is InputEventMouseButton:
				_count_notch(steps)
			Settings.change_zoom(steps * ZOOM_STEP)


func _count_notch(steps: int) -> void:
	if not can_rise or steps < 0 or Settings.zoom < Settings.ZOOM_FAR:
		_notches = 0
		return
	_notches = _notches + 1 if _notch_time > 0.0 else 1
	_notch_time = NOTCH_REST
	if _notches >= NOTCHES:
		_notches = 0
		rise_wanted.emit()


func _wheel_above(steps: int) -> void:
	if steps < 0 and _high_goal <= HIGH_NEAREST:
		fall_wanted.emit()
	else:
		_high_goal = clampf(_high_goal + steps * HIGH_STEP, HIGH_NEAREST, HIGH_FAREST)


func rise() -> void:
	is_high = true
	pan = Vector3.ZERO
	_high_goal = HIGH_START
	_high_far = HIGH_START


## From what is seen to the lens, high above.
func high_way() -> Vector3:
	return Basis.from_euler(Vector3(HIGH_PITCH, HIGH_YAW, 0.0)).z


## Back behind the hero, wherever he looks now.
func fall(at_once: bool = false) -> void:
	if is_high and target != null:
		_yaw = ViewMath.facing_yaw(target.get_facing())
	is_high = false
	if at_once and _rise > 0.0:
		_rise = 0.0
		_camera.transform = _low
		_camera.fov = _low_fov


## The last thing of the frame: from the place behind the hero towards the one above him.
func _climb(delta: float) -> void:
	_rise = move_toward(_rise, 1.0 if is_high else 0.0, delta / RISE_SECONDS)
	_low = _camera.transform
	if _rise <= 0.0:
		_camera.fov = _low_fov + _wide
		return
	_high_far = lerpf(_high_far, _high_goal, 1.0 - exp(-ZOOM_RATE * delta))
	var share: float = smoothstep(0.0, 1.0, _rise)
	var turned: Basis = Basis.from_euler(Vector3(HIGH_PITCH, HIGH_YAW, 0.0))
	var above: Transform3D = Transform3D(turned, position + pan + turned.z * _high_far)
	_camera.global_transform = _camera.global_transform.interpolate_with(above, share)
	_camera.fov = lerpf(_low_fov, HIGH_FOV, share)


func follow(player: Player) -> void:
	target = player
	_far = distance + Settings.zoom
	_lift = _needed_lift()
	_place()
	_camera.position.z = _free_distance()


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount * Settings.shake)


func look_to(direction: Vector3, pitch: float = start_pitch) -> void:
	_yaw = ViewMath.facing_yaw(direction)
	_pitch = deg_to_rad(pitch)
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
	return HIGH_YAW if is_high else _yaw


## While the aim is locked, the player only tilts the camera.
func _look(amount: Vector2) -> void:
	if is_high:
		return
	if target == null or not target.has_lock():
		_yaw = wrapf(_yaw - amount.x, -PI, PI)
	if _is_sky_locked():
		return
	var wanted: float = _pitch + _free_up - amount.y
	_pitch = ViewMath.clamp_pitch(wanted)
	_free_up = clampf(wanted - _pitch, 0.0, SKY_LOOK) if is_instance_valid(_sky) else 0.0


func _is_sky_locked() -> bool:
	return target != null and target.has_lock() and target.locked.is_over(target.global_position)


## The lens goes up only as far as it takes to have who flies in the picture.
func _look_at_sky(delta: float) -> void:
	var goal: float = 0.0
	var wide: float = 0.0
	if _is_sky_locked():
		var way: Vector3 = target.locked.get_global_transform_interpolated().origin + Vector3.UP * target.locked.data.height * 0.6 - _camera.global_position
		var middle: float = atan2(way.y, Vector2(way.x, way.z).length()) - deg_to_rad(_low_fov) * 0.5 + SKY_ROOM
		wide = clampf(rad_to_deg(middle - SKY_MOST) * 2.0, 0.0, SKY_WIDE)
		goal = maxf(minf(middle, SKY_MOST) - rotation.x - deg_to_rad(lens_up), 0.0)
	elif Engine.get_physics_frames() < target.gaze_until:
		goal = maxf(GAZE_PITCH - rotation.x - deg_to_rad(lens_up), 0.0)
	if goal > 0.0 or not is_instance_valid(_sky):
		_free_up = lerpf(_free_up, 0.0, 1.0 - exp(-SKY_RATE * delta))
	_wide = lerpf(_wide, wide, 1.0 - exp(-SKY_RATE * delta))
	_up = lerpf(_up, goal, 1.0 - exp(-SKY_RATE * delta))


## Slower with the target very near, where one step would swing the whole view.
func _turn_to_lock(delta: float) -> void:
	var way: Vector3 = target.locked.get_global_transform_interpolated().origin - target.get_global_transform_interpolated().origin
	var in_sky: bool = _is_sky_locked()
	var rate: float = (SKY_TURN if in_sky else LOCK_TURN) * clampf((Vector2(way.x, way.z).length() - (0.0 if in_sky else 0.5)) / 3.0, 0.0, 1.0)
	var off: float = angle_difference(_yaw, ViewMath.facing_yaw(way))
	if in_sky:
		off = signf(off) * maxf(absf(off) - SKY_FREE, 0.0)
	_yaw = wrapf(_yaw + off * (1.0 - exp(-rate * delta)), -PI, PI)
	var highest: float = SKY_PITCH if in_sky else deg_to_rad(lock_pitch)
	if _pitch < highest:
		_pitch = lerpf(_pitch, highest, 1.0 - exp(-4.0 * delta))


func _place() -> void:
	rotation = Vector3(maxf(_pitch - _lift, minf(_pitch, STEEPEST)), _yaw, 0.0)
	_camera.rotation.x = (_pitch - rotation.x) * LIFT_AHEAD + deg_to_rad(lens_up) + _up + _free_up
	if target.is_inside_tree():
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
		if free >= minf(ROOM, _far):
			break
		lift += LIFT_STEP
	_lift = now
	return best


## The whole distance, or less when the world is in the way.
func _free_distance(radius: float = CAMERA_RADIUS) -> float:
	(_query.shape as SphereShape3D).radius = radius
	_query.transform = Transform3D(Basis.IDENTITY, global_position)
	_query.motion = global_basis.z * _far
	return _far * get_world_3d().direct_space_state.cast_motion(_query)[0]
