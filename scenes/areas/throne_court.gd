class_name ThroneCourt
extends LobbyCourt
## The court of the first king and the dungeon under it. It is only the place: the fight and the way down are in ThroneFight.

## Between the door behind the stairs and the breach in the last wall.
const DOOR: Vector3 = Vector3(3.0, 8.0, -32.1)
const DUNGEON_BORN: Vector3 = Vector3(3.0, 0.1, -47.5)
const END: float = -80.6
const SEAT: Vector3 = Vector3(3.0, 0.62, -2.6)
const LANDING: Vector3 = Vector3(3.0, 3.1, 29.0)


func _ready() -> void:
	place = &"PLACE_THRONE"
	ambience = &"amb_court"
	_gather_flames()
	for fire: Node in get_tree().get_nodes_in_group(&"fires"):
		if is_ancestor_of(fire):
			Sounds.add_loop(fire as Node3D, &"fire_loop", 1.2, 9.0)
	_color_pieces()
	_close_pieces()
	var walk: NavigationRegion3D = NavigationRegion3D.new()
	walk.navigation_mesh = load("res://assets/map/throne/walk.res")
	add_child(walk)


## Far from the square, which may be behind it in the same world.
func settle() -> void:
	super()
	position = Vector3(-1600.0, 0.0, 0.0)


## Nothing here answers to the key of the square.
func _physics_process(_delta: float) -> void:
	pass


func spawn_point(_number: int = 0) -> Vector3:
	return to_global(LANDING)
