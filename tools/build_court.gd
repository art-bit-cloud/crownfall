extends "res://tools/build_sketches.gd"
## Builds the square of the lobby: the court in steps at the foot of the castle, around the crown that fell from the sky.
## Usage: godot --headless --path . -s res://tools/build_court.gd

const MODELS: String = "res://assets/models/map/"
const CRATER: float = 8.6
## Between the middles of the two piers of a bay of wall as it was made, 10 m high.
const BAY: float = 7.75
const STONE: Dictionary = {"moss": 0.35, "tint": Vector3(0.88, 0.89, 0.95)}

const CASTLE: Dictionary = {"saturation": 0.30, "tint": Vector3(1.15, 1.12, 1.15), "metal": 0.0, "moss": 0.0}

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
	if shader == "castle" or shader == "ruin":
		material.set_shader_parameter("stone_a", load("res://assets/textures/map/rock_wall_08_a.png"))
		material.set_shader_parameter("stone_b", load("res://assets/textures/map/rock_wall_08_b.png"))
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
			_walls[kinds[i]] = _own("court_wall", kinds[i], "ruin", STONE)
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


## A pointed arch of worked stones in two orders, on heads of piers. from and to: 0 is the left foot, 1 the right one; less than that is what stayed of it.
func _arch(middle: Vector3, turn: float, half: float, spring: float, apex: float, deep: float, from: float = 0.0, to: float = 1.0) -> void:
	var form: Transform3D = Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), middle)
	const STONES: int = 30
	for order: Array in [[0.0, 0.34, 0.62], [0.30, 0.42, 1.0], [0.68, 0.16, 1.14]]:
		for i: int in STONES:
			var share: float = (i + 0.5) / STONES
			if share < from or share > to or ((share - from < 0.06 and from > 0.0 or to - share < 0.06 and to < 1.0) and _chance.randf() < 0.45):
				continue
			var ends: Array[Vector2] = []
			for k: int in 2:
				var wide: float = half + (order[0] as float)
				var away: float = -cos(PI * (i + k) / STONES) * wide
				ends.append(Vector2(away, _point(away, wide, spring, apex + (order[0] as float) * 1.15)))
			var way: Vector2 = ends[1] - ends[0]
			var here: Vector2 = (ends[0] + ends[1]) * 0.5 + way.orthogonal().normalized() * -(order[1] as float) * 0.5
			var lean: Basis = Basis(Vector3.BACK, way.angle() + _chance.randf_range(-0.012, 0.012))
			_box("flag", form * Transform3D(lean, Vector3(here.x, here.y, _chance.randf_range(-0.02, 0.02))), Vector3(way.length() * 1.04 + (order[1] as float) * 0.10, order[1] as float, deep * (order[2] as float)), _chance.randf_range(0.6, 1.05))


## A round tower of courses of stone, with a head cut from the towers of the castle.
func _tower(at: Vector3, radius: float, height: float, head: String, head_size: float) -> void:
	const COURSE: float = 0.72
	for row: int in int(height / COURSE):
		var count: int = int(TAU * radius / 1.15)
		for i: int in count:
			var angle: float = TAU * (i + 0.5 * (row % 2)) / count
			var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, angle)
			_box("flag", Transform3D(Basis(Vector3.UP, angle), at + out * (radius - 0.3 + _chance.randf_range(-0.04, 0.06)) + Vector3.UP * (row + 0.5) * COURSE), Vector3(0.7, COURSE - 0.04, TAU * radius / count - 0.04), _chance.randf_range(0.5, 0.95))
	_prism("flag", at, radius - 0.15, height, 14, 0.2)
	_piece(_own("court_castle", head, "castle", CASTLE).resource_path, at + Vector3.UP * (height - 0.9 * head_size), _chance.randf() * 360.0, Vector3.ONE * head_size)


