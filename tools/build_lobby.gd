extends SceneTree
## Builds the square of the lobby: the ground with its crater, the crown, and pieces of the kingdom around it.
## Usage: godot --headless --path . -s res://tools/build_lobby.gd

const OUT: String = "res://assets/map/lobby/"
const MESHES: String = "res://assets/map/meshes/"
const MATERIALS: String = "res://assets/map/materials/"
const HALF: float = 60.0
const STEP: float = 0.5
const MASK: int = 512
## Where the square ends and the wild ground begins.
const EDGE: float = 23.0
const CROWN_TILT: Vector3 = Vector3(7.0, 20.0, -5.0)
const FIRE_LIGHT: Color = Color(1.0, 0.62, 0.30)
## The pillars that came down, and how each one is turned. None beside the mirror: from there the flat underside is a dark block.
const FALLEN: Dictionary[int, float] = {2: -35.0, 7: 30.0}

var _lobby: Node3D
var _noise: FastNoiseLite = FastNoiseLite.new()
var _chance: RandomNumberGenerator = RandomNumberGenerator.new()
var _pieces: Node3D
var _solids: StaticBody3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	_noise.seed = 7
	_noise.frequency = 0.09
	_chance.seed = 41
	_lobby = Node3D.new()
	_lobby.name = "Lobby"
	_lobby.set_script(load("res://scenes/areas/lobby.gd"))
	_sky()
	_ground()
	_pieces = _add(Node3D.new(), "Pieces")
	_solids = _add(StaticBody3D.new(), "Solids")
	_solids.collision_layer = 1
	_solids.collision_mask = 0
	_crown()
	_around()
	_services()
	for child: Node in _lobby.find_children("*", "", true, false):
		child.owner = _lobby
	var packed: PackedScene = PackedScene.new()
	packed.pack(_lobby)
	print("LOBBY_DONE %d, %d nodes" % [ResourceSaver.save(packed, "res://scenes/areas/lobby.tscn"), _lobby.get_child_count() + _pieces.get_child_count()])
	_lobby.free()
	quit()


func _add(node: Node, title: String, parent: Node = null) -> Node:
	node.name = title
	(parent if parent != null else _lobby).add_child(node)
	return node


func _sky() -> void:
	var world: WorldEnvironment = _add(WorldEnvironment.new(), "WorldEnvironment")
	# The air of the court, with a fog that lets the castle be seen far away.
	var air: Environment = (load("res://scenes/areas/kingdom_environment.tres") as Environment).duplicate()
	air.fog_light_color = Color(0.050, 0.054, 0.076)
	air.fog_depth_begin = 30.0
	air.fog_depth_end = 210.0
	air.fog_density = 0.85
	air.ambient_light_color = Color(0.50, 0.50, 0.60)
	air.ambient_light_energy = 0.5
	air.volumetric_fog_density = 0.010
	ResourceSaver.save(air, OUT + "air.tres")
	air.take_over_path(OUT + "air.tres")
	world.environment = air
	var finish: Node3D = _add(Node3D.new(), "Finish")
	finish.set_script(load("res://scenes/areas/night_finish.gd"))
	var moon: DirectionalLight3D = _add(DirectionalLight3D.new(), "Moon")
	moon.rotation_degrees = Vector3(-40.0, -140.0, 0.0)
	moon.light_color = Color(0.80, 0.86, 1.0)
	moon.light_energy = 1.1
	moon.light_volumetric_fog_energy = 0.8
	moon.shadow_enabled = true
	moon.shadow_blur = 1.4
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_max_distance = 60.0
	var sky: ShaderMaterial = ShaderMaterial.new()
	sky.shader = load("res://scenes/areas/shaders/sky.gdshader")
	sky.set_shader_parameter("panorama", load("res://assets/textures/map/sky.png"))
	sky.set_shader_parameter("moon", load("res://assets/textures/map/moon.png"))
	sky.set_shader_parameter("moon_direction", Vector3(-0.60, 0.36, -0.72))
	sky.set_shader_parameter("moon_radius", 0.105)
	sky.set_shader_parameter("turn", 0.79)
	sky.set_shader_parameter("brightness", 1.0)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 420.0
	ball.height = 840.0
	ball.material = sky
	var dome: MeshInstance3D = _add(MeshInstance3D.new(), "Sky")
	dome.mesh = ball
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.extra_cull_margin = 500.0


## The crown opened a hole with a raised lip; the square is flat and the wild ground goes up around it.
func _height(at: Vector2) -> float:
	var away: float = at.length()
	var rough: float = _noise.get_noise_2dv(at * 3.0)
	var hole: float = -0.55 * smoothstep(6.4, 4.4, away)
	var lip: float = 0.30 * exp(-pow((away - 6.7) / 0.8, 2.0)) * (1.0 + rough)
	var wild: float = smoothstep(EDGE + 1.0, EDGE + 22.0, away) * (5.0 + 6.0 * _noise.get_noise_2dv(at * 0.5))
	return hole + lip + rough * 0.05 + maxf(wild, 0.0)


