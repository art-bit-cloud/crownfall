class_name CastleHall
extends LobbyCourt
## The way inside the castle, from the gate to the court of the first king. It is only the place: who is in it and its door are in HallWalk.

## The door to the throne, and the x behind it where the way ends.
const DOOR: Vector3 = Vector3(42.5, 0.0, -32.0)
const END: float = 43.6
const BORN: Vector3 = Vector3(0.0, 0.1, 2.6)


func _ready() -> void:
	place = &"PLACE_HALL"
	profile = &"inside"
	ambience = &"amb_court"
	_gather_flames()
	for fire: Node in get_tree().get_nodes_in_group(&"fires"):
		if is_ancestor_of(fire):
			Sounds.add_loop(fire as Node3D, &"fire_loop", 1.2, 9.0)
	_color_pieces()
	_close_pieces()
	var walk: NavigationRegion3D = NavigationRegion3D.new()
	walk.navigation_mesh = load("res://assets/map/hall/walk.res")
	add_child(walk)


## Away from the square and from the court of the king, which comes in as this one goes out.
func settle() -> void:
	super()
	position = Vector3(-1600.0, 0.0, 700.0)


## Nothing here answers to the key of the square.
func _physics_process(_delta: float) -> void:
	pass


func spawn_point(_number: int = 0) -> Vector3:
	return to_global(BORN)
