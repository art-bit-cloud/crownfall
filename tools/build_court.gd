extends "res://tools/build_sketches.gd"
## Builds the square of the lobby: the court in steps at the foot of the castle, around the crown that fell from the sky.
## Usage: godot --headless --path . -s res://tools/build_court.gd

const MODELS: String = "res://assets/models/map/"
const CRATER: float = 8.6
## Between the middles of the two piers of a bay of wall as it was made, 10 m high.
const BAY: float = 7.75
const STONE: Dictionary = {"saturation": 0.35, "tint": Vector3(0.86, 0.88, 0.94), "metal": 0.0, "moss": 0.35, "opens": false}

var _walls: Dictionary[String, ArrayMesh] = {}


func _build() -> void:
	_out = "res://assets/map/court/"
	_script = "res://scenes/areas/lobby_court.gd"
	DirAccess.make_dir_recursive_absolute(_out)
	_court()


## One object of a model made for this place, with its own colors, saved as a mesh of the map.
func _own(title: String, part: String, shader: String, values: Dictionary) -> ArrayMesh:
	var source: Node = (load(MODELS + title + ".glb") as PackedScene).instantiate()
	var found: MeshInstance3D = source.find_child(part, true, false)
	var old: BaseMaterial3D = found.mesh.surface_get_material(0)
	var path: String = _out + "%s_%s.tres" % [title, part]
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load("res://scenes/areas/shaders/%s.gdshader" % shader)
	material.set_shader_parameter("color_map", old.albedo_texture)
	material.set_shader_parameter("normal_map", old.normal_texture)
	material.set_shader_parameter("orm_map", old.roughness_texture)
	for key: String in values:
		material.set_shader_parameter(key, values[key])
	ResourceSaver.save(material, path)
	material.take_over_path(path)
	var mesh: ArrayMesh = found.mesh.duplicate()
	mesh.surface_set_material(0, material)
	path = _out + "%s_%s.res" % [title, part]
	ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	mesh.take_over_path(path)
	source.free()
	return mesh


## Bays of wall from a to b (x, z), standing side by side with a shared pier. Every other one is turned, so that no two neighbours look the same.
## kinds: one letter for each bay (see court_wall in art/map/pieces.py); "." leaves it open.
func _bays(a: Vector2, b: Vector2, base: float, kinds: String, first: bool = false, solid: bool = true) -> void:
	var way: Vector2 = b - a
	var wide: float = way.length() / kinds.length()
	var turn: float = -rad_to_deg(way.angle())
	var size: float = wide / BAY
	for i: int in kinds.length():
		if kinds[i] == ".":
			continue
		var at: Vector2 = a + way.normalized() * wide * (i + 0.5)
		var flip: bool = (i % 2 == 1) != first
		if not _walls.has(kinds[i]):
			_walls[kinds[i]] = _own("court_wall", kinds[i], "prop", STONE)
		_piece(_walls[kinds[i]].resource_path, Vector3(at.x, base - 0.12, at.y), turn + (180.0 if flip else 0.0), Vector3.ONE * size)
	if solid:
		var middle: Vector2 = (a + b) * 0.5
		_block(Vector3(middle.x, base + 6.0, middle.y), Vector3(way.length() + 1.0, 12.0, 1.5 * size), turn)


## Plain masonry: courses of worked stones, each with its own size, depth and tone, over a dark heart. top_b: the height at b, when the top climbs.
func _masonry(a: Vector2, b: Vector2, base: float, top: float, thick: float, top_b: float = NAN, lost: float = 0.10, body: bool = true) -> void:
	const COURSE: float = 0.46
	var way: Vector2 = b - a
	var long: float = way.length()
	var turn: float = -rad_to_deg(way.angle())
	var form: Transform3D = Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(a.x, 0.0, a.y))
	var end: float = top if is_nan(top_b) else top_b
	var row: int = 0
	while base + row * COURSE < maxf(top, end) - 0.05:
		var y: float = base + row * COURSE
		var x: float = -_chance.randf_range(0.0, 0.5)
		while x < long - 0.05:
			var from: float = maxf(x, 0.0)
			var wide: float = minf(x + _chance.randf_range(0.65, 1.35), long) - from
			x = from + wide
			var here: float = lerpf(top, end, (from + wide * 0.5) / long)
			if y + COURSE * 0.5 > here or wide < 0.05:
				continue
			# only stones of the last course fall
			if y + COURSE * 1.5 > here and _chance.randf() < lost * 3.0:
				continue
			var out: float = _chance.randf_range(-0.05, 0.07)
			var lean: Basis = Basis.from_euler(Vector3(_chance.randf_range(-1, 1), _chance.randf_range(-1, 1), _chance.randf_range(-1, 1)) * 0.012)
			_box("flag", form * Transform3D(lean, Vector3(from + wide * 0.5, y + COURSE * 0.5, 0.0)), Vector3(wide - 0.035, COURSE - 0.03, thick + out), _chance.randf_range(0.55, 1.05))
			_box("flag", form * Transform3D(Basis.IDENTITY, Vector3(from + wide * 0.5, y + COURSE * 0.5 - 0.02, 0.0)), Vector3(wide + 0.02, COURSE + 0.02, thick - 0.16), 0.22)
		row += 1
	if body:
		var high: float = maxf(top, end) + 3.0 - base
		_block(form * Vector3(long * 0.5, base + high * 0.5, 0.0), Vector3(long, high, thick), turn)