func _ground() -> void:
	var masks: Image = Image.create(MASK, MASK, true, Image.FORMAT_RGBA8)
	for y: int in MASK:
		for x: int in MASK:
			var at: Vector2 = Vector2(x + 0.5, y + 0.5) / MASK * HALF * 2.0 - Vector2.ONE * HALF
			var away: float = at.length() + _noise.get_noise_2dv(at * 4.0) * 1.6
			var slab: float = smoothstep(6.6, 7.8, away) * smoothstep(EDGE, EDGE - 2.5, away)
			# the four ways out
			var way: float = maxf(smoothstep(2.6, 1.6, absf(at.x) + _noise.get_noise_2dv(at * 5.0)), smoothstep(2.6, 1.6, absf(at.y) + _noise.get_noise_2dv(at * 5.0))) * smoothstep(EDGE - 3.0, EDGE, away)
			var wet: float = clampf(_noise.get_noise_2dv(at * 1.7 + Vector2(90.0, 0.0)) * 1.4, 0.0, 0.75) * smoothstep(8.0, 10.0, away)
			masks.set_pixel(x, y, Color(way, slab, wet, smoothstep(EDGE - 1.0, EDGE + 4.0, away)))
	masks.generate_mipmaps()
	var picture: ImageTexture = ImageTexture.create_from_image(masks)
	ResourceSaver.save(picture, OUT + "masks.res", ResourceSaver.FLAG_COMPRESS)
	picture.take_over_path(OUT + "masks.res")
	var material: ShaderMaterial = (load(MATERIALS + "ground.tres") as ShaderMaterial).duplicate()
	material.set_shader_parameter("masks", picture)
	material.set_shader_parameter("area", Vector4(-HALF, -HALF, HALF * 2.0, HALF * 2.0))
	ResourceSaver.save(material, OUT + "ground.tres")
	material.take_over_path(OUT + "ground.tres")
	var count: int = int(HALF * 2.0 / STEP) + 1
	var points: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var faces: PackedInt32Array = []
	var heights: PackedFloat32Array = []
	for j: int in count:
		for i: int in count:
			var at: Vector2 = Vector2(i, j) * STEP - Vector2.ONE * HALF
			var here: float = _height(at)
			points.append(Vector3(at.x, here, at.y))
			normals.append(Vector3(_height(at - Vector2(STEP, 0)) - _height(at + Vector2(STEP, 0)), 2.0 * STEP, _height(at - Vector2(0, STEP)) - _height(at + Vector2(0, STEP))).normalized())
			if i % 2 == 0 and j % 2 == 0:
				heights.append(here)
			if i < count - 1 and j < count - 1:
				var k: int = j * count + i
				faces.append_array([k, k + 1, k + count + 1, k, k + count + 1, k + count])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = faces
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	ResourceSaver.save(mesh, OUT + "ground.res", ResourceSaver.FLAG_COMPRESS)
	mesh.take_over_path(OUT + "ground.res")
	(_add(MeshInstance3D.new(), "Ground") as MeshInstance3D).mesh = mesh
	var map: HeightMapShape3D = HeightMapShape3D.new()
	map.map_width = int(HALF * 2.0) + 1
	map.map_depth = map.map_width
	map.map_data = heights
	var body: StaticBody3D = _add(StaticBody3D.new(), "Floor")
	body.collision_layer = 1 | 64
	(_add(CollisionShape3D.new(), "Shape", body) as CollisionShape3D).shape = map


## Pieces made for the square, with their own colors.
func _own_mesh(title: String, tint: Vector3, metal: float) -> ArrayMesh:
	var source: Node = (load("res://assets/models/map/lobby_%s.glb" % title) as PackedScene).instantiate()
	var found: MeshInstance3D = source.find_children("*", "MeshInstance3D", true, false)[0]
	var old: BaseMaterial3D = found.mesh.surface_get_material(0)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load("res://scenes/areas/shaders/prop.gdshader")
	for pair: Array in [["color_map", old.albedo_texture], ["normal_map", old.normal_texture], ["orm_map", old.roughness_texture],
			["saturation", 1.0], ["tint", tint], ["metal", metal], ["moss", 0.0], ["opens", true]]:
		material.set_shader_parameter(pair[0], pair[1])
	ResourceSaver.save(material, OUT + title + ".tres")
	material.take_over_path(OUT + title + ".tres")
	var mesh: ArrayMesh = found.mesh.duplicate()
	mesh.surface_set_material(0, material)
	ResourceSaver.save(mesh, OUT + title + ".res", ResourceSaver.FLAG_COMPRESS)
	mesh.take_over_path(OUT + title + ".res")
	source.free()
	return mesh


