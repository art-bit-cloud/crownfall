class_name GearFit
extends Resource
## How an equipment is adjusted to the body of one class.

@export var hero: StringName
@export var offset: Vector3
@export var turn_deg: Vector3
@export var size: float = 1.0


func to_transform() -> Transform3D:
	return Transform3D(Basis.from_euler(turn_deg * (PI / 180.0)).scaled(Vector3.ONE * size), offset)
