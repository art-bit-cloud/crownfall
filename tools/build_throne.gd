extends "res://tools/build_court.gd"
## Builds the court of the first king: the court in steps of the old square, without the fallen crown and without the portal. The throne stands in
## the middle, a wall closes the terrace behind the stairs, and under it a dungeon goes down to the Captive Sky.
## Usage: godot --headless --path . -s res://tools/build_throne.gd

const MID: float = 3.0
## Where the throne stands, and the height of its floor.
const DAIS: Vector3 = Vector3(3.0, 0.6, -2.6)
const THRONE: float = 0.85
const BACK: float = -32.5
const FOOT: float = -45.5
const DEEP_END: float = -80.0
const HALF: float = 4.6
const HIGH: float = 5.4
const CELL: float = 4.2
const BAYS: int = 5


func _build() -> void:
	_out = "res://assets/map/throne/"
	_script = "res://scenes/areas/throne_court.gd"
	DirAccess.make_dir_recursive_absolute(_out)
	var iron: StandardMaterial3D = StandardMaterial3D.new()
	iron.albedo_color = Color(0.10, 0.085, 0.075)
	iron.metallic = 0.75
	iron.roughness = 0.62
	ResourceSaver.save(iron, _out + "iron.tres")
	iron.take_over_path(_out + "iron.tres")
	_sheets["iron"] = iron
	_hall()
	_bake()


func _hall() -> void:
	_open("throne", Vector3(MID, 3.0, 29.0))
	_sky(Vector3(-0.62, 0.55, 0.30), Color(0.020, 0.025, 0.042), 40.0, 210.0, 1.5)
	var sky: ShaderMaterial = ((_root.get_node("Sky") as MeshInstance3D).mesh as SphereMesh).material
	sky.set_shader_parameter("calm", 0.8)
	sky.render_priority = -100
	(_root.get_node("WorldEnvironment") as WorldEnvironment).environment.volumetric_fog_density = 0.0048
	ResourceSaver.save((_root.get_node("WorldEnvironment") as WorldEnvironment).environment, _out + "throne_air.tres")
	_hills()
	var plain: ShaderMaterial = ShaderMaterial.new()
	plain.shader = load("res://scenes/areas/shaders/far_shape.gdshader")
	((_root.get_node("Land") as MeshInstance3D).mesh as PlaneMesh).material = plain
	_lane = 1.95
	_bend = func(_z: float) -> float: return MID
	_entry()
	_yard()
	_stairs()
	_throne()
	_wild(70)
	_clear_the_way()
	_dungeon()
	_props()
	var rows: Array[Vector3] = []
	_flat_rows(rows, 32.0, 21.02, 3.0)
	_step_rows(rows, 16.0, 0.0, 10, 0.3, 0.5, true)
	_flat_rows(rows, 15.92, DAIS.z + 5.2, 0.0)
	_cloth(rows, Vector3(200.0, 200.0, 1.0), [[Vector2(1.4, 12.6), Vector2(2.8, 12.0), 0.17], [Vector2(4.7, 7.4), Vector2(3.6, 7.8), 0.14]], [29.0, 24.6, 13.4, 9.8, 5.0], [])
	_root.set("views", [["enter", Vector3(3.0, 6.0, 31.0), Vector3(3.0, 1.5, 0.0)], ["yard", Vector3(13.0, 4.2, 13.0), Vector3(1.0, 2.2, -5.0)], ["throne", Vector3(4.6, 1.9, 7.5), Vector3(3.0, 2.7, -3.0)],
		["above", Vector3(-2.0, 60.0, 30.0), Vector3(-2.0, 0.0, -12.0)], ["back", Vector3(3.0, 10.4, -22.0), Vector3(3.0, 10.0, -40.0)], ["down", Vector3(3.0, 9.6, -31.0), Vector3(3.0, 1.0, -47.0)],
		["dungeon", Vector3(3.0, 2.3, -47.5), Vector3(3.0, 1.9, -70.0)], ["cell", Vector3(1.4, 2.0, -58.5), Vector3(-4.0, 1.0, -61.0)], ["breach", Vector3(4.2, 2.1, -70.0), Vector3(3.0, 1.9, -80.0)]] as Array[Array])
	_close()


