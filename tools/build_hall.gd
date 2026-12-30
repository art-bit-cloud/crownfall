extends "res://tools/build_court.gd"
## Builds the way inside the castle, between the gate and the first king: one tall hall, and a gallery that looks down on a nave where nobody goes.
## It is short. What makes it large is only to be looked at: the corridors behind the bars, the closed doors and the nave under the gallery.
## No columns: the vaults leave from the walls.
## Usage: godot --headless --path . -s res://tools/build_hall.gd

const HALF: float = 9.0
const SOUTH: float = 6.0
const NORTH: float = -38.0
const SPRING: float = 8.5
const APEX: float = 17.0
## The gallery: from the hall to the door of the throne.
const G_SOUTH: float = -28.0
const G_NORTH: float = -36.0
const EAST: float = 43.0
## The nave under it.
const DEEP: float = -13.0
const NAVE_NORTH: float = -104.0
const NAVE_WEST: float = -2.0
const NAVE_EAST: float = 54.0
const COLD: Color = Color(0.45, 0.60, 1.0)


func _build() -> void:
	_out = "res://assets/map/hall/"
	_script = "res://scenes/areas/castle_hall.gd"
	DirAccess.make_dir_recursive_absolute(_out)
	var iron: StandardMaterial3D = StandardMaterial3D.new()
	iron.albedo_color = Color(0.10, 0.085, 0.075)
	iron.metallic = 0.75
	iron.roughness = 0.62
	_keep("iron", iron)
	# the windows far away in the nave: only light
	for glow: Array in [["warm", Color(1.0, 0.50, 0.18) * 1.5], ["cold", Color(0.34, 0.42, 0.60) * 0.42]]:
		var pane: StandardMaterial3D = StandardMaterial3D.new()
		pane.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pane.albedo_color = glow[1]
		_keep(glow[0], pane)
	_place_all()
	_bake()


func _keep(title: String, sheet: Material) -> void:
	ResourceSaver.save(sheet, _out + title + ".tres")
	sheet.take_over_path(_out + title + ".tres")
	_sheets[title] = sheet


func _place_all() -> void:
	_open("hall", Vector3(0.0, 0.0, 2.6))
	_sky(Vector3(-0.72, 0.60, 0.20), Color(0.020, 0.025, 0.042), 30.0, 150.0, 2.2)
	_root.get_node(^"Land").free()
	var air: Environment = (_root.get_node(^"WorldEnvironment") as WorldEnvironment).environment
	air.volumetric_fog_density = 0.011
	air.ambient_light_energy = 1.0
	ResourceSaver.save(air, _out + "hall_air.tres")
	_lane = 1.95
	_hall()
	_gallery()
	_nave()
	_ruin()
	var rows: Array[Vector3] = []
	_flat_rows(rows, 4.2, -26.5, 0.0)
	_cloth(rows, Vector3(200.0, 200.0, 1.0), [[Vector2(-1.7, -5.0), Vector2(0.2, -6.0), 0.18], [Vector2(1.7, -17.0), Vector2(0.4, -16.2), 0.16]], [1.0, -4.0, -11.4, -19.0, -23.2], [])
	_root.set("views", [["enter", Vector3(0.0, 2.6, 5.0), Vector3(0.0, 4.2, -20.0)], ["middle", Vector3(4.5, 2.4, -9.0), Vector3(-6.0, 5.0, -27.0)], ["bars", Vector3(3.0, 2.0, -9.0), Vector3(-12.0, 2.0, -9.0)],
		["turn", Vector3(-4.0, 2.6, -25.0), Vector3(12.0, 3.0, -33.0)], ["gallery", Vector3(10.0, 2.4, -30.0), Vector3(40.0, 3.0, -33.0)], ["nave", Vector3(22.0, 2.6, -32.0), Vector3(30.0, -3.0, -70.0)],
		["door", Vector3(32.0, 2.2, -32.0), Vector3(43.0, 2.8, -32.0)], ["back", Vector3(0.0, 2.6, -30.0), Vector3(0.0, 5.0, 0.0)]] as Array[Array])
	_close()