func _place(title: String, around: float, away: float, box: Vector3, turn: float = 0.0) -> MeshInstance3D:
	var piece: MeshInstance3D = _put("", around, away, turn)
	piece.mesh = _own_mesh(title, Vector3(1.05, 1.05, 1.08), 0.6)
	piece.name = title.capitalize()
	if box != Vector3.ZERO:
		_box(piece, Vector3.ZERO, box)
	return piece


func _box(piece: Node3D, middle: Vector3, size: Vector3) -> void:
	var form: BoxShape3D = BoxShape3D.new()
	form.size = size
	var shape: CollisionShape3D = _add(CollisionShape3D.new(), String(piece.name), _solids)
	shape.shape = form
	shape.transform = piece.transform * Transform3D(Basis.IDENTITY, middle + Vector3.UP * size.y * 0.5)


## What the players come here for: the portal ahead, the market, the forge and the board on the sides.
func _services() -> void:
	var portal: MeshInstance3D = _place("portal", 0.0, EDGE - 2.0, Vector3.ZERO)
	for side: float in [-3.6, 3.6]:
		_box(portal, Vector3(side, 0.0, 0.0), Vector3(2.0, 8.0, 3.6))
	_box(portal, Vector3(0.0, 0.0, 0.0), Vector3(5.2, 1.2, 2.2))
	var veil: MeshInstance3D = _add(MeshInstance3D.new(), "Veil", portal)
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2(6.6, 6.6)
	var glow: ShaderMaterial = ShaderMaterial.new()
	glow.shader = load("res://scenes/areas/shaders/portal.gdshader")
	sheet.material = glow
	veil.mesh = sheet
	veil.position = Vector3(0.0, 4.75, 0.0)
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light(portal.position + Vector3(0.0, 4.6, 2.2), 12.0, 3.0, Color(0.45, 0.62, 1.0))
	var stall: MeshInstance3D = _place("merchant", 120.0, 18.6, Vector3(5.0, 3.0, 2.2))
	_light(stall.transform * Vector3(0.0, 2.9, 1.0), 6.0, 2.0)
	var forge: MeshInstance3D = _place("forge", 240.0, 18.8, Vector3(5.4, 4.0, 3.4))
	_light(forge.transform * Vector3(0.0, 1.8, 1.9), 9.0, 4.0)
	forge.add_to_group(&"fires", true)
	var board: MeshInstance3D = _place("board", 150.0, 17.6, Vector3(4.0, 3.5, 0.7))
	_light(board.transform * Vector3(0.0, 2.4, 1.6), 6.0, 1.8)


func _crown() -> void:
	var mesh: ArrayMesh = _own_mesh("crown", Vector3(1.25, 1.22, 1.18), 0.75)
	var crown: MeshInstance3D = _add(MeshInstance3D.new(), "Crown")
	crown.mesh = mesh
	crown.position = Vector3(0.0, -0.75, 0.0)
	crown.rotation_degrees = CROWN_TILT
	# Nobody walks inside the ring.
	var ring: CylinderShape3D = CylinderShape3D.new()
	ring.radius = 5.3
	ring.height = 6.0
	var shape: CollisionShape3D = _add(CollisionShape3D.new(), "Crown", _solids)
	shape.shape = ring
	shape.position.y = 2.0
	var heart: Node3D = _add(Node3D.new(), "Heart")
	heart.position = Vector3(0.0, 0.35, 0.0)
	_light(Vector3(0.0, 2.2, 0.0), 19.0, 9.0)
	_light(Vector3(0.0, 5.2, 0.0), 26.0, 3.5)


func _light(at: Vector3, reach: float, power: float, color: Color = FIRE_LIGHT) -> void:
	var light: OmniLight3D = OmniLight3D.new()
	light.position = at
	light.omni_range = reach
	light.light_energy = power
	light.light_color = color
	light.omni_attenuation = 1.2
	light.light_volumetric_fog_energy = 1.6
	_add(light, "Fire", null)


## around: degrees, 0 = north. turn: the piece looks to the middle, plus this.
func _put(piece: String, around: float, away: float, turn: float = 0.0, scale: float = 1.0, sink: float = 0.0, tilt: Vector3 = Vector3.ZERO, solid: float = 0.0) -> MeshInstance3D:
	var at: Vector2 = Vector2(sin(deg_to_rad(around)), -cos(deg_to_rad(around))) * away
	var instance: MeshInstance3D = MeshInstance3D.new()
	if piece != "":
		instance.mesh = load(MESHES + piece + ".res")
	instance.position = Vector3(at.x, _height(at) - sink, at.y)
	instance.basis = (Basis(Vector3.UP, deg_to_rad(-around + turn)) * Basis.from_euler(tilt * PI / 180.0)).scaled(Vector3.ONE * scale)
	_add(instance, piece if piece != "" else "Own", _pieces)
	if solid > 0.0:
		var round_form: CylinderShape3D = CylinderShape3D.new()
		round_form.radius = solid
		round_form.height = 5.0
		var shape: CollisionShape3D = _add(CollisionShape3D.new(), piece, _solids)
		shape.shape = round_form
		shape.position = instance.position + Vector3.UP * 2.0
	return instance


