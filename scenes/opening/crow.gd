class_name Crow
extends Node3D
## A crow in parts that turn at their joints (art/battlefield.py): it pecks and looks around, and flies away when it is scared.

const MESHES: String = "res://assets/map/field/"
const NECK: Vector3 = Vector3(0.0, 0.235, 0.095)
const SHOULDER: Vector3 = Vector3(0.036, 0.205, 0.045)
const FLY_SECONDS: float = 6.0

## Its own moment, so that two of them never move together.
var beat: float = 0.0

var _trunk: Node3D = Node3D.new()
var _head: MeshInstance3D
var _legs: MeshInstance3D
var _fold: MeshInstance3D
var _wings: Array[Node3D] = []
var _air_time: float = -1.0
var _wait: float = 0.0
var _from: Vector3
var _way: Vector3


func _ready() -> void:
	add_child(_trunk)
	_part("crow_body", _trunk)
	_head = _part("crow_head", _trunk)
	_head.position = NECK
	_legs = _part("crow_legs", self)
	_fold = _part("crow_fold", _trunk)
	for side: float in [1.0, -1.0]:
		var joint: Node3D = Node3D.new()
		joint.position = Vector3(SHOULDER.x * side, SHOULDER.y, SHOULDER.z)
		joint.scale.x = side
		_part("crow_wing", joint)
		joint.hide()
		_trunk.add_child(joint)
		_wings.append(joint)


func _part(title: String, parent: Node3D) -> MeshInstance3D:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.mesh = load(MESHES + title + ".res")
	parent.add_child(piece)
	return piece


func fly() -> void:
	if _air_time >= 0.0:
		return
	_air_time = 0.0
	_wait = fposmod(beat, 1.0) * 0.7
	_from = position
	_way = Vector3(1.0 if position.x > 0.0 else -1.0, 0.0, -0.4 + fposmod(beat, 0.9)).normalized()


## Gone without the flight, when the opening is skipped.
func leave() -> void:
	_air_time = FLY_SECONDS + 1.0
	hide()


func _process(delta: float) -> void:
	if _air_time < 0.0:
		_rest(delta)
		return
	_air_time += delta
	var t: float = _air_time - _wait
	if t < 0.0:
		return
	if t > FLY_SECONDS:
		hide()
		return
	_fold.hide()
	for wing: Node3D in _wings:
		wing.show()
	# A push of the legs, then the wings carry it: strong strokes at first, longer ones later.
	position = _from + _way * (t * t * 0.9 + t * 0.7) + Vector3.UP * (1.5 * t + 0.28 * t * t)
	rotation.y = lerp_angle(rotation.y, atan2(_way.x, _way.z), 1.0 - exp(-6.0 * delta))
	_trunk.rotation.x = lerpf(-0.5, -0.1, clampf(t / 1.6, 0.0, 1.0))
	_legs.rotation.x = minf(t * 5.0, 1.3)
	_legs.position = Vector3(0.0, 0.05, -0.03) * minf(t * 4.0, 1.0)
	_head.rotation = Vector3(0.15, 0.0, 0.0)
	var stroke: float = t * lerpf(30.0, 21.0, clampf(t / 2.0, 0.0, 1.0))
	for i: int in 2:
		var up: float = sin(stroke) * 0.95 + 0.25
		_wings[i].rotation = Vector3(cos(stroke) * 0.35, 0.0, up * (1.0 if i == 0 else -1.0))


## Quick turns of the head with stops between them, and now and then the beak goes down.
func _rest(delta: float) -> void:
	beat += delta
	var turn: float = sin(floorf(beat * 1.3) * 12.7) * 0.8
	var nod: float = sin(floorf(beat * 0.9 + 0.3) * 7.3) * 0.25
	var cycle: float = fposmod(beat, 5.2)
	var peck: float = 0.0
	if cycle > 2.6 and cycle < 4.4:
		peck = clampf(minf(cycle - 2.6, 4.4 - cycle) * 3.5, 0.0, 1.0) * (0.75 + 0.25 * sin(cycle * 17.0))
		turn *= 1.0 - peck
	_trunk.rotation.x = lerpf(_trunk.rotation.x, peck * 0.55, 1.0 - exp(-14.0 * delta))
	_trunk.position = Vector3(0.0, -0.02 * _trunk.rotation.x, 0.0)
	_head.rotation.y = lerpf(_head.rotation.y, turn, 1.0 - exp(-18.0 * delta))
	_head.rotation.x = lerpf(_head.rotation.x, nod + peck * 0.9, 1.0 - exp(-14.0 * delta))