## A pointed vault from wall to wall, in courses. holes: stretches of z where it fell.
func _vault(middle: Vector3, turn: float, half: float, long: float, spring: float, apex: float, hole: Rect2 = Rect2()) -> void:
	const PARTS: int = 20
	const DEEP_OF: float = 1.5
	var form: Transform3D = Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), middle)
	for row: int in int(ceilf(long / DEEP_OF)):
		var z: float = -DEEP_OF * (row + 0.5)
		for i: int in PARTS:
			var share: float = (i + 0.5) / PARTS
			if hole.has_area() and Vector2((share - hole.get_center().x) / (hole.size.x * 0.5), (z - hole.get_center().y) / (hole.size.y * 0.5)).length() < _chance.randf_range(0.82, 1.12):
				continue
			var ends: Array[Vector2] = []
			for k: int in 2:
				var away: float = -cos(PI * (i + k) / PARTS) * half
				ends.append(Vector2(away, _point(away, half, spring, apex)))
			var way: Vector2 = ends[1] - ends[0]
			var here: Vector2 = (ends[0] + ends[1]) * 0.5
			_box("flag", form * Transform3D(Basis(Vector3.BACK, way.angle()), Vector3(here.x, here.y + 0.35, z)), Vector3(way.length() + 0.12, 0.7, DEEP_OF - 0.03), _chance.randf_range(0.30, 0.52))


## A wall of worked stones with pointed openings on the floor: {at, half, spring, apex}, along the way from a to b.
func _pierced(a: Vector2, b: Vector2, top: float, thick: float, doors: Array[Dictionary], base: float = 0.0) -> void:
	var way: Vector2 = (b - a).normalized()
	var turn: float = -rad_to_deg(way.angle())
	var from: float = 0.0
	for door: Dictionary in doors:
		_masonry(a + way * from, a + way * (door["at"] - door["half"]), base, top, thick, NAN, 0.0)
		from = door["at"] + door["half"]
		# over the opening
		var over: Vector2 = a + way * float(door["at"])
		var left: float = door["at"] - door["half"]
		const STEPS: int = 26
		for i: int in STEPS:
			var x: float = left + (i + 0.5) * door["half"] * 2.0 / STEPS
			var low: float = base + _point(x - door["at"], door["half"], door["spring"], door["apex"])
			var spot: Vector2 = a + way * x
			_at_box("flag", Vector3(spot.x, (low + top) * 0.5, spot.y), Vector3(door["half"] * 2.0 / STEPS, top - low, thick), _chance.randf_range(0.55, 0.85), turn)
		_block(Vector3(over.x, (base + door["apex"] + top) * 0.5, over.y), Vector3(door["half"] * 2.0, top - base - door["apex"], thick), turn)
		_arch(Vector3(over.x, base, over.y), turn, door["half"], door["spring"], door["apex"], thick + 0.25)
	_masonry(a + way * from, b, base, top, thick, NAN, 0.0)