## A pier of drums with four thin shafts, of the same worked stone as the arches. No two of them kept the same shafts.
func _column(at: Vector3, height: float) -> void:
	for step: int in 3:
		_prism("flag", at + Vector3.UP * step * 0.26, 1.12 - 0.13 * step, 0.27, 8, _chance.randf_range(0.6, 0.9), 1.09 - 0.13 * step)
	var y: float = 0.78
	var odd: float = _chance.randf_range(0.0, 0.3)
	while y < height - 0.75:
		var tall: float = minf(_chance.randf_range(0.7, 1.15) + odd, height - 0.72 - y)
		_prism("flag", at + Vector3(_chance.randf_range(-0.015, 0.015), y, _chance.randf_range(-0.015, 0.015)), 0.56, tall - 0.025, 16, _chance.randf_range(0.55, 1.0))
		_prism("flag", at + Vector3.UP * (y + tall - 0.03), 0.52, 0.04, 16, 0.2)
		y += tall
	for i: int in 4:
		var way: Vector3 = Vector3(1, 0, 1).normalized().rotated(Vector3.UP, TAU * i / 4.0) * 0.60
		var broken: bool = _chance.randf() < 0.35
		var from: float = 0.78
		var to: float = height - 0.72
		var gap: float = _chance.randf_range(1.6, 3.4)
		_prism("flag", at + way + Vector3.UP * from, 0.15, (gap if broken else to) - from, 8, 0.85)
		if broken:
			var rest: float = gap + _chance.randf_range(0.7, 1.7)
			_prism("flag", at + way + Vector3.UP * rest, 0.15, to - rest, 8, 0.8)
	_prism("flag", at + Vector3.UP * height * 0.52, 0.80, 0.16, 8, 0.9, 0.84)
	# the head opens to carry the arch
	_prism("flag", at + Vector3.UP * (height - 0.78), 0.78, 0.13, 8, 0.8, 0.82)
	_prism("flag", at + Vector3.UP * (height - 0.65), 0.66, 0.45, 8, 0.95, 1.10)
	_prism("flag", at + Vector3.UP * (height - 0.20), 1.14, 0.20, 8, 0.8, 1.18)


## Hills all around, so that the plain has no rim from anywhere.
func _hills() -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES: int = 360
	const RINGS: int = 16
	for j: int in RINGS + 1:
		for i: int in SIDES + 1:
			var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (i % SIDES) / SIDES)
			var away: float = 62.0 + 9.0 * j
			var crest: float = 15.0 + 13.0 * _noise.get_noise_2d(way.x * 22.0, way.z * 22.0) + 5.0 * _noise.get_noise_2d(way.x * 70.0 + 9.0, way.z * 70.0) + 1.6 * _noise.get_noise_2d(way.x * 260.0, way.z * 260.0)
			var rough: float = _noise.get_noise_2d(way.x * away * 1.3, way.z * away * 1.3)
			tool.add_vertex(way * away + Vector3(0.0, -1.2 + crest * smoothstep(0.0, 0.62, float(j) / RINGS) * (1.0 + 0.45 * rough), -8.0))
	for j: int in RINGS:
		for i: int in SIDES:
			var k: int = j * (SIDES + 1) + i
			for index: int in [k, k + SIDES + 1, k + SIDES + 2, k, k + SIDES + 2, k + 1]:
				tool.add_index(index)
	tool.generate_normals()
	var mesh: ArrayMesh = tool.commit()
	var shape: ShaderMaterial = ShaderMaterial.new()
	shape.shader = load("res://scenes/areas/shaders/far_shape.gdshader")
	mesh.surface_set_material(0, shape)
	var hills: MeshInstance3D = _add(MeshInstance3D.new(), "Hills")
	hills.mesh = mesh
	hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A light for the stone only: the air does not show it.
func _rim(at: Vector3, reach: float, power: float, color: Color) -> void:
	_light(at, reach, power, color)
	(_root.get_child(-1) as OmniLight3D).light_volumetric_fog_energy = 0.15


