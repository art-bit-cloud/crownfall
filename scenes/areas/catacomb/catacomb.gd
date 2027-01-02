class_name Catacomb
extends LobbyCourt
## The catacombs of wax, under the valley: three rooms one after the other. It is only the place: what happens in it is in CatacombWalk.

## Middle of each room, half of its width and the z where it begins and ends.
const ROOMS: Array[Vector4] = [Vector4(-25.0, 8.0, -14.0, -36.0), Vector4(-57.0, 9.0, -46.0, -68.0), Vector4(-92.0, 12.0, -78.0, -106.0)]
## The doors after the first two rooms.
const DOORS: Array[Vector3] = [Vector3(0.0, 0.0, -37.2), Vector3(0.0, 0.0, -69.2)]
const BORN: Vector3 = Vector3(0.0, 0.1, 3.0)
## The passage by which he came, and the one that opens at the end.
const ENTRY: Vector3 = Vector3(0.0, 0.0, 12.4)
const EXIT: Vector3 = Vector3(0.0, 0.0, -103.0)
const CHEST: Vector3 = Vector3(5.0, 0.0, -98.0)
const PILGRIM: PackedScene = preload("res://assets/models/bosses/place/pilgrim.glb")
const CANDLE: PackedScene = preload("res://assets/models/bosses/candle.glb")


func _ready() -> void:
	place = &"PLACE_CATACOMB"
	profile = &"inside"
	ambience = &"amb_court"
	_gather_flames()
	for fire: Node in get_tree().get_nodes_in_group(&"fires"):
		if is_ancestor_of(fire):
			Sounds.add_loop(fire as Node3D, &"fire_loop", 1.2, 9.0)
	_color_pieces()
	_close_pieces()
	_fill()
	var walk: NavigationRegion3D = NavigationRegion3D.new()
	walk.navigation_mesh = load("res://assets/map/catacomb/walk.res")
	add_child(walk)


## Away from every other place under the same sky.
func settle() -> void:
	super()
	position = Vector3(-1600.0, 0.0, -900.0)


## Nothing here answers to the key of the square.
func _physics_process(_delta: float) -> void:
	pass


func spawn_point(_number: int = 0) -> Vector3:
	return to_global(BORN)


## Who came to pray and stayed, along the walls, with candles between them.
func _fill() -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 12
	for room: Vector4 in ROOMS:
		var z: float = room.z - 2.2
		while z > room.w + 2.0:
			for side: float in [-1.0, 1.0]:
				var at: Vector3 = Vector3(side * (room.y - dice.randf_range(1.1, 1.5)), 0.0, z + dice.randf_range(-0.5, 0.5))
				if dice.randf() < 0.55:
					var one: Node3D = PILGRIM.instantiate()
					one.scale = Vector3.ONE * dice.randf_range(1.4, 1.75)
					one.position = at
					one.rotation.y = -side * PI * 0.5 + dice.randf_range(-0.4, 0.4)
					add_child(one)
					_flame(one, Wicks.PILGRIM[0], 0.2)
				else:
					for i: int in 3:
						var tall: float = dice.randf_range(0.35, 0.95)
						var wax: Node3D = CANDLE.instantiate()
						wax.scale = Vector3(0.7, tall, 0.7)
						wax.position = at + Vector3(0.45, 0.0, 0.0).rotated(Vector3.UP, TAU * i / 3.0 + z)
						add_child(wax)
						var flame: WickFlame = WickFlame.new(0.34)
						flame.position = wax.position + Vector3.UP * 1.46 * tall
						add_child(flame)
			z -= 2.6


func _flame(body: Node3D, at: Vector3, size: float) -> void:
	var flame: WickFlame = WickFlame.new(size)
	flame.position = at
	body.add_child(flame)