func _hall() -> void:
	_flags(Rect2(-HALF, NORTH, HALF * 2.0, SOUTH - NORTH), 0.0, Vector3.ZERO, 1.7, 0.03)
	# the gate that he came through, closed again behind him
	_masonry(Vector2(-HALF, SOUTH), Vector2(HALF, SOUTH), 0.0, APEX, 1.2, NAN, 0.0)
	_piece("gate_frame", Vector3(0.0, 0.0, SOUTH - 0.75), 180.0)
	for side: float in [-1.0, 1.0]:
		_piece("gate_door", Vector3(side * 1.1, 0.0, SOUTH - 0.75), 180.0)
	# at the north end the great doors of the nave, that nothing opens any more
	_masonry(Vector2(-HALF, NORTH), Vector2(HALF, NORTH), 0.0, APEX, 1.2, NAN, 0.0)
	_piece("gate_frame", Vector3(-1.0, 0.0, NORTH + 0.8), 0.0, Vector3(1.5, 1.5, 1.0))
	for side: float in [-1.0, 1.0]:
		_piece("gate_door", Vector3(-1.0 + side * 1.65, 0.0, NORTH + 0.8), 0.0, Vector3(1.5, 1.5, 1.0))
	# the sides: below, stone and ways that are closed; above, tall windows
	var low: float = 6.4
	_pierced(Vector2(-HALF, SOUTH), Vector2(-HALF, NORTH), low, 1.2, [{"at": 15.0, "half": 1.9, "spring": 2.4, "apex": 4.6}, {"at": 33.0, "half": 1.9, "spring": 2.4, "apex": 4.6}] as Array[Dictionary])
	_pierced(Vector2(HALF, SOUTH), Vector2(HALF, NORTH), low, 1.2, [{"at": 21.0, "half": 1.9, "spring": 2.4, "apex": 4.6}, {"at": 38.0, "half": 3.4, "spring": 2.6, "apex": 5.8}] as Array[Dictionary])
	for side: float in [-1.0, 1.0]:
		var panes: Array[Dictionary] = []
		for i: int in 6:
			panes.append({"at": 4.6 + 7.0 * i, "half": 1.25, "sill": 8.0, "spring": 11.2, "apex": 13.4})
		_wall(Vector2(side * HALF, SOUTH), Vector2(side * HALF, NORTH), low, APEX + 1.0, 1.2, panes, 0.0)
		_at_box("trim", Vector3(side * (HALF - 0.65), low, (SOUTH + NORTH) * 0.5), Vector3(0.5, 0.4, SOUTH - NORTH), 0.8)
	_vault(Vector3(0.0, 0.0, SOUTH), 0.0, HALF, SOUTH - NORTH, SPRING + 3.5, APEX + 2.0, Rect2(0.30, -27.0, 0.42, 10.0))
	for i: int in 7:
		var z: float = 2.0 - 7.0 * i
		if i == 3:
			_rib(Vector3(0.0, 0.0, z), 0.0, HALF - 0.3, SPRING, APEX + 1.4, 0.7, 1.0, 0.0, 0.33)
			_rib(Vector3(0.0, 0.0, z), 0.0, HALF - 0.3, SPRING, APEX + 1.4, 0.7, 1.0, 0.76, 1.0)
		else:
			_rib(Vector3(0.0, 0.0, z), 0.0, HALF - 0.3, SPRING, APEX + 1.4, 0.7, 1.0)
		for side: float in [-1.0, 1.0]:
			# the stone in the wall that carries the rib
			for step: int in 3:
				_at_box("trim", Vector3(side * (HALF - 0.75 - 0.0 * step), SPRING - 0.3 - 0.45 * step, z), Vector3(1.3 - 0.35 * step, 0.44, 1.3 - 0.3 * step), 0.75 + 0.06 * step)
	_corridor(Vector3(-HALF, 0.0, -9.0), -1.0)
	_corridor(Vector3(-HALF, 0.0, -27.0), -1.0)
	_corridor(Vector3(HALF, 0.0, -15.0), 1.0)
	for at: Vector3 in [Vector3(-6.9, 0.0, -1.0), Vector3(6.9, 0.0, -7.6), Vector3(-6.9, 0.0, -19.0), Vector3(6.6, 0.0, -24.4), Vector3(-7.0, 0.0, -30.6)]:
		_brazier(at, 1.25, 3.6)
	for z: float in [-1.5, -22.5]:
		for side: float in [-1.0, 1.0]:
			_piece("banner", Vector3(side * (HALF - 0.75), 6.0, z), -90.0 * side, Vector3(1.0, 1.35, 1.0))
	# the moon through the vault that fell
	_light(Vector3(0.0, 9.0, -21.0), 16.0, 3.4, COLD)
	_light(Vector3(-1.0, 6.5, -33.0), 11.0, 3.0, COLD)
	_light(Vector3(9.0, 4.0, -32.0), 10.0, 3.2)


## A way that goes on into the dark behind iron bars, with a torch at its end.
func _corridor(mouth: Vector3, side: float) -> void:
	const LONG: float = 24.0
	const WIDE: float = 1.9
	var far: float = mouth.x + side * LONG
	var box: Rect2 = Rect2(minf(mouth.x, far), mouth.z - WIDE, LONG, WIDE * 2.0)
	_flags(box, 0.0, Vector3.ZERO, 1.4, 0.0)
	for edge: float in [-1.0, 1.0]:
		_masonry(Vector2(box.position.x, mouth.z + edge * (WIDE + 0.35)), Vector2(box.end.x, mouth.z + edge * (WIDE + 0.35)), 0.0, 5.0, 0.7, NAN, 0.0, false)
	_at_box("flag", Vector3(box.get_center().x, 5.0, mouth.z), Vector3(LONG, 0.7, 5.0), 0.25)
	for i: int in 4:
		_arch(Vector3(mouth.x + side * (4.5 + 5.0 * i), 0.0, mouth.z), 90.0, WIDE - 0.5, 2.3, 4.0, 0.7)
	_masonry(Vector2(far, mouth.z - WIDE), Vector2(far, mouth.z + WIDE), 0.0, 5.0, 0.7, NAN, 0.0, false)
	_light(Vector3(mouth.x + side * (LONG - 5.0), 2.4, mouth.z), 9.0, 3.2)
	_light(Vector3(mouth.x + side * 9.0, 2.4, mouth.z), 7.0, 1.3)
	for i: int in 15:
		_prism("iron", Vector3(mouth.x, 0.0, mouth.z - WIDE + 0.13 + i * 0.26), 0.035, 4.7, 6, 0.9)
	for y: float in [0.3, 2.3, 3.6]:
		_at_box("iron", Vector3(mouth.x, y, mouth.z), Vector3(0.08, 0.10, WIDE * 2.0), 0.9)
	_block(Vector3(mouth.x, 3.0, mouth.z), Vector3(0.6, 6.0, WIDE * 2.0))