## The landing where the hero comes in from the gate, three metres over the yard.
func _entry() -> void:
	_flags(Rect2(-10.0, 21.0, 26.0, 14.0), 3.0)
	_steps(0.0, 0.0, 0.0, 21.0, 10, 0.3, 0.5, 180.0, Vector3(1.0, 0.0, 16.0))
	_flags(Rect2(-10.0, 16.0, 26.0, 5.0), 0.0)
	_masonry(Vector2(-10.0, 21.0), Vector2(16.0, 21.0), 0.0, 2.9, 0.5, NAN, 0.0, false)
	_masonry(Vector2(11.7, 20.7), Vector2(16.0, 20.7), 0.0, 4.1, 0.9)
	_masonry(Vector2(11.7, 15.9), Vector2(11.7, 20.9), 0.0, 0.8, 0.6, 3.6)
	for x: float in [-9.0, 12.6]:
		_piece("statue", Vector3(x, 0.0, 14.8), 180.0, Vector3.ONE * 1.1)
		_block(Vector3(x, 2.5, 14.6), Vector3(1.5, 5.0, 1.5))
	_bays(Vector2(-10.0, 35.0), Vector2(16.0, 35.0), 3.0, "aab")
	_piece("gate_frame", Vector3(MID, 3.0, 34.0), 180.0)
	for side: float in [-1.0, 1.0]:
		_piece("gate_door", Vector3(MID + side * 1.1, 3.0, 34.0), 180.0)
		_brazier(Vector3(MID + side * 7.6, 3.0, 23.0), 1.3, 4.2)
	_bays(Vector2(-10.0, 35.0), Vector2(-10.0, 16.0), 0.0, "ab")
	_bays(Vector2(16.0, 35.0), Vector2(16.0, 16.0), 0.0, "ba", true)


## Where the fight is. The arcades of the shops stay, empty.
func _yard() -> void:
	_flags(Rect2(-24.0, -10.0, 43.0, 26.0), 0.0, Vector3.ZERO, 1.9)
	_bays(Vector2(-30.0, 16.0), Vector2(-10.0, 16.0), 0.0, "ba")
	_bays(Vector2(16.0, 16.0), Vector2(25.0, 16.0), 0.0, "a")
	for side: float in [-1.0, 1.0]:
		var front: float = -23.0 if side < 0.0 else 18.0
		var back: float = front + side * 7.0
		_bays(Vector2(back, 16.0), Vector2(back, -10.0), 0.4, "aba" if side < 0.0 else "aab", side > 0.0)
		_flags(Rect2(minf(front, back), -10.0, 7.0, 26.0), 0.4, Vector3.ZERO, 1.3)
		for i: int in 17:
			var long: float = 26.0 / 17.0
			_at_box("flag", Vector3(front - side * 0.42, 0.05, -10.0 + long * (i + 0.5)), Vector3(0.86, 0.32 + _chance.randf_range(-0.02, 0.01), long - 0.04), _chance.randf_range(0.6, 1.0))
		var slope: float = atan2(0.4, 1.5)
		_block(Vector3(front - side * 0.75, 0.2, 3.0) - Vector3(-side * sin(slope), cos(slope), 0.0) * 0.5, Vector3(26.0, 1.0, 1.56), -90.0 * side, _floor, slope)
		for at: float in [11.6, 3.0, -5.6]:
			_arch(Vector3(front, 0.3, at), 90.0, 3.45, 6.05, 9.9, 1.1, 0.0, 0.36 if side < 0.0 and at == 3.0 else 1.0)
		for z: float in [15.8, 7.3, -1.3, -9.8]:
			_column(Vector3(front, 0.38, z), 5.8)
			_block(Vector3(front, 3.0, z), Vector3(1.5, 6.4, 1.7))
			_at_box("flag", Vector3(front, 6.2, z), Vector3(1.85, 0.34, 1.85), 0.9)
			_at_box("flag", Vector3(front, 6.42, z), Vector3(1.55, 0.2, 1.95), 0.75)
	for at: Array in [[-19.6, 13.0], [-19.6, -6.6], [15.2, 11.6], [15.2, -6.6]]:
		_brazier(Vector3(at[0], 0.0, at[1]), 1.2, 3.8)
	_light(Vector3(-8.0, 5.2, 5.0), 17.0, 2.0)
	_light(Vector3(12.0, 5.2, 5.0), 17.0, 2.0)
	_fallen(Vector3(-20.6, 0.0, 3.4), 1.8, 12)
	_fallen(Vector3(-27.0, 0.4, -5.6), 2.2, 18)
	for spot: Array in [[Vector3(-8.6, 0.0, 17.5), 1.6, 9], [Vector3(14.6, 0.0, 17.6), 1.4, 7], [Vector3(-16.0, 0.0, -9.2), 2.4, 9], [Vector3(-8.7, 3.0, 33.4), 1.2, 7], [Vector3(14.8, 3.0, 33.2), 1.2, 7], [Vector3(-20.0, 8.0, -29.0), 3.0, 9]]:
		for i: int in spot[2] as int:
			var spread: float = spot[1]
			_piece(["fern_02_a", "shrub_02_b", "dry_branches_medium_01_a", "fern_02_c", "shrub_02_d"][i % 5], (spot[0] as Vector3) + Vector3(_chance.randf_range(-spread, spread), -0.02, _chance.randf_range(-spread, spread) * 0.5), _chance.randf() * 360.0, Vector3.ONE * _chance.randf_range(0.6, 1.2))


