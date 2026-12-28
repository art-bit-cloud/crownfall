extends "res://tools/build_sketches.gd"
## Builds the square of the lobby: the court in steps at the foot of the castle, around the crown that fell from the sky.
## Usage: godot --headless --path . -s res://tools/build_court.gd

const MODELS: String = "res://assets/models/map/"
const CRATER: float = 8.6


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
	spire.position = Vector3(at.x + 4.4, -0.05, at.z + crater + 0.3)
	spire.basis = Basis.from_euler(Vector3(4.0, -24.0, 7.0) * PI / 180.0) * Basis.from_scale(Vector3.ONE * size)
	_block(spire.position + Vector3.UP * 0.6, Vector3(6.2, 1.4, 1.2), -24.0)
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


func _court() -> void:
	_open("court", Vector3(3.0, 3.0, 26.0))
	_sky(Vector3(-0.62, 0.55, 0.30), Color(0.020, 0.025, 0.042), 40.0, 230.0, 1.5)
	var crater: Vector3 = Vector3(-8.0, 0.0, CRATER)
	# The way in: a landing three metres over the court.
	_flags(Rect2(-10.0, 21.0, 26.0, 14.0), 3.0)
	_steps(0.0, 0.0, 0.0, 21.0, 10, 0.3, 0.5, 180.0, Vector3(1.0, 0.0, 16.0))
	# On both sides of the steps the court goes on to the foot of the landing.
	_flags(Rect2(-10.0, 16.0, 26.0, 5.0), 0.0)
	_at_box("wall", Vector3(3.0, 1.3, 21.1), Vector3(26.0, 2.6, 0.3), 0.9)
	_wall(Vector2(11.5, 20.6), Vector2(16.0, 20.6), 0.0, 4.0, 0.9, [], 0.2)
	for x: float in [-9.0, 12.6]:
		_piece("statue", Vector3(x, 0.0, 14.8), 180.0, Vector3.ONE * 1.1)
		_block(Vector3(x, 2.5, 14.6), Vector3(1.5, 5.0, 1.5))
	_wall(Vector2(-10.0, 35.0), Vector2(16.0, 35.0), 0.0, 17.0, 1.6, [{"at": 13.0, "half": 3.4, "sill": 12.0, "spring": 13.0, "apex": 15.5}], 2.0)
	_piece("gate_frame", Vector3(3.0, 3.0, 34.0), 180.0)
	for side: float in [-1.0, 1.0]:
		_piece("gate_door", Vector3(3.0 + side * 1.1, 3.0, 34.0), 180.0)
		_brazier(Vector3(3.0 + side * 7.6, 3.0, 23.0), 1.3, 4.2)
	_wall(Vector2(-10.0, 35.0), Vector2(-10.0, 16.0), 0.0, 13.0, 1.4, [], 2.5)
	_wall(Vector2(16.0, 35.0), Vector2(16.0, 16.0), 0.0, 13.0, 1.4, [], 2.5)
	_flags(Rect2(-24.0, -10.0, 43.0, 26.0), 0.0, crater, 1.9)
	_wall(Vector2(-30.0, 16.0), Vector2(-10.0, 16.0), 0.0, 13.0, 1.4, [], 2.5)
	_wall(Vector2(16.0, 16.0), Vector2(25.0, 16.0), 0.0, 13.0, 1.4, [], 2.5)
	# Shops under the arcades, on both sides, one step over the court.
	for side: float in [-1.0, 1.0]:
		var front: float = -23.0 if side < 0.0 else 18.0
		var back: float = front + side * 7.0
		var bays: Array[Dictionary] = []
		for at: float in [4.6, 13.0, 21.4]:
			bays.append({"at": at, "half": 3.4, "sill": -1.0, "spring": 3.6, "apex": 8.8})
			for low: float in [-1.4, 1.4]:
				bays.append({"at": at + low, "half": 0.85, "sill": 10.0, "spring": 11.2, "apex": 13.0})
		_wall(Vector2(front, 16.0), Vector2(front, -10.0), 0.0, 14.5, 1.1, bays, 2.0)
		_wall(Vector2(back, 16.0), Vector2(back, -10.0), 0.0, 14.5, 1.1, [], 2.0)
		_flags(Rect2(minf(front, back), -10.0, 7.0, 26.0), 0.4, Vector3.ZERO, 1.3)
		_block(Vector3(front - side * 0.2, 0.1, 3.0), Vector3(1.6, 0.6, 26.0), 0.0, _floor)
		_at_box("wall", Vector3((front + back) * 0.5, 9.2, 3.0), Vector3(7.0, 0.7, 26.0), 0.6)
		for z: float in [16.0, 7.2, -1.2, -10.0]:
			_pier(Vector3(front - side * 0.5, 0.0, z), 9.4, 0.85)
			if z < 9.0:
				_wall(Vector2(front, z), Vector2(back, z), 0.0, 9.0, 0.8, [], 0.0)
			_piece("banner", Vector3(front - side * 1.6, 9.0, z), -90.0 * side, Vector3(1.0, 1.4, 1.0))
	# The great stairs: two flights, up to the terrace of the portal, eight metres over the court.
	const STAIR: float = 8.5
	_steps(STAIR, -8.0, 0.0, 13.0, 13, 0.308)
	_flags(Rect2(STAIR - 6.5, -19.0, 13.0, 4.5), 4.0, Vector3.ZERO, 1.5, 0.0)
	_steps(STAIR, -19.0, 4.0, 13.0, 13, 0.308)
	_flags(Rect2(-24.0, -40.0, 43.0, 14.5), 8.0)
	_wall(Vector2(STAIR + 7.0, -25.2), Vector2(19.4, -25.2), 6.0, 15.0, 0.8, [], 1.0)
	_wall(Vector2(-24.0, -10.4), Vector2(STAIR - 7.0, -10.4), 0.0, 9.2, 1.4, [{"at": 5.0, "half": 2.2, "sill": 0.6, "spring": 4.0, "apex": 6.6}, {"at": 12.0, "half": 2.2, "sill": 0.6, "spring": 4.0, "apex": 6.6}], 0.4)
	_wall(Vector2(-24.0, -11.4), Vector2(STAIR - 7.0, -11.4), 0.0, 9.0, 0.8, [], 0.0, false)
	_flags(Rect2(-24.0, -25.6, STAIR + 17.0, 14.4), 8.0)
	_wall(Vector2(STAIR + 7.0, -10.0), Vector2(19.0, -10.0), 0.0, 14.0, 1.4, [], 2.0)
	for side: float in [-1.0, 1.0]:
		var x: float = STAIR + side * 7.0
		for flight: int in 2:
			_at_box("wall", Vector3(x, 2.3 + flight * 4.0, -11.4 - flight * 11.0), Vector3(1.1, 6.6 + flight * 1.0, 7.4 + flight * 0.2), 0.9)
		_at_box("wall", Vector3(x, 2.4, -16.9), Vector3(1.1, 6.4, 5.0), 0.9)
		_block(Vector3(x, 6.0, -17.0), Vector3(1.1, 16.0, 18.4))
		_piece("statue", Vector3(x, 0.0, -6.9), 0.0, Vector3.ONE * 1.35)
		_block(Vector3(x, 3.0, -6.9), Vector3(1.8, 6.0, 1.8))
		_brazier(Vector3(STAIR + side * 5.4, 4.0, -17.6), 1.2, 2.6)
		_brazier(Vector3(STAIR + side * 7.4, 8.0, -28.0), 1.4, 3.0)
	_wall(Vector2(STAIR + 7.6, -10.0), Vector2(STAIR + 7.6, -26.0), 0.0, 15.0, 1.2, [], 2.0)
	_portal(Vector3(STAIR, 8.0, -33.5), 1.2)
	# The castle: the wall behind the terrace, its towers and the keep.
	_wall(Vector2(-26.0, -40.0), Vector2(24.0, -40.0), 0.0, 25.0, 2.0, [{"at": 34.5, "half": 5.6, "sill": 10.5, "spring": 17.0, "apex": 22.5}, {"at": 10.0, "half": 2.4, "sill": 14.0, "spring": 18.0, "apex": 21.0}, {"at": 19.0, "half": 2.4, "sill": 14.0, "spring": 18.0, "apex": 21.0}], 2.0)
	for tower: Array in [[Vector3(-26.0, 0.0, -38.0), 5.0, 32.0], [Vector3(21.5, 0.0, -36.0), 4.4, 36.0], [Vector3(-3.0, 0.0, -41.5), 3.2, 34.0], [Vector3(-28.0, 0.0, -10.0), 3.6, 24.0], [Vector3(24.5, 0.0, 16.0), 3.2, 20.0]]:
		_prism("wall", tower[0], tower[1], tower[2], 10, 0.9)
		_prism("trim", tower[0] + Vector3.UP * (tower[2] as float), (tower[1] as float) * 1.12, 1.2, 10, 0.8)
		_prism("wall", tower[0] + Vector3.UP * (tower[2] + 1.2), (tower[1] as float) * 1.05, (tower[1] as float) * 2.6, 10, 0.45, 0.05)
	_wall(Vector2(-24.0, -10.0), Vector2(-24.0, -40.0), 0.0, 16.0, 1.4, [], 2.5)
	_wall(Vector2(19.0, -25.0), Vector2(19.0, -40.0), 0.0, 17.0, 1.4, [], 2.5)
	_piece("castle", Vector3(-6.0, -4.0, -86.0), 0.0, Vector3.ONE * 1.45)
	_great_crown(Vector3(-8.0, -1.1, 0.0), 1.14, Vector3(-5.0, 30.0, 4.0), CRATER)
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
		["shops", Vector3(4.0, 3.2, 8.0), Vector3(22.0, 3.0, 6.6)], ["shops_b", Vector3(-13.0, 3.0, 14.0), Vector3(-28.0, 2.8, 6.0)], ["crown", Vector3(4.5, 3.4, 15.0), Vector3(-7.0, 3.4, 1.0)], ["crown_near", Vector3(-0.5, 1.8, 14.2), Vector3(-6.0, 1.4, 5.0)], ["back", Vector3(4.0, 13.0, -14.0), Vector3(-2.0, 2.0, 10.0)]] as Array[Array])
	_close()
