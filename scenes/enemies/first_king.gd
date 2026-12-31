class_name FirstKing
extends King
## The king of the throne in the court, for now without a name and without a word. He waits seated, comes down when the hero is near and
## fights as the king of the hunts does, weaker, because the hero has only just begun.

enum Act { SIT, RISE, STAND, FIGHT }

const GET_UP_TICKS: int = 56
const WALK_SPEED: float = 2.3
## How far ahead of the seat he stands up.
const AHEAD: float = 1.15

var act: Act = Act.SIT

var _ticks: int = 0
var _seat: Vector3
## Where his feet go, from the step of the throne to the floor.
var _path_down: PackedVector3Array = []
var _next: int = 0
var _pose: SeatPose = SeatPose.new()


func _init() -> void:
	is_announced = false
	title = &""


func _enter() -> void:
	visual.position.y = 0.0
	visual.play(&"idle")
	visual.skeleton().add_child(_pose)
	hurtbox.invulnerable = true
	collision_layer = 0


## seat: where his feet would be if he stood where he sits. way: the points down to the floor, the first one beside the seat.
func sit(seat: Vector3, ahead: Vector3, way: PackedVector3Array) -> void:
	_seat = seat
	_path_down = way
	global_position = seat
	visual.rotation.y = ViewMath.facing_yaw(ahead)
	reset_physics_interpolation()


func rise() -> void:
	if act == Act.SIT:
		act = Act.RISE
		_ticks = 0


func is_ready() -> bool:
	return act == Act.STAND or act == Act.FIGHT


## On the floor at once, for who skips the scene.
func stand_there() -> void:
	act = Act.STAND
	_ticks = ROAR_TICKS
	_pose.amount = 0.0
	global_position = _path_down[-1]
	reset_physics_interpolation()
	visual.play(&"idle", 0, 0.0)


func roar() -> void:
	_ticks = 0
	visual.play(&"roar", ROAR_TICKS)
	effects.play(&"king_roar")
	effects.quake(global_position, 2.0)


func begin_fight() -> void:
	act = Act.FIGHT
	_pose.amount = 0.0
	hurtbox.invulnerable = false
	collision_layer = _body_layer
	_change_state(State.CHASE)


func _physics_process(delta: float) -> void:
	if act == Act.FIGHT:
		super(delta)
		return
	_ticks += 1
	if act != Act.RISE:
		return
	if _ticks <= GET_UP_TICKS:
		var share: float = float(_ticks) / GET_UP_TICKS
		_pose.amount = 1.0 - smoothstep(0.1, 1.0, share)
		global_position = _seat.lerp(_path_down[0], smoothstep(0.15, 1.0, share))
		if _ticks == GET_UP_TICKS:
			_pose.amount = 0.0
			_next = 1
			visual.play(&"walk", 0, 0.25)
		return
	if _next >= _path_down.size():
		act = Act.STAND
		roar()
		return
	global_position = global_position.move_toward(_path_down[_next], WALK_SPEED * delta)
	if global_position.is_equal_approx(_path_down[_next]):
		_next += 1
