class_name GearFit
extends Resource
## How an equipment is adjusted to the body of one class.

@export var hero: StringName
@export var offset: Vector3
@export var turn_deg: Vector3
@export var size: float = 1.0
## Metres up and back from the offset for each set that is worn: the name of its file (art/wing_seat.py measures it).
@export var rooms: Dictionary[String, Vector2] = {}
## The same with the weapon on the back, between it and the body.
@export var rest_room: Vector2 = Vector2.ZERO
## The same for the sets that need a place of their own there, as the ones with a thin back.
@export var rest_rooms: Dictionary[String, Vector2] = {}


func to_transform() -> Transform3D:
	return Transform3D(Basis.from_euler(turn_deg * (PI / 180.0)).scaled(Vector3.ONE * size), offset)
