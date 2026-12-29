class_name WarGround
extends Node3D
## The ground that he has just broken stays hot for a while: each ally who steps on it gets the buff, once.

const EVERY: int = 6

var _from: StatusComponent
var _gift: BuffData
var _radius: float
var _left: int
var _given: Array[StatusComponent] = []


static func open(effects: Effects, where: Vector3, radius: float, ticks: int, gift: BuffData, from: StatusComponent) -> void:
	var ground: WarGround = WarGround.new()
	ground._from = from
	ground._gift = gift
	ground._radius = radius
	ground._left = ticks
	effects.add_child(ground)
	ground.global_position = where


func _physics_process(_delta: float) -> void:
	if HitStop.is_active():
		return
	_left -= 1
	if _left <= 0 or not is_instance_valid(_from):
		queue_free()
	elif _left % EVERY == 0:
		_help()


func _help() -> void:
	for node: Node in get_tree().get_nodes_in_group(StatusComponent.GROUP):
		var ally: StatusComponent = node as StatusComponent
		if _given.has(ally) or not ally.is_alive():
			continue
		var way: Vector3 = ally.body().global_position - global_position
		if Vector2(way.x, way.z).length() <= _radius and absf(way.y) < 2.0 and ally.take(_gift, _from):
			_given.append(ally)
