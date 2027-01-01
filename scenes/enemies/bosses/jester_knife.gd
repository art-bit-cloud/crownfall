class_name JesterKnife
extends Node3D
## One of the daggers of the fan. It flies straight, stays in the floor at the end, and in the second part it goes back to the hand of the king,
## by whoever is in the way.

const MODEL: PackedScene = preload("res://assets/gear/jester_daggers.glb")
const SPEED: float = 17.0
const BACK_SPEED: float = 21.0
const REACH: float = 13.0
const STUCK_TICKS: int = 48
const TREMBLE: int = 18
const HIGH: float = 1.15

enum Part { FLY, STUCK, BACK }

static var _mesh: Mesh

var part: Part = Part.FLY

var _king: JesterKing
var _damage: int = 0
var _way: Vector3
var _returns: bool = false
var _gone: float = 0.0
var _ticks: int = 0
var _struck: Array[Player] = []
var _blade: Node3D


static func blade() -> Node3D:
	if _mesh == null:
		var pair: Node = MODEL.instantiate()
		_mesh = (pair.get_node(^"Right") as MeshInstance3D).mesh
		pair.free()
	var one: MeshInstance3D = MeshInstance3D.new()
	one.mesh = _mesh
	one.scale = Vector3.ONE * 1.35
	return one


func setup(king: JesterKing, damage: int, way: Vector3, returns: bool) -> void:
	_king = king
	_damage = damage
	_way = way
	_returns = returns


func _ready() -> void:
	_blade = blade()
	add_child(_blade)
	look_at(global_position + _way)
	reset_physics_interpolation()


func _physics_process(_delta: float) -> void:
	if HitStop.is_active():
		return
	if not is_instance_valid(_king):
		queue_free()
		return
	_ticks += 1
	match part:
		Part.FLY:
			_blade.rotation.z += 0.5
			_move(_way * SPEED / 60.0)
			_gone += SPEED / 60.0
			if _gone >= REACH or _king._inside(global_position).distance_to(global_position) > 0.6:
				_stick()
		Part.STUCK:
			if not _returns:
				if _ticks > STUCK_TICKS * 2:
					queue_free()
				return
			# it shakes before it leaves the floor
			if _ticks > STUCK_TICKS - TREMBLE:
				_blade.rotation.y = sin(_ticks * 2.1) * 0.16
			if _ticks >= STUCK_TICKS:
				part = Part.BACK
				_struck.clear()
				global_position.y += HIGH - 0.35
				_king.cry(&"knife", global_position, 0.0, 1.25)
		Part.BACK:
			var goal: Vector3 = _king.global_position + Vector3.UP * HIGH
			var left: Vector3 = goal - global_position
			if left.length() < 0.8 or _king.is_gone() or not _king.is_alive():
				queue_free()
				return
			_blade.rotation.z += 0.5
			look_at(goal)
			_move(left.normalized() * BACK_SPEED / 60.0)


func _move(step: Vector3) -> void:
	var from: Vector3 = global_position
	global_position += step
	for foe: Player in _king._living():
		if foe in _struck:
			continue
		var body: Vector3 = foe.global_position + Vector3.UP
		var near: Vector3 = Geometry3D.get_closest_point_to_segment(body, from, global_position)
		if Vector2(near.x - body.x, near.z - body.z).length() < 0.2 + foe.hurtbox.body_radius and absf(near.y - body.y) < 1.2:
			_struck.append(foe)
			foe.hurtbox.take(Hit.new(_damage, Vector3(step.x, 0.0, step.z).normalized(), 2.5, false))


func _stick() -> void:
	part = Part.STUCK
	_ticks = 0
	global_position = _king.effects.ground(global_position) + Vector3.UP * 0.35
	_blade.rotation = Vector3(-0.9, 0.0, 0.0)
	_king.effects.dust(global_position, Vector3.UP, 3)