func _around() -> void:
	# Four ways out, each under an arch.
	for i: int in 4:
		if i > 0:
			_put("arch", i * 90.0, EDGE, 0.0, 1.25)
		for side: float in [-1.0, 1.0]:
			_put("statue", i * 90.0 + side * 15.0, EDGE - 1.5, 0.0, 1.15, 0.0, Vector3.ZERO, 0.9)
			_put("banner", i * 90.0 + side * 24.0, EDGE - 0.35, 0.0, 1.0, -4.0)
	# Between them the wall of the old court, broken here and there.
	for i: int in 4:
		for k: int in 9:
			var around: float = i * 90.0 + 13.5 + k * 7.9
			if (i * 9 + k) % 7 == 3:
				_put("rubble", around, EDGE + 0.2, _chance.randf() * 360.0, 1.5, 0.1)
				continue
			_put("wall", around, EDGE + 0.6, 0.0, 1.0 if (i + k) % 3 else 1.25, _chance.randf() * 0.5, Vector3.ZERO, 0.0)
	# A ring of pillars, some of them down since the fall, and a brazier between each two.
	for i: int in 12:
		var around: float = 15.0 + i * 30.0
		if FALLEN.has(i):
			# The flat underside looks to the wall: seen from the square it would be only a dark block.
			var down: MeshInstance3D = _put("pillar", around, 14.6, FALLEN[i], 1.25, -0.8, Vector3(86.0, 0.0, 0.0))
			var form: BoxShape3D = BoxShape3D.new()
			form.size = Vector3(1.7, 3.2, 1.7) * 1.25
			var shape: CollisionShape3D = _add(CollisionShape3D.new(), "pillar", _solids)
			shape.shape = form
			shape.transform = down.transform.orthonormalized() * Transform3D(Basis.IDENTITY, Vector3.UP * 2.0)
			_put("rubble", around + 6.0, 13.6, i * 40.0, 0.9)
			# Over the underside, for who comes along the wall.
			_put("rubble", around, 15.4, i * 40.0, 1.2, 0.1)
		else:
			_put("pillar", around, 15.0, 0.0, 1.35, 0.0, Vector3.ZERO, 1.2)
	for around: float in [60.0, 210.0, 300.0]:
		var fire: MeshInstance3D = _put("brazier", around, 15.0, 0.0, 1.15, 0.0, Vector3.ZERO, 0.8)
		fire.add_to_group(&"fires", true)
		_put("brazier1", around, 15.0, 0.0, 1.15).name = "Coals"
		_light(fire.position + Vector3.UP * 2.6, 9.0, 2.4)
	# What the crown broke when it came down.
	for i: int in 26:
		var around: float = _chance.randf() * 360.0
		_put(["rock_moss_set_02_a", "rock_moss_set_02_c", "rock_moss_set_02_e", "rubble"][i % 4], around, _chance.randf_range(6.2, 7.6), _chance.randf() * 360.0, _chance.randf_range(0.35, 0.8), 0.12)
	# The dead king of stone and the big things behind the wall.
	_put("colossus_head", 315.0, 19.0, 25.0, 1.2, 0.5, Vector3(8.0, 0.0, 14.0), 2.2)
	_put("colossus_hand", 45.0, 19.2, -10.0, 1.2, 0.3, Vector3.ZERO, 1.6)
	_put("mausoleum", 135.0, EDGE + 8.0, 0.0, 1.3, 0.4)
	_put("mausoleum", 225.0, EDGE + 8.0, 0.0, 1.3, 0.4)
	_put("castle", 0.0, 95.0, 0.0, 1.35, 6.0)
	for i: int in 34:
		var around: float = _chance.randf() * 360.0
		if absf(wrapf(around, -45.0, 45.0)) < 7.0:
			continue
		var tree: String = ["dead_tree_a", "conifer_c", "dead_tree_c", "conifer_a", "conifer_b"][i % 5]
		_put(tree, around, _chance.randf_range(EDGE + 6.0, EDGE + 26.0), _chance.randf() * 360.0, _chance.randf_range(0.9, 1.3), 0.3)
	for i: int in 24:
		_put(["namaqualand_cliff_01", "rock_face_01", "rock_face_02"][i % 3], i * 15.0 + 7.0, _chance.randf_range(EDGE + 9.0, EDGE + 20.0), _chance.randf() * 360.0, _chance.randf_range(1.0, 1.8), 0.6)