## The great stairs behind the throne, and the terrace that the portal had: now a wall with one iron door closes it.
func _stairs() -> void:
	_steps(MID, -8.0, 0.0, 13.0, 13, 0.308)
	_flags(Rect2(MID - 6.5, -19.0, 13.0, 4.5), 4.0, Vector3.ZERO, 1.5, 0.0)
	_steps(MID, -19.0, 4.0, 13.0, 13, 0.308)
	_flags(Rect2(-24.0, BACK, 43.0, -25.5 - BACK), 8.0)
	_flags(Rect2(-24.0, -25.6, MID + 17.0, 14.4), 8.0)
	_flags(Rect2(MID + 7.4, -25.6, 19.0 - MID - 7.4, 14.4), 8.0)
	_bays(Vector2(-24.0, -10.4), Vector2(MID - 7.2, -10.4), 0.0, "aba")
	_masonry(Vector2(-24.0, -11.7), Vector2(MID - 7.2, -11.7), 0.0, 8.0, 0.5, NAN, 0.0, false)
	_masonry(Vector2(MID + 7.0, -10.4), Vector2(25.0, -10.4), 0.0, 9.0, 1.2)
	_masonry(Vector2(-23.0, -11.3), Vector2(MID - 7.5, -11.3), 8.0, 8.9, 0.7, NAN, 0.30)
	for side: float in [-1.0, 1.0]:
		var x: float = MID + side * 7.0
		_masonry(Vector2(x, -7.9), Vector2(x, -14.5), 0.0, 1.3, 1.1, 5.2, 0.02, false)
		_masonry(Vector2(x, -14.5), Vector2(x, -19.0), 0.0, 5.2, 1.1, NAN, 0.02, false)
		_masonry(Vector2(x, -19.0), Vector2(x, -25.6), 0.0, 5.4, 1.1, 9.2, 0.02, false)
		_masonry(Vector2(x + side * 0.7, -11.4), Vector2(x + side * 0.7, -26.0), 0.0, 9.0, 0.7, NAN, 0.1, false)
		_block(Vector3(x, 6.0, -17.0), Vector3(1.1, 16.0, 18.4))
		# apart from the dais, so that the way to the stairs is wide
		_piece("statue", Vector3(x + side * 1.7, 0.0, -6.9), 180.0, Vector3.ONE * 1.35)
		_block(Vector3(x + side * 1.7, 3.0, -6.9), Vector3(1.8, 6.0, 1.8))
		_brazier(Vector3(MID + side * 5.4, 4.0, -17.6), 1.2, 2.6)
		_brazier(Vector3(MID + side * 6.2, 8.0, -29.6), 1.4, 3.6)
		# the wall that closes the back, up to the door
		var out: float = -24.6 if side < 0.0 else 19.6
		_masonry(Vector2(minf(MID + side * 2.3, out), BACK), Vector2(maxf(MID + side * 2.3, out), BACK), 7.8, 17.0, 1.3, NAN, 0.03)
		_bays(Vector2(out, BACK + 1.0), Vector2(out, -11.0), 7.9, "aba", side > 0.0)
	_at_box("flag", Vector3(MID, 14.6, BACK), Vector3(5.0, 4.6, 1.3), 0.7)
	_block(Vector3(MID, 14.8, BACK), Vector3(5.0, 4.8, 1.3))
	_piece("gate_frame", Vector3(MID, 8.0, BACK + 0.35), 0.0, Vector3(1.0, 1.0, 0.75))
	_piece(_own("court_castle", "a", "castle", CASTLE).resource_path, Vector3(MID - 3.0, 7.2, -60.0))
	for tower: Array in [[Vector3(-29.5, 0.0, -13.0), 3.6, 21.0, "b", 1.15], [Vector3(27.5, 0.0, -14.0), 3.2, 17.0, "c", 0.95], [Vector3(26.5, 0.0, 18.0), 3.0, 15.0, "b", 0.95]]:
		_tower(tower[0], tower[1], tower[2], tower[3], tower[4])
	for i: int in 6:
		_piece(["graves_round", "graves_slab", "graves_chained"][i % 3], Vector3(-19.5 + 4.2 * (i % 3), 8.0, -16.0 - 5.0 * (i / 3)), _chance.randf_range(60.0, 120.0), Vector3.ONE * 1.1, Vector3(_chance.randf_range(-6, 6), 0.0, _chance.randf_range(-8, 8)))