func _great_crown(at: Vector3, size: float, tilt: Vector3, crater: float) -> void:
	var metal: Dictionary = {"saturation": 0.70, "tint": Vector3(0.95, 0.88, 0.82), "metal": 0.60, "moss": 0.0}
	var crown: MeshInstance3D = _add(MeshInstance3D.new(), "Crown")
	crown.mesh = _own("court_crown", "a", "crown", metal)
	crown.position = at
	crown.basis = Basis.from_euler(tilt * PI / 180.0) * Basis.from_scale(Vector3.ONE * size)
	var top: float = -INF
	for corner: Vector3 in crown.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		top = maxf(top, (crown.transform * corner).y)
	print("the crown goes up to %.1f m" % top)
	var ring: CylinderShape3D = CylinderShape3D.new()
	ring.radius = crater - 0.5
	ring.height = 14.0
	var shape: CollisionShape3D = _add(CollisionShape3D.new(), "Crown", _solids)
	shape.shape = ring
	shape.position = Vector3(at.x, 6.0, at.z)
	_crater(Vector3(at.x, 0.0, at.z), crater)
	# The spire that broke off lies on the lip, its point toward who arrives.
	var spire: MeshInstance3D = _add(MeshInstance3D.new(), "Spire")
	metal["hot_height"] = 0.02
	spire.mesh = _own("court_crown", "b", "crown", metal)
	spire.position = Vector3(at.x + 5.6, 0.10, at.z + crater - 0.2)
	spire.basis = Basis.from_euler(Vector3(24.0, 38.0, 4.0) * PI / 180.0) * Basis.from_scale(Vector3.ONE * size)
	_block(spire.position + Vector3.UP * 0.6, Vector3(7.0, 1.4, 1.4), 38.0)
	_fire(Vector3(at.x, 0.0, at.z), 4.6)


## The hole: burnt earth, a broken lip, slabs lifted all around and pointing away from the blow.
func _crater(at: Vector3, crater: float) -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS: int = 26
	const SIDES: int = 96
	for j: int in RINGS + 1:
		for i: int in SIDES + 1:
			var away: float = (crater + 1.2) * j / RINGS
			var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (i % SIDES) / SIDES)
			var rough: float = _noise.get_noise_2d(way.x * away * 6.0, way.z * away * 6.0)
			var fine: float = _noise.get_noise_2d(way.x * away * 21.0 + 60.0, way.z * away * 21.0)
			var high: float = -1.9 + 1.75 * smoothstep(crater * 0.45, crater, away) + 0.42 * exp(-pow((away - crater * 0.95) / 0.7, 2.0)) * (0.7 + rough) + rough * 0.35 + fine * 0.16 - 0.9 * smoothstep(crater + 0.2, crater + 1.2, away)
			tool.add_vertex(way * away + Vector3.UP * high)
	for j: int in RINGS:
		for i: int in SIDES:
			var k: int = j * (SIDES + 1) + i
			for index: int in [k, k + SIDES + 1, k + SIDES + 2, k, k + SIDES + 2, k + 1]:
				tool.add_index(index)
	tool.generate_normals()
	var hole: ArrayMesh = tool.commit()
	var sheet: ShaderMaterial = ShaderMaterial.new()
	sheet.shader = load("res://scenes/areas/shaders/embers.gdshader")
	sheet.set_shader_parameter("radius", crater)
	hole.surface_set_material(0, sheet)
	var bed: MeshInstance3D = _add(MeshInstance3D.new(), "Crater")
	bed.mesh = hole
	bed.position = at
	for ring: Array in [[crater - 1.5, 21, 0.62, -0.75], [crater - 0.45, 27, 0.42, -0.25], [crater + 0.45, 30, 0.22, 0.0]]:
		for i: int in ring[1] as int:
			if _chance.randf() < 0.16:
				continue
			var angle: float = TAU * (i + _chance.randf_range(-0.3, 0.3)) / (ring[1] as int)
			var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, angle)
			var size: Vector3 = Vector3(_chance.randf_range(0.9, 1.9), _chance.randf_range(0.22, 0.4), _chance.randf_range(0.9, 1.8))
			var form: Basis = Basis(Vector3.UP, angle) * Basis(Vector3.BACK, (ring[2] as float) * _chance.randf_range(0.4, 1.3)) * Basis.from_euler(Vector3(_chance.randf_range(-0.2, 0.2), _chance.randf_range(-0.4, 0.4), 0.0))
			_box("flag", Transform3D(form, at + way * ((ring[0] as float) + _chance.randf_range(-0.3, 0.3)) + Vector3.UP * ((ring[3] as float) + _chance.randf_range(-0.1, 0.12))), size, _chance.randf_range(0.28, 0.6))
	for i: int in 70:
		var out: float = crater + _chance.randf_range(-3.0, 1.9)
		var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, _chance.randf() * TAU) * out
		_piece(["rock_moss_set_02_a", "rock_moss_set_02_c", "rubble", "rock_moss_set_02_e", "rock_moss_set_01_a"][i % 5], at + way + Vector3.UP * minf((out - crater) * 0.45, 0.0), _chance.randf() * 360.0, Vector3.ONE * _chance.randf_range(0.3, 1.0), Vector3(_chance.randf_range(-25, 25), 0.0, _chance.randf_range(-25, 25)))