## Trees and rocks beyond the walls, only shapes.
func _wild(count: int) -> void:
	for i: int in count:
		var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + _chance.randf_range(-0.4, 0.4)) / count) * _chance.randf_range(56.0, 92.0)
		_piece(["conifer_a", "rock_face_01", "dead_tree_c", "conifer_c", "namaqualand_cliff_01"][i % 5], Vector3(way.x, -0.8 + smoothstep(62.0, 92.0, way.length()) * 5.0, way.z - 8.0), _chance.randf() * 360.0, Vector3.ONE * _chance.randf_range(1.0, 1.8)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A lantern that is lit. The light is small: it only says that somebody is here.
func _lantern(at: Vector3, size: float = 1.5, power: float = 1.3) -> void:
	_piece("wooden_lantern_01", at, _chance.randf() * 360.0, Vector3.ONE * size)
	_light(at + Vector3.UP * 0.55, 5.0, power)


## What each keeper has around, on both sides, and the two bays that nobody uses.
func _dress() -> void:
	# The forge.
	for i: int in 3:
		_piece("kite_shield", Vector3(-29.0, 0.42, 8.35 + 0.75 * i), 90.0, Vector3.ONE, Vector3(-12.0, 0.0, 0.0))
	_piece("wooden_bucket_01", Vector3(-25.2, 0.42, 14.0), 20.0, Vector3.ONE * 1.2)
	_piece("wooden_crate_02", Vector3(-28.6, 0.42, 14.6), 12.0, Vector3.ONE * 1.1)
	_piece("wine_barrel_01", Vector3(-27.4, 0.42, 14.9), 0.0, Vector3.ONE * 1.15)
	_lantern(Vector3(-27.4, 1.42, 14.9))
	# The mirror.
	_piece("treasure_chest", Vector3(-28.6, 0.42, 5.9), 70.0, Vector3.ONE * 1.15)
	_piece("wooden_stool_01", Vector3(-26.2, 0.42, 5.8), 0.0, Vector3.ONE * 1.1)
	for at: Vector3 in [Vector3(-28.9, 0.42, 0.7), Vector3(-28.2, 0.42, 0.2), Vector3(-28.0, 0.42, 6.4)]:
		_piece("candles", at, _chance.randf() * 360.0, Vector3.ONE * _chance.randf_range(0.9, 1.4))
	# The merchant.
	_piece("treasure_chest", Vector3(21.2, 0.42, 14.2), -150.0, Vector3.ONE * 1.1)
	_piece("wooden_crate_01", Vector3(24.0, 0.42, 8.3), 15.0, Vector3.ONE * 1.1)
	_piece("wine_barrel_01", Vector3(22.9, 0.42, 8.4), 70.0, Vector3.ONE * 1.1)
	_lantern(Vector3(22.9, 1.38, 8.4))
	_piece("banner", Vector3(24.1, 5.4, 14.7), -90.0, Vector3(0.8, 1.0, 1.0))
	# The board.
	_piece("wooden_stool_01", Vector3(21.6, 0.42, 5.6), 0.0, Vector3.ONE * 1.1)
	_piece("wooden_crate_02", Vector3(23.9, 0.42, 6.2), -20.0, Vector3.ONE * 1.15)
	_lantern(Vector3(23.9, 1.2, 6.2))
	_lantern(Vector3(22.6, 0.42, 0.2), 1.7)
	# Beside the mirror the vault came down: nobody goes in.
	_fallen(Vector3(-26.0, 0.4, -5.6), 2.4, 22)
	_fallen(Vector3(-26.6, 1.0, -6.4), 1.4, 12)
	for i: int in 9:
		_piece(["rock_moss_set_01_a", "rock_moss_set_01_c", "rock_moss_set_02_c"][i % 3], Vector3(_chance.randf_range(-29.0, -23.6), 0.5, _chance.randf_range(-9.0, -2.2)), _chance.randf() * 360.0, Vector3.ONE * _chance.randf_range(0.9, 1.8), Vector3(_chance.randf_range(-20, 20), 0.0, _chance.randf_range(-20, 20)))
	_block(Vector3(-26.4, 1.6, -5.6), Vector3(6.4, 3.0, 7.4))
	_light(Vector3(-27.5, 3.4, -4.0), 7.0, 1.0, Color(0.55, 0.70, 1.0))
	# Beside the board, a place to remember the king who fell, behind an iron rail.
	_piece("gothic_statue", Vector3(23.6, 0.95, -5.6), -90.0, Vector3.ONE * 1.6)
	_at_box("flag", Vector3(23.6, 0.65, -5.6), Vector3(2.9, 0.55, 3.0), 0.8)
	_at_box("flag", Vector3(23.4, 0.48, -5.6), Vector3(3.9, 0.25, 4.0), 0.65)
	_block(Vector3(23.6, 1.8, -5.6), Vector3(2.8, 3.0, 2.8))
	for i: int in 9:
		_piece("candles", Vector3(21.7 + _chance.randf_range(-0.3, 0.3), 0.6 if absf(i - 4.0) < 3.0 else 0.42, -7.6 + 0.5 * i), _chance.randf() * 360.0, Vector3.ONE * _chance.randf_range(0.8, 1.5))
	_light(Vector3(21.5, 1.9, -5.6), 7.5, 2.4)
	for side: float in [-1.0, 1.0]:
		_piece("fence_a", Vector3(18.6, 0.4, -5.6 + side * 2.5), 90.0)
		_block(Vector3(18.6, 1.2, -5.6 + side * 2.5), Vector3(0.5, 2.0, 2.8))
	# The terrace of the portal: a low wall over the court, graves and what fell from the castle.
	_masonry(Vector2(1.0, -26.2), Vector2(1.0, -12.0), 8.0, 9.0, 0.7, NAN, 0.25)
	_masonry(Vector2(-23.0, -11.3), Vector2(1.0, -11.3), 8.0, 8.9, 0.7, NAN, 0.30)
	for i: int in 9:
		_piece(["graves_round", "graves_slab", "graves_chained"][i % 3], Vector3(-19.5 + 4.2 * (i % 3) + _chance.randf_range(-0.4, 0.4), 8.0, -17.0 - 4.0 * (i / 3)), _chance.randf_range(60.0, 120.0), Vector3.ONE * _chance.randf_range(1.0, 1.25), Vector3(_chance.randf_range(-6, 6), 0.0, _chance.randf_range(-8, 8)))
	_piece("statue", Vector3(-20.5, 8.0, -31.0), 90.0, Vector3.ONE * 1.1)
	_block(Vector3(-20.5, 10.4, -31.0), Vector3(1.5, 5.0, 1.5))
	_brazier(Vector3(-6.5, 8.0, -33.0), 1.3, 3.0)
	for side: float in [-1.0, 1.0]:
		_lantern(Vector3(3.0 + side * 3.6, 3.0, 32.6), 1.7, 1.6)
	# Fire where the west side was too dark to walk.
	_brazier(Vector3(-21.6, 0.0, 14.5), 1.15, 3.4)
	_brazier(Vector3(-20.4, 0.0, -8.0), 1.15, 3.0)
	_light(Vector3(-23.6, 4.2, 11.2), 12.0, 2.6)
	_light(Vector3(-15.0, 4.6, 12.6), 12.0, 1.7)
	# Weeds at the foot of the walls.
	for spot: Array in [[Vector3(-8.6, 0.0, 17.5), 1.6, 9], [Vector3(14.6, 0.0, 17.6), 1.4, 7], [Vector3(-21.8, 0.0, 14.6), 1.0, 5], [Vector3(-16.0, 0.0, -9.2), 2.4, 9], [Vector3(16.6, 0.0, -8.8), 0.9, 5], [Vector3(-8.7, 3.0, 33.4), 1.2, 7], [Vector3(14.8, 3.0, 33.2), 1.2, 7], [Vector3(-21.0, 8.0, -36.0), 3.0, 9], [Vector3(17.3, 8.0, -37.0), 1.4, 6]]:
		for i: int in spot[2] as int:
			var spread: float = spot[1]
			_piece(["fern_02_a", "shrub_02_b", "dry_branches_medium_01_a", "fern_02_c", "shrub_02_d"][i % 5], (spot[0] as Vector3) + Vector3(_chance.randf_range(-spread, spread), -0.02, _chance.randf_range(-spread, spread) * 0.5), _chance.randf() * 360.0, Vector3.ONE * _chance.randf_range(0.6, 1.2))


## What lies on the flags, seen by the shader of the yard.
func _spots() -> void:
	var sheet: ShaderMaterial = _sheets["flag"]
	sheet.shader = load("res://scenes/areas/shaders/yard.gdshader")
	sheet.set_shader_parameter("leaves_a", load("res://assets/textures/map/forest_leaves_03_a.png"))
	var spots: Array[Vector4] = [
		Vector4(8.5, 10.0, 2.6, 0), Vector4(13.4, 3.0, 2.2, 0), Vector4(-17.5, 11.0, 2.4, 0), Vector4(3.5, -5.5, 1.8, 0), Vector4(9.5, 29.0, 2.0, 0), Vector4(-4.0, 24.0, 1.6, 0), Vector4(1.0, -29.0, 2.6, 0), Vector4(20.0, 6.8, 1.3, 0),
		Vector4(-8.0, 17.6, 3.2, 1), Vector4(14.0, 17.5, 3.0, 1), Vector4(-20.5, -7.5, 3.6, 1), Vector4(15.5, -7.5, 2.6, 1), Vector4(-8.0, 32.5, 2.8, 1), Vector4(-19.0, -34.0, 5.0, 1),
		Vector4(-20.5, 13.6, 2.8, 2), Vector4(14.8, 12.0, 2.4, 2), Vector4(13.2, 32.0, 3.0, 2), Vector4(-7.6, 27.6, 2.2, 2), Vector4(-13.0, -21.0, 3.6, 2), Vector4(16.0, -36.0, 2.6, 2),
		Vector4(4.6, 9.0, 4.4, 3), Vector4(-17.0, 5.0, 4.0, 3), Vector4(12.0, -3.0, 3.0, 3), Vector4(6.0, 25.0, 3.2, 3), Vector4(-1.0, 13.2, 3.4, 3)]
	sheet.set_shader_parameter("spot_count", spots.size())
	while spots.size() < 28:
		spots.append(Vector4.ZERO)
	sheet.set_shader_parameter("spots", spots)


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
			for index: int in [k, k + SIDES + 2, k + SIDES + 1, k, k + 1, k + SIDES + 2]:
				tool.add_index(index)
	tool.generate_normals()
	var hole: ArrayMesh = tool.commit()
	var sheet: ShaderMaterial = ShaderMaterial.new()
	sheet.shader = load("res://scenes/areas/shaders/embers.gdshader")
	sheet.set_shader_parameter("radius", crater)
	sheet.set_shader_parameter("earth_a", load("res://assets/textures/map/brown_mud_02_a.png"))
	sheet.set_shader_parameter("earth_b", load("res://assets/textures/map/brown_mud_02_b.png"))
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
		_piece(["rock_moss_set_02_a", "rock_moss_set_02_c", "rock_moss_set_01_c", "rock_moss_set_02_e", "rock_moss_set_01_a"][i % 5], at + way + Vector3.UP * minf((out - crater) * 0.45, 0.0), _chance.randf() * 360.0, Vector3.ONE * _chance.randf_range(0.3, 1.0), Vector3(_chance.randf_range(-25, 25), 0.0, _chance.randf_range(-25, 25)))


## Tongues of fire standing at different depths: seen from anywhere they make one body.
func _fire(at: Vector3, radius: float) -> void:
	var heart: Node3D = _add(Node3D.new(), "Heart")
	heart.position = at
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2.ONE
	card.center_offset = Vector3(0.0, 0.5, 0.0)
	var burn: ShaderMaterial = ShaderMaterial.new()
	burn.shader = load("res://scenes/areas/shaders/blaze.gdshader")
	burn.set_shader_parameter("sheet", load("res://assets/map/textures/fire_sheet.png"))
	card.material = burn
	for ring: Array in [[0.0, 1, 14.5, 10.5], [0.36, 4, 11.0, 7.4], [0.7, 7, 6.8, 5.6], [1.0, 11, 3.2, 3.8]]:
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
	# Fire on the wall behind, so that the spires are read against it, and on the rims of the ones in front.
	_rim(at + Vector3(-1.0, 5.5, -7.6), 13.0, 6.5, Color(1.0, 0.45, 0.16))
	_rim(at + Vector3(-8.0, 9.5, -2.0), 13.0, 4.5, Color(1.0, 0.45, 0.16))
	_rim(at + Vector3(8.0, 8.5, -1.0), 12.0, 4.5, Color(1.0, 0.45, 0.16))
	_rim(at + Vector3(6.0, 7.5, 12.0), 14.0, 2.6, Color(1.0, 0.62, 0.34))


func _court() -> void:
	_open("court", Vector3(3.0, 3.0, 26.0))
	_sky(Vector3(-0.62, 0.55, 0.30), Color(0.020, 0.025, 0.042), 40.0, 210.0, 1.5)
	var sky: ShaderMaterial = ((_root.get_node("Sky") as MeshInstance3D).mesh as SphereMesh).material
	sky.set_shader_parameter("calm", 0.8)
	# drawn before every flame: it writes no depth, and would paint over them
	sky.render_priority = -100
	(_root.get_node("WorldEnvironment") as WorldEnvironment).environment.volumetric_fog_density = 0.0048
	ResourceSaver.save((_root.get_node("WorldEnvironment") as WorldEnvironment).environment, _out + "court_air.tres")
	_hills()
	var plain: ShaderMaterial = ShaderMaterial.new()
	plain.shader = load("res://scenes/areas/shaders/far_shape.gdshader")
	# the crater goes deeper than the plain
	plain.set_shader_parameter("hole", Vector3(-8.0, 0.0, CRATER + 1.0))
	((_root.get_node("Land") as MeshInstance3D).mesh as PlaneMesh).material = plain
	_spots()
	# The carpet comes down from the gate, passes by the crater and goes up to the portal.
	_lane = 1.95
	_bend = func(z: float) -> float: return 3.0 + 5.5 * smoothstep(5.0, -7.0, z)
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
		# One low step in front, and a ramp over both for the feet.
		for i: int in 17:
			var long: float = 26.0 / 17.0
			_at_box("flag", Vector3(front - side * 0.42, 0.05, -10.0 + long * (i + 0.5)), Vector3(0.86, 0.32 + _chance.randf_range(-0.02, 0.01), long - 0.04), _chance.randf_range(0.6, 1.0))
		var slope: float = atan2(0.4, 1.5)
		_block(Vector3(front - side * 0.75, 0.2, 3.0) - Vector3(-side * sin(slope), cos(slope), 0.0) * 0.5, Vector3(26.0, 1.0, 1.56), -90.0 * side, _floor, slope)
		# The arcade: some of it stands, the rest is on the ground.
		for at: float in [11.6, 3.0, -5.6]:
			var piece: Vector2 = {11.6: Vector2(0.0, 1.0), 3.0: Vector2(0.0, 1.0) if side > 0.0 else Vector2(0.0, 0.36), -5.6: Vector2(0.62, 1.0) if side > 0.0 else Vector2(0.0, 1.0)}[at]
			_arch(Vector3(front, 0.3, at), 90.0, 3.45, 6.05, 9.9, 1.1, piece.x, piece.y)
		for z: float in [15.8, 7.3, -1.3, -9.8]:
			_column(Vector3(front, 0.38, z), 5.8)
			_block(Vector3(front, 3.0, z), Vector3(1.5, 6.4, 1.7))
			_at_box("flag", Vector3(front, 6.2, z), Vector3(1.85, 0.34, 1.85), 0.9)
			_at_box("flag", Vector3(front, 6.42, z), Vector3(1.55, 0.2, 1.95), 0.75)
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
		# facing who comes from the gate
		_piece("statue", Vector3(x, 0.0, -6.9), 180.0, Vector3.ONE * 1.35)
		_block(Vector3(x, 3.0, -6.9), Vector3(1.8, 6.0, 1.8))
		_brazier(Vector3(STAIR + side * 5.4, 4.0, -17.6), 1.2, 2.6)
		_brazier(Vector3(STAIR + side * 7.4, 8.0, -28.0), 1.4, 3.0)
	# what holds the terrace beside the stairs
	_masonry(Vector2(1.0, -11.4), Vector2(1.0, -26.0), 0.0, 8.0, 0.7, NAN, 0.0, false)
	_masonry(Vector2(STAIR + 8.3, -10.0), Vector2(STAIR + 8.3, -26.0), 0.0, 4.6, 1.0, 8.0, 0.0, false)
	_bays(Vector2(STAIR + 8.6, -10.0), Vector2(STAIR + 8.6, -26.4), 4.2, "ab")
	_portal(Vector3(STAIR, 8.0, -33.5), 1.2)
	# The castle: the wall behind the terrace, its towers and the keep.
	_piece(_own("court_castle", "a", "castle", CASTLE).resource_path, Vector3(STAIR - 3.0, 7.2, -55.0))
	_block(Vector3(-2.0, 14.0, -40.2), Vector3(50.0, 14.0, 1.2))
	for tower: Array in [[Vector3(-29.5, 0.0, -13.0), 3.6, 21.0, "b", 1.15], [Vector3(27.5, 0.0, -14.0), 3.2, 17.0, "c", 0.95], [Vector3(26.5, 0.0, 18.0), 3.0, 15.0, "b", 0.95]]:
		_tower(tower[0], tower[1], tower[2], tower[3], tower[4])
	_bays(Vector2(-24.0, -11.0), Vector2(-24.0, -39.0), 7.9, "aba")
	_masonry(Vector2(-24.6, -10.0), Vector2(-24.6, -40.0), 0.0, 8.0, 0.6, NAN, 0.0, false)
	_bays(Vector2(19.0, -25.4), Vector2(19.0, -40.0), 7.9, "ba", true)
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
	_dress()
	_wild(70)
	# the props of tools/place_props.gd
	_add((load("res://scenes/areas/props_court.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE), "Props")
	var rows: Array[Vector3] = []
	_flat_rows(rows, 32.0, 21.02, 3.0)
	_step_rows(rows, 16.0, 0.0, 10, 0.3, 0.5, true)
	_flat_rows(rows, 15.92, -7.94, 0.0)
	_step_rows(rows, -8.0, 0.0, 13, 0.308, 0.5)
	_flat_rows(rows, -14.58, -18.94, 4.0)
	_step_rows(rows, -19.0, 4.0, 13, 0.308, 0.5)
	_flat_rows(rows, -25.58, -30.4, 8.0)
	_cloth(rows, Vector3(-8.0, 0.0, 11.5), [[Vector2(1.2, 12.6), Vector2(3.0, 12.0), 0.17], [Vector2(5.0, 23.4), Vector2(3.8, 23.7), 0.14]], [29.0, 24.6, 13.4, 9.8, -3.4, -16.6, -27.8], [])
	_root.set("views", [["general", Vector3(15.0, 17.0, 30.0), Vector3(-2.0, 3.0, -12.0)], ["above", Vector3(-2.0, 74.0, 26.0), Vector3(-2.0, 0.0, -9.0)],
		["shops", Vector3(4.0, 3.2, 8.0), Vector3(22.0, 3.0, 6.6)], ["shops_b", Vector3(-13.0, 3.0, 14.0), Vector3(-28.0, 2.8, 6.0)], ["crown", Vector3(4.5, 3.4, 15.0), Vector3(-7.0, 3.4, 1.0)], ["crown_near", Vector3(2.2, 2.2, 14.0), Vector3(-3.4, 1.2, 7.0)], ["crown_gap", Vector3(-19.0, 2.4, 8.5), Vector3(-8.0, 3.0, 0.0)], ["castle", Vector3(-3.0, 4.0, 13.5), Vector3(6.0, 14.0, -40.0)], ["mirror", Vector3(-22.0, 2.4, 3.6), Vector3(-29.0, 1.8, 2.6)], ["ruin", Vector3(-17.5, 2.4, -2.0), Vector3(-28.0, 2.2, -6.5)], ["shrine", Vector3(14.5, 2.4, -4.0), Vector3(24.0, 2.0, -5.8)], ["merchant", Vector3(16.5, 2.4, 11.0), Vector3(24.0, 1.8, 10.5)], ["terrace", Vector3(4.0, 10.2, -24.0), Vector3(-22.0, 9.0, -30.0)], ["terrace_east", Vector3(4.0, 10.2, -30.0), Vector3(24.0, 10.0, -22.0)], ["stairs", Vector3(12.0, 6.6, -14.8), Vector3(0.0, 6.0, -19.0)], ["down", Vector3(8.5, 11.0, -29.0), Vector3(0.0, 2.0, 12.0)], ["landing", Vector3(2.0, 5.4, 22.0), Vector3(6.0, 5.4, 35.0)], ["back", Vector3(4.0, 13.0, -14.0), Vector3(-2.0, 2.0, 10.0)]] as Array[Array])
	_close()