func _throne() -> void:
	const WIDE: float = 9.0
	_flags(Rect2(DAIS.x - WIDE * 0.5, DAIS.z - 4.6, WIDE, 7.6), DAIS.y, Vector3.ZERO, 1.4, 0.0)
	_steps(DAIS.x, DAIS.z + 4.0, 0.0, WIDE, 2, 0.3, 0.5)
	for side: float in [-1.0, 1.0]:
		_masonry(Vector2(DAIS.x + side * WIDE * 0.5, DAIS.z - 4.6), Vector2(DAIS.x + side * WIDE * 0.5, DAIS.z + 3.0), 0.0, 0.6, 0.5, NAN, 0.0, false)
		_brazier(Vector3(DAIS.x + side * 6.6, 0.0, DAIS.z + 3.4), 1.2, 3.6)
		_piece("candles", Vector3(DAIS.x + side * 3.5, DAIS.y, DAIS.z + 0.8), 30.0 * side, Vector3.ONE * 1.5)
		_piece("candles", Vector3(DAIS.x + side * 3.8, DAIS.y, DAIS.z - 0.3), 80.0 * side, Vector3.ONE * 1.2)
	_masonry(Vector2(DAIS.x - WIDE * 0.5, DAIS.z - 4.6), Vector2(DAIS.x + WIDE * 0.5, DAIS.z - 4.6), 0.0, 0.6, 0.5, NAN, 0.0, false)
	_piece("throne", DAIS + Vector3(0.0, 0.0, -1.2), 0.0, Vector3.ONE * THRONE)
	for turn: float in [0.0, 45.0]:
		_block(DAIS + Vector3(0.0, 1.0, -1.2), Vector3(4.6, 2.0, 4.6), turn)
	_block(DAIS + Vector3(0.0, 3.0, -2.0), Vector3(2.6, 6.0, 1.6))
	_light(DAIS + Vector3(0.0, 4.2, 4.6), 9.0, 2.6, Color(1.0, 0.72, 0.42), true)