## Tongues of fire standing at different depths: seen from anywhere they make one body.
func _fire(at: Vector3, radius: float) -> void:
	var heart: Node3D = _add(Node3D.new(), "Heart")
	heart.position = at
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2.ONE
	card.center_offset = Vector3(0.0, 0.5, 0.0)
	var burn: ShaderMaterial = ShaderMaterial.new()
	burn.shader = load("res://scenes/areas/shaders/blaze.gdshader")
	card.material = burn
	for ring: Array in [[0.0, 1, 12.0, 11.0], [0.36, 4, 8.6, 7.6], [0.7, 7, 5.4, 5.4], [1.0, 11, 3.0, 3.8]]:
		for i: int in ring[1] as int:
			var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + _chance.randf_range(-0.25, 0.25)) / (ring[1] as int)) * radius * (ring[0] as float) * _chance.randf_range(0.85, 1.1)
			var tongue: MeshInstance3D = _add(MeshInstance3D.new(), "Tongue", heart)
			tongue.mesh = card
			tongue.position = way + Vector3.UP * (-1.7 + 0.6 * (ring[0] as float))
			tongue.scale = Vector3(_chance.randf_range(0.85, 1.15) * (ring[3] as float), _chance.randf_range(0.8, 1.2) * (ring[2] as float), 1.0)
			tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tongue.extra_cull_margin = 5.0
	_light(at + Vector3.UP * 4.5, 32.0, 9.0, FIRE_LIGHT, true)
	_light(at + Vector3.UP * 1.0, 12.0, 6.0)
	# The heat of the crater on the outside of the ring, where people come from.
	_light(at + Vector3(6.0, 1.5, 9.5), 11.0, 3.2)
	_light(at + Vector3(-7.0, 1.5, 8.0), 10.0, 2.6)


