class_name GearFit
extends Resource
## How an equipment is adjusted to the body of one class.

@export var hero: StringName
@export var offset: Vector3
@export var turn_deg: Vector3
@export var size: float = 1.0
## Metres to go back, away from the body, for each set, hair or helm that is worn: the name of its file. The largest one counts.
@export var rooms: Dictionary[String, float] = {}
## Metres to go back while the weapon is on the back, between it and the body.
@export var rest_room: float = 0.0


func room_for(files: Array[String]) -> float:
	var room: float = -INF
	for file: String in files:
		room = maxf(room, rooms.get(file, -INF))
	return room if room > -INF else 0.0


func to_transform() -> Transform3D:
	return Transform3D(Basis.from_euler(turn_deg * (PI / 180.0)).scaled(Vector3.ONE * size), offset)