func _gallery() -> void:
	_lane = 0.0
	_flags(Rect2(HALF, G_NORTH, EAST - HALF + 3.0, G_SOUTH - G_NORTH), 0.0, Vector3.ZERO, 1.6, 0.03)
	var top: float = 9.5
	_pierced(Vector2(HALF + 0.6, G_SOUTH), Vector2(EAST, G_SOUTH), top, 1.0, [{"at": 16.0, "half": 1.7, "spring": 2.3, "apex": 4.3}] as Array[Dictionary])
	# a closed door in the wall
	_piece("gate_door", Vector3(HALF + 15.5, 0.0, G_SOUTH + 0.2), 180.0, Vector3(0.9, 0.85, 1.0))
	_piece("gate_door", Vector3(HALF + 17.7, 0.0, G_SOUTH + 0.2), 180.0, Vector3(0.9, 0.85, 1.0))
	_block(Vector3(HALF + 16.6, 3.0, G_SOUTH + 0.2), Vector3(3.6, 6.0, 0.8))
	_at_box("flag", Vector3(HALF + 16.6, 2.6, G_SOUTH + 0.75), Vector3(4.4, 5.4, 0.3), 0.12)
	# open to the nave: a parapet, and nobody falls over it
	_masonry(Vector2(HALF + 0.6, G_NORTH), Vector2(EAST, G_NORTH), -2.2, 1.05, 0.7, NAN, 0.05, false)
	_at_box("trim", Vector3((HALF + EAST) * 0.5, 1.12, G_NORTH), Vector3(EAST - HALF - 0.6, 0.2, 0.95), 0.85)
	_block(Vector3((HALF + EAST) * 0.5, 4.0, G_NORTH), Vector3(EAST - HALF, 12.0, 0.7), 0.0, _floor)
	var bay: float = (EAST - HALF) / 2.0
	for i: int in 2:
		var x: float = HALF + bay * (i + 0.5)
		_arch(Vector3(x, 0.0, G_NORTH), 0.0, bay * 0.5 - 1.1, 3.4, 8.4, 0.9)
	for i: int in 3:
		_at_box("flag", Vector3(HALF + bay * i, 4.8, G_NORTH), Vector3(2.0, 9.4, 1.0), 0.75)
	_at_box("flag", Vector3((HALF + EAST) * 0.5, top + 0.2, (G_SOUTH + G_NORTH) * 0.5), Vector3(EAST - HALF + 2.0, 0.8, G_SOUTH - G_NORTH + 1.4), 0.32)
	_at_box("flag", Vector3((HALF + EAST) * 0.5, top - 0.55, G_NORTH), Vector3(EAST - HALF, 1.3, 1.0), 0.6)
	for i: int in 9:
		_at_box("trim", Vector3(HALF + 2.0 + i * 4.0, top - 0.45, (G_SOUTH + G_NORTH) * 0.5), Vector3(0.5, 0.7, G_SOUTH - G_NORTH), 0.55)
	# the door to the throne
	_masonry(Vector2(EAST, G_SOUTH), Vector2(EAST, -30.0), 0.0, top, 1.0, NAN, 0.0)
	_masonry(Vector2(EAST, -34.0), Vector2(EAST, G_NORTH), 0.0, top, 1.0, NAN, 0.0)
	_at_box("flag", Vector3(EAST, 7.4, -32.0), Vector3(1.0, 4.4, 4.2), 0.6)
	_piece("gate_frame", Vector3(EAST - 0.5, 0.0, -32.0), -90.0)
	_at_box("flag", Vector3(EAST + 3.2, 3.0, -32.0), Vector3(0.6, 8.0, 8.0), 0.12)
	for side: float in [-1.0, 1.0]:
		_at_box("flag", Vector3(EAST + 1.8, 3.0, -32.0 + side * 2.4), Vector3(3.0, 8.0, 0.5), 0.2)
		_block(Vector3(EAST + 1.8, 3.0, -32.0 + side * 2.4), Vector3(3.0, 8.0, 0.5))
	_block(Vector3(EAST + 3.2, 3.0, -32.0), Vector3(0.6, 8.0, 8.0))
	_light(Vector3(EAST + 1.6, 2.4, -32.0), 6.0, 3.0)
	_brazier(Vector3(EAST - 2.0, 0.0, -29.4), 1.2, 3.4)
	_brazier(Vector3(HALF + 7.0, 0.0, -29.2), 1.2, 3.2)
	_brazier(Vector3(HALF + 22.0, 0.0, -29.2), 1.2, 3.2)