func _court() -> void:
	_open("court", Vector3(3.0, 3.0, 26.0))
	_sky(Vector3(-0.62, 0.55, 0.30), Color(0.020, 0.025, 0.042), 40.0, 230.0, 1.5)
	var crater: Vector3 = Vector3(-8.0, 0.0, CRATER)
	# The way in: a landing three metres over the court.
	_flags(Rect2(-10.0, 21.0, 26.0, 14.0), 3.0)
	_steps(0.0, 0.0, 0.0, 21.0, 10, 0.3, 0.5, 180.0, Vector3(1.0, 0.0, 16.0))
	# On both sides of the steps the court goes on to the foot of the landing.
	_flags(Rect2(-10.0, 16.0, 26.0, 5.0), 0.0)
	_masonry(Vector2(-10.0, 21.0), Vector2(16.0, 21.0), 0.0, 2.9, 0.5, NAN, 0.0, false)
	_masonry(Vector2(11.7, 20.7), Vector2(16.0, 20.7), 0.0, 4.1, 0.9)
	_masonry(Vector2(11.7, 15.9), Vector2(11.7, 20.9), 0.0, 0.8, 0.6, 3.6)
	for x: float in [-9.0, 12.6]:
		_piece("statue", Vector3(x, 0.0, 14.8), 180.0, Vector3.ONE * 1.1)
		_block(Vector3(x, 2.5, 14.6), Vector3(1.5, 5.0, 1.5))
	_bays(Vector2(-10.0, 35.0), Vector2(16.0, 35.0), 3.0, "aab")
	_piece("gate_frame", Vector3(3.0, 3.0, 34.0), 180.0)
	for side: float in [-1.0, 1.0]:
		_piece("gate_door", Vector3(3.0 + side * 1.1, 3.0, 34.0), 180.0)
		_brazier(Vector3(3.0 + side * 7.6, 3.0, 23.0), 1.3, 4.2)
	_bays(Vector2(-10.0, 35.0), Vector2(-10.0, 16.0), 0.0, "ab")
	_bays(Vector2(16.0, 35.0), Vector2(16.0, 16.0), 0.0, "ba", true)
	_flags(Rect2(-24.0, -10.0, 43.0, 26.0), 0.0, crater, 1.9)
	_bays(Vector2(-30.0, 16.0), Vector2(-10.0, 16.0), 0.0, "ba")
	_bays(Vector2(16.0, 16.0), Vector2(25.0, 16.0), 0.0, "a")
	# Shops under the arcades, on both sides, one step over the court.
	for side: float in [-1.0, 1.0]:
		var front: float = -23.0 if side < 0.0 else 18.0
		var back: float = front + side * 7.0
		_bays(Vector2(back, 16.0), Vector2(back, -10.0), 0.4, "aba" if side < 0.0 else "aab", side > 0.0)
		_flags(Rect2(minf(front, back), -10.0, 7.0, 26.0), 0.4, Vector3.ZERO, 1.3)
		_block(Vector3(front - side * 0.2, 0.1, 3.0), Vector3(1.6, 0.6, 26.0), 0.0, _floor)
		for at: float in [11.6, 3.0, -5.6]:
			_rib(Vector3(front, 0.0, at), 90.0, 4.0, 4.6, 9.6, 0.7, 1.0, 0.0, 1.0 if at > -5.0 else 0.3)
		for z: float in [16.0, 7.2, -1.2, -10.0]:
			_pier(Vector3(front - side * 0.1, 0.0, z), 6.0, 0.85)
			if z < 9.0 and z > -9.0:
				_bays(Vector2(front + side * 1.0, z), Vector2(back, z), 0.3, "d", z > 0.0)
	# The great stairs: two flights, up to the terrace of the portal, eight metres over the court.
	const STAIR: float = 8.5
	_steps(STAIR, -8.0, 0.0, 13.0, 13, 0.308)
	_flags(Rect2(STAIR - 6.5, -19.0, 13.0, 4.5), 4.0, Vector3.ZERO, 1.5, 0.0)
	_steps(STAIR, -19.0, 4.0, 13.0, 13, 0.308)
	_flags(Rect2(-24.0, -40.0, 43.0, 14.5), 8.0)
	_masonry(Vector2(STAIR + 7.0, -25.4), Vector2(19.4, -25.4), 6.0, 9.4, 0.8)
	_bays(Vector2(-24.0, -10.4), Vector2(STAIR - 7.2, -10.4), 0.0, "aba")
	_masonry(Vector2(-24.0, -11.7), Vector2(STAIR - 7.2, -11.7), 0.0, 8.0, 0.5, NAN, 0.0, false)
	_flags(Rect2(-24.0, -25.6, STAIR + 17.0, 14.4), 8.0)
	_masonry(Vector2(STAIR + 7.0, -10.0), Vector2(25.0, -10.0), 0.0, 9.2, 1.2, 11.0)
	for side: float in [-1.0, 1.0]:
		var x: float = STAIR + side * 7.0
		# the sides of the stairs climb with them
		_masonry(Vector2(x, -7.9), Vector2(x, -14.5), 0.0, 1.3, 1.1, 5.2, 0.02, false)
		_masonry(Vector2(x, -14.5), Vector2(x, -19.0), 0.0, 5.2, 1.1, NAN, 0.02, false)
		_masonry(Vector2(x, -19.0), Vector2(x, -25.6), 0.0, 5.4, 1.1, 9.2, 0.02, false)
		_block(Vector3(x, 6.0, -17.0), Vector3(1.1, 16.0, 18.4))
		_piece("statue", Vector3(x, 0.0, -6.9), 0.0, Vector3.ONE * 1.35)
		_block(Vector3(x, 3.0, -6.9), Vector3(1.8, 6.0, 1.8))
		_brazier(Vector3(STAIR + side * 5.4, 4.0, -17.6), 1.2, 2.6)
		_brazier(Vector3(STAIR + side * 7.4, 8.0, -28.0), 1.4, 3.0)
	_masonry(Vector2(STAIR + 8.3, -10.0), Vector2(STAIR + 8.3, -26.0), 0.0, 4.6, 1.0, 8.0, 0.0, false)
	_bays(Vector2(STAIR + 8.6, -10.0), Vector2(STAIR + 8.6, -26.4), 4.2, "ab")
	_portal(Vector3(STAIR, 8.0, -33.5), 1.2)
	# The castle: the wall behind the terrace, its towers and the keep.
	_wall(Vector2(-26.0, -40.0), Vector2(24.0, -40.0), 0.0, 25.0, 2.0, [{"at": 34.5, "half": 5.6, "sill": 10.5, "spring": 17.0, "apex": 22.5}, {"at": 10.0, "half": 2.4, "sill": 14.0, "spring": 18.0, "apex": 21.0}, {"at": 19.0, "half": 2.4, "sill": 14.0, "spring": 18.0, "apex": 21.0}], 2.0)
	for tower: Array in [[Vector3(-26.0, 0.0, -38.0), 5.0, 32.0], [Vector3(21.5, 0.0, -36.0), 4.4, 36.0], [Vector3(-3.0, 0.0, -41.5), 3.2, 34.0], [Vector3(-28.0, 0.0, -10.0), 3.6, 24.0], [Vector3(24.5, 0.0, 16.0), 3.2, 20.0]]:
		_prism("wall", tower[0], tower[1], tower[2], 10, 0.9)
		_prism("trim", tower[0] + Vector3.UP * (tower[2] as float), (tower[1] as float) * 1.12, 1.2, 10, 0.8)
		_prism("wall", tower[0] + Vector3.UP * (tower[2] + 1.2), (tower[1] as float) * 1.05, (tower[1] as float) * 2.6, 10, 0.45, 0.05)
	_bays(Vector2(-24.0, -11.0), Vector2(-24.0, -39.0), 7.9, "aba")
	_masonry(Vector2(-24.6, -10.0), Vector2(-24.6, -40.0), 0.0, 8.0, 0.6, NAN, 0.0, false)
	_bays(Vector2(19.0, -25.4), Vector2(19.0, -40.0), 7.9, "ba", true)
	_piece("castle", Vector3(-6.0, -4.0, -86.0), 0.0, Vector3.ONE * 1.45)
	_great_crown(Vector3(-8.0, -1.15, 0.0), 1.0, Vector3(-3.0, -20.0, 3.0), CRATER)
	_place(&"forge", Vector3(-27.6, 0.4, 11.5), 90.0)
	_place(&"mirror", Vector3(-28.0, 0.4, 3.0), 90.0)
	_place(&"merchant", Vector3(22.9, 0.4, 11.5), -90.0)
	_place(&"board", Vector3(23.6, 0.4, 3.0), -90.0)
	_place(&"portal", Vector3(STAIR, 8.0, -33.5), 0.0)
	_fallen(Vector3(-20.0, 0.0, -7.5), 1.8, 12)
	_fallen(Vector3(-20.0, 8.0, -20.0), 3.5, 16)
	_fallen(Vector3(14.0, 0.0, 13.0), 1.6, 9)
	_piece("dead_tree_a", Vector3(-17.0, 8.0, -20.0), 40.0, Vector3.ONE * 0.8)
	_outside(36, 60.0, 90.0, -5.0)
	_root.set("views", [["general", Vector3(15.0, 17.0, 30.0), Vector3(-2.0, 3.0, -12.0)], ["above", Vector3(-2.0, 74.0, 26.0), Vector3(-2.0, 0.0, -9.0)],
		["shops", Vector3(4.0, 3.2, 8.0), Vector3(22.0, 3.0, 6.6)], ["shops_b", Vector3(-13.0, 3.0, 14.0), Vector3(-28.0, 2.8, 6.0)], ["crown", Vector3(4.5, 3.4, 15.0), Vector3(-7.0, 3.4, 1.0)], ["crown_near", Vector3(2.2, 2.2, 14.0), Vector3(-3.4, 1.2, 7.0)], ["crown_gap", Vector3(-19.0, 2.4, 8.5), Vector3(-8.0, 3.0, 0.0)], ["back", Vector3(4.0, 13.0, -14.0), Vector3(-2.0, 2.0, 10.0)]] as Array[Array])
	_close()
