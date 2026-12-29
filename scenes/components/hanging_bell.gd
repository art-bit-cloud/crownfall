class_name HangingBell
extends Node3D
## A bell that hangs from its ring inside a frame and swings around its X axis: gravity, the pulls of the hand and the air.
## It stays level with the world while the staff leans, and hits the end of its way with a small bounce.

const STEP: float = 1.0 / 120.0
const GRAVITY: float = 9.8
## From the ring to where the weight is, and how fast it calms down.
const ARM: float = 0.17
const AIR: float = 1.5
## How far it swings from the line of the staff, in radians. A real one would turn over in the blows.
const MOST: float = 0.95
const TELEPORT: float = 1.5
const HARDEST: float = 90.0

var _angle: float = 0.0
var _speed: float = 0.0
var _place: Vector3 = Vector3.INF
var _pace: Vector3 = Vector3.ZERO
var _left: float = 0.0


func _process(delta: float) -> void:
	if HitStop.is_active() or delta <= 0.0:
		return
	var frame: Node3D = get_parent() as Node3D
	var turn: Basis = frame.global_basis.orthonormalized()
	var at: Vector3 = global_position
	if _place == Vector3.INF or _place.distance_to(at) > TELEPORT:
		_place = at
		_pace = Vector3.ZERO
	var pace: Vector3 = (at - _place) / delta
	var pull: Vector3 = Vector3(0.0, -GRAVITY, 0.0) - ((pace - _pace) / delta).limit_length(HARDEST)
	_place = at
	_pace = _pace.lerp(pace, 1.0 - exp(-40.0 * delta))
	# seen from the staff, that points to -Z: the bell hangs to +Z and swings to its Y
	var down: float = pull.dot(turn.z)
	var aside: float = pull.dot(turn.y)
	_left = minf(_left + delta, 0.05)
	while _left >= STEP:
		_left -= STEP
		_speed += (aside * cos(_angle) - down * sin(_angle)) / ARM * STEP
		_speed *= exp(-AIR * STEP)
		_angle += _speed * STEP
		if absf(_angle) > MOST:
			_angle = signf(_angle) * MOST
			_speed *= -0.35
	rotation.x = -_angle
