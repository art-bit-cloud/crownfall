class_name ThrownBottle
extends Node3D
## The empty bottle flies from the hand and breaks on the floor.

const FALL: float = 11.0
const SPEED: float = 3.4
const LONGEST: float = 1.6
const SHARDS: Color = Color(0.72, 0.95, 0.90)

var _effects: Effects
var _speed: Vector3
var _floor: float
var _age: float = 0.0


static func throw(effects: Effects, from: Transform3D, way: Vector3) -> void:
	var flying: ThrownBottle = ThrownBottle.new()
	flying._effects = effects
	flying._speed = way * SPEED
	flying._floor = effects.ground(from.origin).y + 0.06
	var bottle: PotionBottle = PotionBottle.new()
	bottle.fill(0.0)
	flying.add_child(bottle)
	effects.add_child(flying)
	flying.global_transform = from.orthonormalized()


func _process(delta: float) -> void:
	_age += delta
	_speed.y -= FALL * delta
	global_position += _speed * delta
	rotate_object_local(Vector3.RIGHT, 13.0 * delta)
	if global_position.y <= _floor or _age > LONGEST:
		_break()


func _break() -> void:
	var shards: CPUParticles3D = MightFlight.sparks(Settings.amount(14), 0.45, SHARDS)
	shards.one_shot = true
	shards.explosiveness = 0.95
	shards.direction = Vector3.UP
	shards.spread = 70.0
	shards.gravity = Vector3.DOWN * 9.0
	shards.initial_velocity_min = 1.2
	shards.initial_velocity_max = 2.8
	shards.scale_amount_min = 0.35
	shards.scale_amount_max = 0.7
	_effects.add_child(shards)
	shards.global_position = global_position
	shards.emitting = true
	shards.finished.connect(shards.queue_free)
	_effects.play_at(&"guard_break", global_position, 1.9, 0.0, -13.0)
	queue_free()
