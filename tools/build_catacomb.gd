extends "res://tools/build_hall.gd"
## Builds the catacombs of wax: a way down, a room of the dead, the room of the bell and the crypt, one after the other, without columns.
## Usage: godot --headless --path . -s res://tools/build_catacomb.gd

const WAY: float = 2.4
const LOW: float = 5.4
const AMBER: Color = Color(1.0, 0.56, 0.22)
## Half of the width, from, to, where the vault begins, its top. They match Catacomb.ROOMS.
const PARTS_OF: Array[Array] = [
	[3.0, 14.0, -14.0, 2.6, 5.4], [8.0, -14.0, -36.0, 4.6, 9.4], [3.0, -36.0, -46.0, 2.6, 5.4], [9.0, -46.0, -68.0, 5.0, 10.4],
	[3.0, -68.0, -78.0, 2.6, 5.4], [12.0, -78.0, -106.0, 6.4, 14.0],
]


func _build() -> void:
	_out = "res://assets/map/catacomb/"
	_script = "res://scenes/areas/catacomb/catacomb.gd"
	DirAccess.make_dir_recursive_absolute(_out)
	_place_all()
	_bake()


func _place_all() -> void:
	_open("catacomb", Vector3(0.0, 0.0, 0.0))
	_sky(Vector3(-0.72, 0.60, 0.20), Color(0.030, 0.020, 0.014), 24.0, 110.0, 0.0)
	_root.get_node(^"Land").free()
	var air: Environment = (_root.get_node(^"WorldEnvironment") as WorldEnvironment).environment
	air.volumetric_fog_density = 0.012
	air.ambient_light_color = Color(0.52, 0.44, 0.42)
	air.ambient_light_energy = 0.85
	ResourceSaver.save(air, _out + "catacomb_air.tres")
	for i: int in PARTS_OF.size():
		_part(PARTS_OF[i], i)
	# closed behind him and at the end
	_masonry(Vector2(-3.0, 14.0), Vector2(3.0, 14.0), 0.0, 6.0, 1.0, NAN, 0.0)
	_masonry(Vector2(-12.0, -106.0), Vector2(12.0, -106.0), 0.0, 15.0, 1.2, NAN, 0.0)
	for at: Vector3 in [Vector3(-5.6, 0.0, -16.2), Vector3(5.6, 0.0, -33.8), Vector3(-6.6, 0.0, -48.4), Vector3(6.6, 0.0, -65.6), Vector3(-9.4, 0.0, -80.6), Vector3(9.4, 0.0, -80.6), Vector3(-9.4, 0.0, -103.0)]:
		_brazier(at, 1.2, 3.6)
	_light(Vector3(0.0, 3.6, -4.0), 9.0, 1.8, AMBER)
	_light(Vector3(0.0, 3.6, 6.0), 8.0, 1.5, AMBER)
	_light(Vector3(0.0, 5.4, -25.0), 14.0, 3.0, AMBER)
	_light(Vector3(0.0, 3.4, -41.0), 8.0, 1.8, AMBER)
	_light(Vector3(0.0, 6.0, -57.0), 15.0, 3.2, AMBER)
	_light(Vector3(0.0, 3.4, -73.0), 8.0, 1.8, AMBER)
	_light(Vector3(0.0, 6.5, -92.0), 20.0, 4.6, AMBER)
	# the altar of who kept this place
	_at_box("trim", Vector3(-5.0, 0.55, -101.0), Vector3(3.4, 1.1, 1.5), 0.9)
	_at_box("trim", Vector3(-5.0, 1.18, -101.0), Vector3(3.8, 0.18, 1.8), 1.0)
	_block(Vector3(-5.0, 0.7, -101.0), Vector3(3.8, 1.4, 1.8))
	_piece("candles", Vector3(-5.9, 1.27, -101.0), 20.0, Vector3.ONE * 1.1)
	_piece("candles", Vector3(-4.2, 1.27, -101.2), 140.0, Vector3.ONE * 1.3)
	for spot: Array in [[Vector3(-6.3, 0.0, -30.0), 0.9, 8], [Vector3(7.0, 0.0, -50.6), 0.9, 8], [Vector3(10.0, 0.0, -88.0), 1.1, 10]]:
		_fallen(spot[0], spot[1], spot[2])
	for i: int in 110:
		var part: Array = PARTS_OF[1 + 2 * (i % 3)]
		var half: float = part[0]
		_box("flag", Transform3D(Basis.from_euler(Vector3(_chance.randf_range(-0.2, 0.2), _chance.randf() * TAU, _chance.randf_range(-0.2, 0.2))),
				Vector3(_chance.randf_range(0.55, 0.92) * half * (1.0 if i % 2 else -1.0), 0.03, _chance.randf_range(part[2] + 1.0, part[1] - 1.0))), Vector3(0.45, 0.18, 0.3) * _chance.randf_range(0.4, 1.1), _chance.randf_range(0.5, 1.0))
	_root.set("views", [["enter", Vector3(0.0, 2.2, 3.0), Vector3(0.0, 2.4, -20.0)], ["dead", Vector3(3.0, 2.4, -15.0), Vector3(-2.0, 2.6, -36.0)], ["bell", Vector3(-3.0, 2.4, -47.0), Vector3(2.0, 2.8, -68.0)],
		["crypt", Vector3(0.0, 2.8, -79.0), Vector3(0.0, 4.0, -106.0)], ["back", Vector3(4.0, 2.8, -104.0), Vector3(-2.0, 4.0, -80.0)]] as Array[Array])
	_close()


func _part(part: Array, index: int) -> void:
	var half: float = part[0]
	var from: float = part[1]
	var to: float = part[2]
	var apex: float = part[4]
	_flags(Rect2(-half, to, half * 2.0, from - to), 0.0, Vector3.ZERO, 1.6, 0.02)
	for side: float in [-1.0, 1.0]:
		_masonry(Vector2(side * (half + 0.4), from), Vector2(side * (half + 0.4), to), 0.0, float(part[3]) + 1.2, 0.8, NAN, 0.0)
	_vault(Vector3(0.0, 0.0, from), 0.0, half + 0.3, from - to, part[3], apex)
	var z: float = from - 1.0
	while z > to:
		_rib(Vector3(0.0, 0.0, z), 0.0, half, part[3], apex - 0.3, 0.5, 0.7)
		z -= 5.0 if half > 4.0 else 4.0
	# the walls at both ends of a room, with the way in the middle
	if index % 2 == 1:
		for end: float in [from, to]:
			if end > -106.0:
				_pierced(Vector2(-half - 0.4, end), Vector2(half + 0.4, end), apex + 0.8, 1.0, [{"at": half + 0.4, "half": WAY, "spring": 2.5, "apex": 4.7}] as Array[Dictionary])


func _bake() -> void:
	var place: Node3D = (load("res://scenes/areas/lobby_catacomb.tscn") as PackedScene).instantiate()
	place.set_script(null)
	root.add_child(place)
	var mesh: NavigationMesh = NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = 1
	mesh.cell_size = ProjectSettings.get_setting("navigation/3d/default_cell_size", 0.25)
	mesh.cell_height = ProjectSettings.get_setting("navigation/3d/default_cell_height", 0.25)
	mesh.agent_radius = 0.75
	mesh.agent_height = 2.5
	mesh.agent_max_climb = 0.25
	mesh.filter_baking_aabb = AABB(Vector3(-13.0, -1.0, -107.0), Vector3(26.0, 4.5, 122.0))
	var source: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, place)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	print("walk: %d polygons" % mesh.get_polygon_count())
	ResourceSaver.save(mesh, _out + "walk.res")
	place.free()