## From the door behind the throne, under the castle: down the narrow stairs, between the cells, to where the wall gave way.
func _dungeon() -> void:
	_steps(0.0, 0.0, 0.0, 4.4, 26, 0.3077, 0.5, 180.0, Vector3(MID, 0.0, FOOT))
	for side: float in [-1.0, 1.0]:
		var x: float = MID + side * 2.5
		_masonry(Vector2(x, BACK - 0.6), Vector2(x, FOOT), -0.4, 12.4, 0.6, 4.6, 0.0)
	var slope: float = atan2(8.0, 13.0)
	for i: int in 15:
		var z: float = BACK - 0.6 - 0.9 * i
		_at_box("flag", Vector3(MID, 8.0 + (z - BACK) * 0.6154 + 4.1, z), Vector3(5.4, 0.9, 0.95), _chance.randf_range(0.35, 0.6))
	_block(Vector3(MID, 8.4, (BACK + FOOT) * 0.5), Vector3(5.4, 0.8, 16.0), 0.0, null, -slope)
	for at: float in [0.3, 0.75]:
		var z: float = lerpf(BACK, FOOT, at)
		_torch(Vector3(MID - 2.15, lerpf(8.0, 0.0, at) + 1.7, z), 90.0, 2.0)
	_light(Vector3(MID, 3.6, FOOT - 3.0), 9.0, 2.0)
	# the corridor
	_flags(Rect2(MID - HALF - CELL, DEEP_END, (HALF + CELL) * 2.0, FOOT - DEEP_END), 0.0, Vector3.ZERO, 1.3, 0.02)
	var long: float = (FOOT - DEEP_END) / BAYS
	for side: float in [-1.0, 1.0]:
		_masonry(Vector2(minf(MID + side * 2.2, MID + side * (HALF + CELL)), FOOT), Vector2(maxf(MID + side * 2.2, MID + side * (HALF + CELL)), FOOT), 0.0, HIGH, 0.7, NAN, 0.0)
		_masonry(Vector2(MID + side * (HALF + CELL), FOOT), Vector2(MID + side * (HALF + CELL), DEEP_END), 0.0, HIGH, 0.7, NAN, 0.0)
		# the wall at the end, broken in the middle
		var near: float = MID + side * 2.0
		var far: float = MID + side * (HALF + CELL)
		_masonry(Vector2(minf(near, far), DEEP_END), Vector2(maxf(near, far), DEEP_END), 0.0, HIGH, 1.2, NAN, 0.0)
		for i: int in 7:
			_box("flag", Transform3D(Basis.from_euler(Vector3(_chance.randf(), _chance.randf(), _chance.randf()) * 0.7), Vector3(near - side * _chance.randf_range(-0.1, 0.45), 0.4 + i * 0.62, DEEP_END + _chance.randf_range(-0.2, 0.3))), Vector3(0.9, 0.55, 0.9), _chance.randf_range(0.5, 0.9))
		for i: int in BAYS + 1:
			var z: float = FOOT - long * i
			if i > 0 and i < BAYS:
				_masonry(Vector2(minf(MID + side * HALF, far), z), Vector2(maxf(MID + side * HALF, far), z), 0.0, HIGH, 0.7, NAN, 0.0)
				_at_box("trim", Vector3(MID + side * HALF, HIGH * 0.5, z), Vector3(1.1, HIGH, 1.2), 0.75)
				_block(Vector3(MID + side * HALF, HIGH * 0.5, z), Vector3(1.1, HIGH, 1.2))
			if i < BAYS:
				_cell(side, z - long * 0.5, long - 1.2, i)
	for i: int in BAYS:
		if i > 0:
			_arch(Vector3(MID, 0.0, FOOT - long * i), 0.0, HALF - 0.6, 3.0, HIGH - 0.4, 0.8)
	var z: float = FOOT
	while z > DEEP_END:
		for i: int in 9:
			_at_box("flag", Vector3(MID + (i - 4) * 2.0, HIGH + 0.4 + _chance.randf_range(-0.08, 0.05), z - 0.6), Vector3(1.96, 0.8, 1.16), _chance.randf_range(0.25, 0.5))
		z -= 1.2
	_block(Vector3(MID, HIGH + 0.5, (FOOT + DEEP_END) * 0.5), Vector3((HALF + CELL) * 2.0, 0.8, FOOT - DEEP_END))
	# what is behind the breach: rock, and the light of the captive sky
	_flags(Rect2(MID - 4.0, DEEP_END - 6.0, 8.0, 6.0), 0.0, Vector3.ZERO, 1.3, 0.1)
	for side: float in [-1.0, 1.0]:
		_piece("rock_face_01", Vector3(MID + side * 4.4, -1.0, DEEP_END - 3.5), 90.0 * side, Vector3.ONE * 0.9)
		_block(Vector3(MID + side * 3.4, 3.0, DEEP_END - 3.5), Vector3(1.0, 8.0, 7.0))
	_at_box("flag", Vector3(MID, 3.4, DEEP_END - 6.6), Vector3(10.0, 9.0, 1.0), 0.25)
	_at_box("flag", Vector3(MID, HIGH + 1.0, DEEP_END - 3.0), Vector3(10.0, 1.2, 7.0), 0.25)
	_light(Vector3(MID, 2.2, DEEP_END - 2.4), 13.0, 6.5, Color(0.50, 0.36, 1.0), true)
	_light(Vector3(MID, 2.6, DEEP_END + 3.0), 11.0, 2.6, Color(0.50, 0.36, 1.0))
	for i: int in 8:
		_piece(["rock_moss_set_01_a", "rock_moss_set_01_c", "rock_moss_set_02_c"][i % 3], Vector3(MID + (_chance.randf_range(1.7, 3.0)) * (1.0 if i % 2 else -1.0), 0.05, DEEP_END + _chance.randf_range(-0.6, 1.8)), _chance.randf() * 360.0, Vector3.ONE * _chance.randf_range(0.7, 1.3))