## Seen only from the gallery: no feet, no small stones, nearly all of it dark.
func _nave() -> void:
	const TOP: float = 24.0
	var long: float = G_NORTH - NAVE_NORTH
	var middle: Vector2 = Vector2((NAVE_WEST + NAVE_EAST) * 0.5, (G_NORTH + NAVE_NORTH) * 0.5)
	for j: int in 17:
		for i: int in 14:
			_at_box("flag", Vector3(NAVE_WEST + 2.0 + 4.0 * i, DEEP - 0.3, G_NORTH - 2.0 - 4.0 * j), Vector3(3.94, 0.6, 3.94), _chance.randf_range(0.35, 0.8))
	# under the gallery
	_at_box("flag", Vector3(middle.x, (DEEP - 0.5) * 0.5 - 0.5, G_NORTH + 0.6), Vector3(NAVE_EAST - NAVE_WEST, -DEEP, 1.0), 0.4)
	for side: float in [-1.0, 1.0]:
		var x: float = NAVE_WEST if side < 0.0 else NAVE_EAST
		var tall: Array[Dictionary] = []
		for i: int in 7:
			tall.append({"at": 5.0 + 9.5 * i, "half": 2.0, "sill": 4.0, "spring": 12.0, "apex": 15.5})
		_wall(Vector2(x, G_NORTH), Vector2(x, NAVE_NORTH), DEEP, TOP + 7.0, 1.4, tall, 0.0)
		for i: int in 7:
			var z: float = G_NORTH - 5.0 - 9.5 * i
			_at_box("cold", Vector3(x + side * 1.0, 9.5, z), Vector3(0.1, 13.0, 4.4))
			# small lights of who may still live there, low on the walls
			if (i + (0 if side < 0.0 else 1)) % 2 == 0:
				_at_box("warm", Vector3(x - side * 0.75, DEEP + 3.2, z + 4.6), Vector3(0.2, 0.55, 0.35))
				_light(Vector3(x - side * 2.0, DEEP + 3.6, z + 4.6), 11.0, 3.0)
	var end: Array[Dictionary] = [{"at": 28.0, "half": 8.0, "sill": -2.0, "spring": 9.0, "apex": 19.0}]
	_wall(Vector2(NAVE_WEST, NAVE_NORTH), Vector2(NAVE_EAST, NAVE_NORTH), DEEP, TOP + 7.0, 1.4, end, 0.0)
	_at_box("cold", Vector3(middle.x, 8.0, NAVE_NORTH - 1.2), Vector3(17.0, 24.0, 0.1))
	for i: int in 7:
		_rib(Vector3(middle.x, 0.0, G_NORTH - 1.0 - 9.5 * i), 0.0, (NAVE_EAST - NAVE_WEST) * 0.5 - 0.6, 10.0, TOP + 6.0, 1.3, 1.8)
	for j: int in 24:
		for i: int in 20:
			var tile: Vector2 = Vector2(NAVE_WEST - 1.0 + 2.9 * (i + 0.5), G_NORTH + 1.0 - long / 23.0 * (j + 0.5))
			if ((tile - Vector2(middle.x + 5.0, middle.y - 4.0)) / Vector2(9.0, 13.0)).length() > _chance.randf_range(0.75, 1.1):
				_at_box("flag", Vector3(tile.x, TOP + 6.6, tile.y), Vector3(2.92, 0.8, long / 23.0 + 0.02), _chance.randf_range(0.12, 0.2))
	_light(Vector3(middle.x, 4.0, NAVE_NORTH + 14.0), 34.0, 5.0, COLD)
	_light(Vector3(middle.x, -4.0, G_NORTH - 22.0), 26.0, 2.2, COLD)
	# a pale way in the middle of the floor, with statues along it
	for i: int in 6:
		for side: float in [-1.0, 1.0]:
			_piece("statue", Vector3(middle.x + side * 7.0, DEEP, G_NORTH - 9.0 - 9.5 * i), 90.0 * -side, Vector3.ONE * 2.2)


