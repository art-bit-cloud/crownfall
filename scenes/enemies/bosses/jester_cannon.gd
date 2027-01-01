class_name JesterCannon
extends Node3D
## The cannon that comes out of the smoke with the king inside. It looks for the hero while the drum plays, stops an instant, and shoots him.

const MODEL: PackedScene = preload("res://assets/models/circus/cannon.glb")
const SIZE: float = 2.6
## How high the mouth is, and how far ahead of the middle.
const MOUTH: Vector3 = Vector3(0.0, 1.05, 1.0)
const STAYS: int = 70

var _target: Node3D
var _effects: Effects
var _body: Node3D
var _light: OmniLight3D = OmniLight3D.new()
var _ticks: int = 0
var _shot_at: int = -1
var is_locked: bool = false


static func make() -> Node3D:
	var piece: Node3D = MODEL.instantiate()
	piece.scale = Vector3.ONE * SIZE
	piece.position.y = 0.34 * SIZE
	return piece


func setup(target: Node3D, effects: Effects) -> void:
	_target = target
	_effects = effects


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	_body.add_child(make())
	_light.light_color = Color(1.0, 0.5, 0.2)
	_light.light_energy = 0.0
	_light.omni_range = 6.0
	_light.position = MOUTH
	_body.add_child(_light)
	_aim(1.0)
	reset_physics_interpolation()


## Where it looks, flat.
func way() -> Vector3:
	return Vector3(sin(rotation.y), 0.0, cos(rotation.y))


func mouth() -> Vector3:
	return global_transform * MOUTH


func _aim(share: float) -> void:
	if is_instance_valid(_target):
		var to: Vector3 = _target.global_position - global_position
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), share)


func fire() -> void:
	_shot_at = _ticks
	_light.light_energy = 14.0
	_effects.shadow_puff(mouth(), 16)
	_effects.coal_burst(mouth())


func _physics_process(_delta: float) -> void:
	if HitStop.is_active():
		return
	_ticks += 1
	_body.scale = Vector3.ONE * minf(_ticks / 9.0, 1.0) * (1.0 + 0.14 * exp(-_ticks * 0.09) * sin(_ticks * 0.5))
	if _shot_at < 0:
		if not is_locked:
			_aim(0.16)
		_light.light_energy = minf(_light.light_energy + 0.03, 3.0)
		_body.position = Vector3(sin(_ticks * 2.3), 0.0, 0.0) * 0.012 * minf(_ticks / 40.0, 1.0)
		if _ticks > 400:
			queue_free()
		return
	var past: float = _ticks - _shot_at
	_body.position.z = -0.9 * exp(-past * 0.07) * minf(past / 3.0, 1.0)
	_light.light_energy = move_toward(_light.light_energy, 0.0, 0.8)
	if past > STAYS:
		_effects.shadow_puff(global_position + Vector3.UP * 0.8, 20)
		queue_free()