## No tree of the hills comes up through the dungeon, and nothing of the outside is seen from it.
func _clear_the_way() -> void:
	for piece: Node in _root.get_node(^"Pieces").get_children():
		var it: MeshInstance3D = piece as MeshInstance3D
		if it == null or it.position.z > BACK - 1.0 or absf(it.position.x - MID) > 24.0 or it.position.z < DEEP_END - 24.0:
			continue
		for wild: String in ["conifer", "dead_tree", "cliff", "rock_face"]:
			if it.mesh.resource_path.contains(wild):
				it.free()
				break


## Bars, what is left of who was kept there, and chains from the wall. Some of the doors were left open.
func _cell(side: float, middle: float, wide: float, number: int) -> void:
	var x: float = MID + side * HALF
	var is_open: bool = (number + (1 if side > 0.0 else 0)) % 3 == 1
	var count: int = int(wide / 0.24)
	for i: int in count + 1:
		var z: float = middle - wide * 0.5 + wide * i / count
		if is_open and absf(z - middle) < 0.75:
			continue
		_prism("iron", Vector3(x, 0.0, z), 0.032, HIGH - 1.0, 6, 0.9)
	for y: float in [0.25, 2.35, HIGH - 1.0]:
		if is_open and y < 2.3:
			for half: float in [-1.0, 1.0]:
				_at_box("iron", Vector3(x, y, middle + half * (wide * 0.25 + 0.375)), Vector3(0.07, 0.09, wide * 0.5 - 0.75))
		else:
			_at_box("iron", Vector3(x, y, middle), Vector3(0.07, 0.09, wide))
	_at_box("trim", Vector3(x, HIGH - 0.45, middle), Vector3(0.8, 0.95, wide + 0.4), 0.6)
	# nobody goes in: the open ones are only to be looked at
	_block(Vector3(x, HIGH * 0.5, middle), Vector3(0.4, HIGH, wide))
	if is_open:
		var leaf: Transform3D = Transform3D(Basis(Vector3.UP, side * 1.1), Vector3(x, 0.0, middle + 0.75))
		for i: int in 7:
			_box("iron", leaf * Transform3D(Basis.IDENTITY, Vector3(-side * 0.02, 1.2, -0.22 * i)), Vector3(0.05, 2.2, 0.05))
		for y: float in [0.25, 1.2, 2.25]:
			_box("iron", leaf * Transform3D(Basis.IDENTITY, Vector3(-side * 0.02, y, -0.66)), Vector3(0.06, 0.08, 1.4))
	var back: float = MID + side * (HALF + CELL - 0.5)
	for off: float in [-0.7, 0.7]:
		for i: int in 9:
			_box("iron", Transform3D(Basis(Vector3.UP, PI * 0.5 * (i % 2)), Vector3(back, 2.9 - 0.15 * i, middle + off)), Vector3(0.09, 0.17, 0.03))
	var inside: Vector3 = Vector3(MID + side * (HALF + CELL * 0.55), 0.02, middle)
	match number % 5:
		0:
			_piece("broken_knight", inside, 90.0 * side, Vector3.ONE * 0.9)
		1:
			_piece("wooden_bucket_01", inside + Vector3(0.5 * side, 0.0, 1.0), 40.0, Vector3.ONE * 1.1)
			_piece("wooden_stool_01", inside + Vector3(0.0, 0.0, -0.8), 10.0, Vector3.ONE, Vector3(80.0, 0.0, 0.0))
		2:
			for i: int in 6:
				_piece("candles", inside + Vector3(_chance.randf_range(-0.8, 0.8), 0.0, _chance.randf_range(-1.0, 1.0)), _chance.randf() * 360.0, Vector3.ONE * _chance.randf_range(0.8, 1.3))
			_light(inside + Vector3.UP * 0.8, 5.0, 1.8)
		3:
			_piece("broken_crate", inside + Vector3(0.4 * side, 0.0, 0.8), 25.0)
			_piece("rubble", inside + Vector3(0.0, 0.0, -0.8), 25.0, Vector3.ONE * 0.6)
		4:
			_piece("graves_slab", inside, 10.0, Vector3.ONE * 0.8, Vector3(-70.0, 0.0, 0.0))
	if number % 2 == (0 if side > 0.0 else 1):
		_torch(Vector3(MID + side * (HALF - 0.62), 2.1, middle - wide * 0.5 - 0.6), -90.0 * side, 3.4)


