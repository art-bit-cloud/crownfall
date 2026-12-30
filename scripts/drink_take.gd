class_name DrinkTake
extends Resource
## The drinking of the library, apart from any body. art/drink.py writes it.

const PARTS: int = 4

@export var step: int = 2
## Where the arm and the forearm point in the rest pose of the library.
@export var arm_way: Vector3 = Vector3.DOWN
@export var fore_way: Vector3 = Vector3.DOWN
## For each moment: arm, forearm and head, seen from the chest, and how much the chest leans. x, y, z, w.
@export var turns: PackedFloat32Array = []


## part: 0 arm, 1 forearm, 2 head, 3 chest. frame: in 1/60 s of the take.
func turn(part: int, frame: float) -> Quaternion:
	var last: int = turns.size() / (PARTS * 4) - 1
	var at: float = clampf(frame / step, 0.0, last)
	var row: int = mini(floori(at), last - 1)
	return _read(row, part).slerp(_read(row + 1, part), at - row)


func _read(row: int, part: int) -> Quaternion:
	var i: int = (row * PARTS + part) * 4
	return Quaternion(turns[i], turns[i + 1], turns[i + 2], turns[i + 3]).normalized()
