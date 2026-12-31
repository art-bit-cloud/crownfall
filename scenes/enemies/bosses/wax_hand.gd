class_name WaxHand
extends Node3D
## A great hand that comes out of the floor where it was announced, closes the way for a moment and melts into a pool.

const HAND: PackedScene = preload("res://assets/models/bosses/wax_hand.glb")
const RISE_TICKS: int = 7
const STAY_TICKS: int = 34
const SINK_TICKS: int = 26

## A WaxBishop or a WaxSource.
var _boss: Node3D
var _wait: int = 50
var _damage: int = 0
var _radius: float = 1.5
var _leaves_pool: bool = true
var _ticks: int = 0
var _mark: Node3D
var _hand: Node3D


func setup(boss: Node3D, wait: int, radius: float, damage: int, leaves_pool: bool = true) -> void:
	_boss = boss
	_wait = wait
	_radius = radius
	_damage = damage
	_leaves_pool = leaves_pool


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mark = _boss.effects.spot_warning(global_position, _radius, _wait)


func _exit_tree() -> void:
	if is_instance_valid(_mark):
		_mark.queue_free()


func _physics_process(_delta: float) -> void:
	if HitStop.is_active():
		return
	_ticks += 1
	var t: int = _ticks - _wait
	if t == 1:
		_strike()
	if _hand == null:
		return
	var up: float = smoothstep(0.0, 1.0, float(t) / RISE_TICKS)
	if t > RISE_TICKS + STAY_TICKS:
		up = 1.0 - smoothstep(0.0, 1.0, float(t - RISE_TICKS - STAY_TICKS) / SINK_TICKS)
	_hand.position.y = lerpf(-2.6, -0.25, up)
	_hand.rotation.z = sin(t * 0.09) * 0.10 * up
	if t > RISE_TICKS + STAY_TICKS + SINK_TICKS:
		queue_free()


func _strike() -> void:
	if is_instance_valid(_mark):
		_mark.queue_free()
	_hand = HAND.instantiate()
	_hand.scale = Vector3.ONE * _radius * 2.4
	_hand.rotation.y = randf() * TAU
	_hand.position.y = -2.6
	add_child(_hand)
	Ink.draw(_hand)
	_boss.chime(&"wax", global_position, 0.9)
	_boss.effects.quake(global_position, _radius * 0.7, &"", Color(0.85, 0.66, 0.40))
	for victim: Hurtbox in HitQuery.find(get_world_3d().direct_space_state, global_position, Vector3.FORWARD, _radius, 360.0, HitQuery.PLAYER_HURTBOX_MASK):
		var way: Vector3 = victim.global_position - global_position
		way.y = 0.0
		victim.take(Hit.new(_damage, way.normalized() if way.length() > 0.1 else Vector3.BACK, 6.0, true))
	if _leaves_pool:
		_boss.pool(global_position, _radius * 1.15, 110)