## The flame of the torch of the map, and its light on the stone.
func _torch(at: Vector3, turn: float, power: float) -> void:
	_add((load("res://scenes/props/wall_torch.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE), "Torch")
	var torch: Node3D = _root.get_child(-1)
	torch.position = at
	torch.rotation_degrees.y = turn
	_light(at + Basis(Vector3.UP, deg_to_rad(turn)) * Vector3(0.0, 0.7, 0.7), 9.0, power)


## The props of the old square that are not on what changed.
func _props() -> void:
	var all: Node3D = (load("res://scenes/areas/props_court.tscn") as PackedScene).instantiate()
	for prop: Node3D in all.get_children():
		if prop.position.z < 14.0 or prop.scene_file_path == "":
			continue
		var twin: Node3D = (load(prop.scene_file_path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		_add(twin, String(prop.name))
		twin.transform = prop.transform
	all.free()


## Where the enemies walk: only the yard.
func _bake() -> void:
	var path: String = "res://scenes/areas/lobby_throne.tscn"
	var place: Node3D = (load(path) as PackedScene).instantiate()
	place.set_script(null)
	root.add_child(place)
	var mesh: NavigationMesh = NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = 1
	mesh.cell_size = ProjectSettings.get_setting("navigation/3d/default_cell_size", 0.25)
	mesh.cell_height = ProjectSettings.get_setting("navigation/3d/default_cell_height", 0.25)
	mesh.agent_radius = 1.0
	mesh.agent_height = 3.0
	mesh.agent_max_climb = 0.25
	mesh.filter_baking_aabb = AABB(Vector3(-24.0, -1.0, -8.0), Vector3(43.0, 5.0, 24.0))
	var source: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, place)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	print("walk: %d polygons" % mesh.get_polygon_count())
	ResourceSaver.save(mesh, _out + "walk.res")
	place.free()