## The disorder, beside the way.
func _ruin() -> void:
	for spot: Array in [[Vector3(-5.6, 0.0, -22.6), 1.7, 16], [Vector3(5.2, 0.0, -19.4), 1.3, 11], [Vector3(-6.6, 0.0, -34.8), 1.7, 14], [Vector3(4.4, 0.0, -36.2), 1.2, 8], [Vector3(HALF + 11.0, 0.0, -35.0), 0.8, 6]]:
		_fallen(spot[0], spot[1], spot[2])
	_block(Vector3(-5.6, 0.7, -22.6), Vector3(3.6, 1.4, 3.4))
	_block(Vector3(5.2, 0.6, -19.4), Vector3(2.6, 1.2, 2.6))
	_block(Vector3(-6.6, 0.7, -34.8), Vector3(3.8, 1.4, 3.6))
	_block(Vector3(4.4, 0.5, -36.2), Vector3(2.4, 1.0, 1.6))
	_piece("statue", Vector3(-6.0, 0.55, -16.2), 180.0, Vector3.ONE * 1.1, Vector3(-86.0, 0.0, 9.0))
	_block(Vector3(-6.0, 0.8, -14.4), Vector3(1.9, 1.6, 5.0))
	for thing: Array in [["broken_crate", Vector3(7.2, 0.0, 1.6), 25.0, 1.1], ["broken_knight", Vector3(7.5, 0.0, -11.2), -90.0, 0.95], ["broken_crate", Vector3(-7.2, 0.0, 2.8), 70.0, 1.0], ["rubble", Vector3(6.4, 0.0, -30.4), 140.0, 0.6],
			["broken_crate", Vector3(HALF + 25.6, 0.0, -29.2), 15.0, 1.1], ["rubble", Vector3(HALF + 19.0, 0.0, -35.0), 40.0, 0.5]]:
		_piece(thing[0], thing[1], thing[2], Vector3.ONE * (thing[3] as float))
	_block(Vector3(7.5, 1.5, -11.2), Vector3(1.5, 3.0, 1.5))
	_piece("banner_stand", Vector3(4.0, 0.22, -3.2), 35.0, Vector3.ONE, Vector3(0.0, 0.0, 88.0))
	for i: int in 150:
		var at: Vector3 = Vector3(_chance.randf_range(-8.2, 8.2), 0.03, _chance.randf_range(-37.0, 5.0))
		if i > 105:
			at = Vector3(_chance.randf_range(HALF, EAST - 1.0), 0.03, _chance.randf_range(G_NORTH + 0.6, G_SOUTH - 0.8))
		elif absf(at.x) < 2.0:
			continue
		_box("flag", Transform3D(Basis.from_euler(Vector3(_chance.randf_range(-0.2, 0.2), _chance.randf() * TAU, _chance.randf_range(-0.2, 0.2))), at), Vector3(0.5, 0.2, 0.34) * _chance.randf_range(0.4, 1.1), _chance.randf_range(0.5, 1.0))
	for i: int in 14:
		_piece("candles", Vector3((-1.0 if i % 2 else 1.0) * _chance.randf_range(7.4, 8.1), 0.0, 4.0 - i * 2.9), _chance.randf() * 360.0, Vector3.ONE * _chance.randf_range(0.8, 1.4))


func _bake() -> void:
	var place: Node3D = (load("res://scenes/areas/lobby_hall.tscn") as PackedScene).instantiate()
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
	mesh.filter_baking_aabb = AABB(Vector3(-HALF, -1.0, NORTH), Vector3(EAST + HALF, 4.5, SOUTH - NORTH))
	var source: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, place)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	print("walk: %d polygons" % mesh.get_polygon_count())
	ResourceSaver.save(mesh, _out + "walk.res")
	place.free()
