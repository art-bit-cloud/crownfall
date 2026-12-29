extends SceneTree
## Builds the field where a new hero wakes: the dead army, the fallen castle under the moon and the small forge that still burns.
## Usage: godot --headless --path . -s res://tools/build_battlefield.gd      (after art/battlefield.py and an import)
## The hero lies at the origin and the forge is to the north (-Z).

const OUT: String = "res://assets/map/field/"
const MESHES: String = "res://assets/map/meshes/"
const MATERIALS: String = "res://assets/map/materials/"
const FIELD: String = "res://assets/models/map/field.glb"
## Walls and furnace of the smithy (art/masonry.py).
const MASONRY: String = "res://assets/models/map/masonry.glb"
const HALF: float = 64.0
const STEP: float = 0.5
const MASK: int = 512
## People get no farther than this from the way (Battlefield.EDGE), so nothing behind it needs a body.
const EDGE_REACH: float = 17.0
## Side of the squares in which small things are drawn together.
const CLUMP: float = 10.0
const FIRE_LIGHT: Color = Color(1.0, 0.56, 0.24)
## Image, turns in a meter, share of its color and strength of its relief. All of them are already in the game (Poly Haven, CC0).
const DETAILS: Dictionary[String, Array] = {
	"stone": ["cut_stone", 0.75, 0.90, 0.9], "scan": ["cut_stone", 0.9, 0.55, 0.6], "wood": ["medieval_wood", 0.8, 0.9, 0.9], "wood_scan": ["medieval_wood", 1.3, 0.35, 0.35],
	"feather": ["bark_willow_02", 5.5, 0.9, 0.55], "bark": ["bark_willow_02", 0.9, 0.6, 0.6], "iron": ["mud_forest", 2.6, 0.55, 0.30], "blade": ["mud_forest", 3.4, 0.50, 0.16],
}
## Mean color and height of each image.
const MEANS: Dictionary[String, Vector4] = {
	"cut_stone": Vector4(0.124, 0.105, 0.085, 0.51),
	"rock_wall_08": Vector4(0.086, 0.073, 0.058, 0.81), "medieval_wood": Vector4(0.189, 0.153, 0.121, 0.55), "bark_willow_02": Vector4(0.246, 0.194, 0.152, 0.51), "mud_forest": Vector4(0.043, 0.022, 0.008, 0.53),
}
## Scans for this place alone (art/pack_field.py; Poly Haven, CC0).
const SCAN_DIR: String = "res://assets/textures/field/"
const SCANS: Dictionary[String, String] = {"mud": "brown_mud_02", "dirt": "rocks_ground_02", "path": "monastery_stone_floor", "slab": "stone_pathway_02"}
const SWORDS: Array[String] = ["sword_balanced", "sword_broad", "sword_light"]

var _field: Node3D
## Battlefield, by its file: this script starts before the autoloads that it needs.
var _place: Variant
var _pieces: Node3D
var _solids: StaticBody3D
var _noise: FastNoiseLite = FastNoiseLite.new()
var _old_stone: ShaderMaterial
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _own: Dictionary[String, ArrayMesh] = {}
var _swords: Array[ArrayMesh] = []
var _made: Dictionary[String, Material] = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	_noise.seed = 19
	_noise.frequency = 0.05
	_dice.seed = 23
	_place = load("res://scenes/areas/battlefield.gd")
	_field = Node3D.new()
	_field.name = "Battlefield"
	_field.set_script(load("res://scenes/areas/battlefield.gd"))
	_sky()
	_ground()
	_pieces = _add(Node3D.new(), "Pieces")
	_solids = _add(StaticBody3D.new(), "Solids")
	_solids.collision_layer = 1 | 64
	_solids.collision_mask = 0
	_take_pieces()
	_smithy()
	_army()
	_ruins()
	_banners()
	_stains()
	_litter()
	for child: Node in _field.find_children("*", "", true, false):
		child.owner = _field
	var packed: PackedScene = PackedScene.new()
	packed.pack(_field)
	print("FIELD_DONE %d, %d pieces" % [ResourceSaver.save(packed, "res://scenes/areas/battlefield.tscn"), _pieces.get_child_count()])
	_field.free()
	quit()


func _add(node: Node, title: String, parent: Node = null) -> Node:
	node.name = title
	(parent if parent != null else _field).add_child(node, true)
	return node


func _keep(what: Resource, file: String) -> Resource:
	ResourceSaver.save(what, OUT + file, ResourceSaver.FLAG_COMPRESS)
	what.take_over_path(OUT + file)
	return what


func _sky() -> void:
	var world: WorldEnvironment = _add(WorldEnvironment.new(), "WorldEnvironment")
	var air: Environment = (load("res://scenes/areas/kingdom_environment.tres") as Environment).duplicate()
	air.fog_light_color = Color(0.037, 0.041, 0.050)
	air.fog_depth_begin = 16.0
	air.fog_depth_end = 190.0
	air.fog_density = 0.90
	air.ambient_light_color = Color(0.50, 0.53, 0.61)
	air.ambient_light_energy = 0.42
	air.volumetric_fog_density = 0.004
	world.environment = _keep(air, "air.tres")
	var finish: Node3D = _add(Node3D.new(), "Finish")
	finish.set_script(load("res://scenes/areas/night_finish.gd"))
	# The moon hangs over the castle, so that everything that stands has a pale edge and a long shadow to the lens.
	var moon: DirectionalLight3D = _add(DirectionalLight3D.new(), "Moon")
	moon.basis = Basis.looking_at(Vector3(-0.42, -0.60, 0.68))
	moon.light_color = Color(0.80, 0.87, 1.0)
	moon.light_energy = 1.35
	moon.light_volumetric_fog_energy = 1.0
	moon.shadow_enabled = true
	moon.shadow_blur = 1.3
	# thin blades keep their shadow down to where they enter the ground
	moon.shadow_bias = 0.03
	moon.shadow_normal_bias = 0.5
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_max_distance = 55.0
	var sky: ShaderMaterial = ShaderMaterial.new()
	sky.shader = load("res://scenes/areas/shaders/sky.gdshader")
	sky.set_shader_parameter("panorama", load("res://assets/textures/map/sky.png"))
	sky.set_shader_parameter("moon", load("res://assets/textures/map/moon.png"))
	sky.set_shader_parameter("moon_direction", Vector3(0.17, 0.27, -0.95))
	sky.set_shader_parameter("moon_radius", 0.105)
	sky.set_shader_parameter("turn", 0.65)
	sky.set_shader_parameter("brightness", 0.80)
	sky.set_shader_parameter("saturation", 0.42)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 420.0
	ball.height = 840.0
	ball.material = sky
	var dome: MeshInstance3D = _add(MeshInstance3D.new(), "Sky")
	dome.mesh = ball
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.extra_cull_margin = 500.0


## How far a place is from the line between the hero and the forge.
static func from_way(at: Vector2) -> float:
	return Vector2(at.x, at.y - clampf(at.y, -24.0, 1.0)).length()


## Flat where people walk, broken by the war around it, and rising where nobody goes.
func _height(at: Vector2) -> float:
	var off: float = from_way(at)
	var calm: float = smoothstep(2.0, 9.0, off)
	var rough: float = _noise.get_noise_2dv(at * 2.2) * 0.55 + _noise.get_noise_2dv(at * 7.0) * 0.12
	var wild: float = smoothstep(17.0, 40.0, off) * (3.2 + 5.0 * _noise.get_noise_2dv(at * 0.9 + Vector2(40, 0)))
	# the view to the castle stays open
	wild *= 1.0 - 0.75 * smoothstep(16.0, 4.0, absf(at.x - 6.0)) * smoothstep(-20.0, -34.0, at.y)
	return rough * calm + maxf(wild, -0.5) + 0.02 * _noise.get_noise_2dv(at * 9.0)


func _ground() -> void:
	var masks: Image = Image.create(MASK, MASK, true, Image.FORMAT_RGBA8)
	for y: int in MASK:
		for x: int in MASK:
			var at: Vector2 = Vector2(x + 0.5, y + 0.5) / MASK * HALF * 2.0 - Vector2.ONE * HALF
			var away: float = from_way(at) + _noise.get_noise_2dv(at * 6.0) * 2.4
			var smithy: float = (at - Vector2(-1.0, -24.6)).length() + _noise.get_noise_2dv(at * 9.0) * 1.8
			var slab: float = smoothstep(4.4, 3.0, smithy)
			var way: float = smoothstep(1.9, 0.7, away) * smoothstep(-3.0, -8.0, at.y) * 0.75
			var wet: float = clampf(0.25 + _noise.get_noise_2dv(at * 2.6 + Vector2(90.0, 0.0)) * 1.7, 0.0, 0.85) * smoothstep(2.0, 5.0, smithy)
			masks.set_pixel(x, y, Color(way, slab, wet, smoothstep(14.0, 24.0, away) * 0.8))
	masks.generate_mipmaps()
	var picture: ImageTexture = _keep(ImageTexture.create_from_image(masks), "masks.res")
	var material: ShaderMaterial = (load(MATERIALS + "ground.tres") as ShaderMaterial).duplicate()
	material.shader = load("res://scenes/areas/shaders/field_ground.gdshader")
	for layer: String in SCANS:
		for half: String in ["a", "b"]:
			material.set_shader_parameter("%s_%s" % [layer, half], load("%s%s_%s.webp" % [SCAN_DIR, SCANS[layer], half]))
	material.set_shader_parameter("masks", picture)
	material.set_shader_parameter("area", Vector4(-HALF, -HALF, HALF * 2.0, HALF * 2.0))
	material.set_shader_parameter("tint", Vector3(0.80, 0.80, 0.84))
	_keep(material, "ground.tres")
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
	var ground: MeshInstance3D = _add(MeshInstance3D.new(), "Ground")
	ground.mesh = _keep(mesh, "ground.res")
	ground.layers = 1 | 1 << 2
	var map: HeightMapShape3D = HeightMapShape3D.new()
	map.map_width = int(HALF * 2.0) + 1
	map.map_depth = map.map_width
	map.map_data = heights
	var body: StaticBody3D = _add(StaticBody3D.new(), "Floor")
	body.collision_layer = 1 | 64
	(_add(CollisionShape3D.new(), "Shape", body) as CollisionShape3D).shape = map


## The meshes of art/battlefield.py with the materials of the game.
func _take_pieces() -> void:
	var looks: Dictionary[String, Material] = {}
	looks["forge"] = _aged(load("res://assets/map/lobby/forge.tres"), "stone", {"saturation": 0.30, "tint": Vector3(0.86, 0.84, 0.84), "fire_reach": 2.6, "mud": 0.4})
	looks["iron_worn"] = _aged(null, "iron", {"tint": Vector3(0.17, 0.165, 0.16), "metal": 1.0, "rust": 0.55, "mud": 0.0})
	looks["wood"] = _aged(null, "wood", {"tint": Vector3(0.22, 0.18, 0.145), "mud": 0.8, "fire_reach": 3.0})
	var hot: StandardMaterial3D = StandardMaterial3D.new()
	hot.albedo_color = Color(0.10, 0.04, 0.02)
	hot.emission_enabled = true
	hot.emission = Color(1.0, 0.30, 0.05)
	hot.emission_energy_multiplier = 5.0
	looks["hot"] = _keep(hot, "hot.tres")
	looks["feather"] = _aged(null, "feather", {"tint": Vector3(0.016, 0.017, 0.023), "mud": 0.0})
	var beak: StandardMaterial3D = StandardMaterial3D.new()
	beak.albedo_color = Color(0.03, 0.03, 0.03)
	beak.roughness = 0.5
	looks["beak"] = _keep(beak, "beak.tres")
	var armor: Node = (load("res://assets/models/set_steel_male.glb") as PackedScene).instantiate()
	var steel: Material = (armor.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.surface_get_material(0)
	looks["set_steel_male"] = _aged(steel, "iron", {"tint": Vector3(0.75, 0.72, 0.70), "rust": 0.5, "mud": 0.45, "blood": 0.45})
	armor.free()
	var cloth: ShaderMaterial = ShaderMaterial.new()
	cloth.shader = load("res://scenes/areas/shaders/torn_cloth.gdshader")
	cloth.set_shader_parameter("color_map", load("res://assets/textures/map/banner.png"))
	looks["cloth"] = _keep(cloth, "cloth.tres")
	for title: String in SWORDS:
		var sword: Node = (load("res://assets/models/%s.glb" % title) as PackedScene).instantiate()
		for node: Node in sword.find_children("*", "MeshInstance3D", true, false):
			var mesh: ArrayMesh = (node as MeshInstance3D).mesh
			for i: int in mesh.get_surface_count():
				var old: BaseMaterial3D = mesh.surface_get_material(i) as BaseMaterial3D
				if old.resource_name != "glow":
					looks[title] = _aged(old, "blade", {"tint": Vector3(0.62, 0.57, 0.54), "rust": 0.85, "mud": 0.0, "blood": 0.8})
		sword.free()
	var cut: ShaderMaterial = ShaderMaterial.new()
	cut.shader = load("res://scenes/areas/shaders/masonry.gdshader")
	for half: String in ["a", "b"]:
		cut.set_shader_parameter("cracked_" + half, load("%srock_face_03_%s.webp" % [SCAN_DIR, half]))
		cut.set_shader_parameter("worn_" + half, load("%srock_08_%s.webp" % [SCAN_DIR, half]))
	looks["masonry"] = _keep(cut, "masonry.tres")
	# the ruins of the field are older and wetter than the smithy, and must not shine behind the hero
	_old_stone = _keep(cut.duplicate(), "masonry_old.tres")
	_old_stone.set_shader_parameter("tint", Vector3(0.66, 0.68, 0.67))
	ResourceSaver.save(_old_stone, OUT + "masonry_old.tres")
	var coals: ShaderMaterial = ShaderMaterial.new()
	coals.shader = load("res://scenes/areas/shaders/coals.gdshader")
	looks["coals"] = _keep(coals, "coals.tres")
	for file: String in [FIELD, MASONRY]:
		var source: Node = (load(file) as PackedScene).instantiate()
		for node: Node in source.find_children("*", "MeshInstance3D", true, false):
			var mesh: ArrayMesh = (node as MeshInstance3D).mesh.duplicate()
			var known: String = mesh.surface_get_material(0).resource_name
			mesh.surface_set_material(0, looks[known])
			_own[String(node.name)] = _keep(mesh, String(node.name).to_snake_case() + ".res")
		source.free()
	for title: String in SWORDS:
		_swords.append(_own["S" + title.substr(1)])


func _box(where: Transform3D, size: Vector3, title: String) -> void:
	var form: BoxShape3D = BoxShape3D.new()
	form.size = size
	var shape: CollisionShape3D = _add(CollisionShape3D.new(), title, _solids)
	shape.shape = form
	shape.transform = where.orthonormalized() * Transform3D(Basis.IDENTITY, Vector3.UP * size.y * 0.5)


func _post(where: Vector3, radius: float, title: String) -> void:
	var form: CylinderShape3D = CylinderShape3D.new()
	form.radius = radius
	form.height = 4.0
	var shape: CollisionShape3D = _add(CollisionShape3D.new(), title, _solids)
	shape.shape = form
	shape.position = where + Vector3.UP * 1.5


## turn and tilt in degrees. The height is the one of the ground, less what is buried.
func _put(mesh: Mesh, title: String, x: float, z: float, turn: float = 0.0, size: float = 1.0, sink: float = 0.0, tilt: Vector3 = Vector3.ZERO, parent: Node = null) -> MeshInstance3D:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.mesh = mesh
	piece.basis = (Basis(Vector3.UP, deg_to_rad(turn)) * Basis.from_euler(tilt * PI / 180.0)).scaled(Vector3.ONE * size)
	piece.position = Vector3(x, _height(Vector2(x, z)) - sink, z)
	return _add(piece, title, parent if parent != null else _pieces)


func _map(piece: String, x: float, z: float, turn: float = 0.0, size: float = 1.0, sink: float = 0.0, tilt: Vector3 = Vector3.ZERO, solid: float = 0.0) -> MeshInstance3D:
	var put: MeshInstance3D = _put(load(MESHES + piece + ".res"), piece, x, z, turn, size, sink, tilt)
	_dress(put, piece)
	if solid > 0.0:
		_post(put.position, solid, piece)
	return put


## A ruin of art/masonry.py, with a wall for who walks.
func _ruin(kind: String, x: float, z: float, turn: float = 0.0, size: float = 1.0, sink: float = 0.0, tilt: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var piece: MeshInstance3D = _put(_own[kind], kind, x, z, turn, size, sink, tilt)
	if Vector2(x, z).distance_to(Vector2(-1.0, -24.6)) > 6.5:
		piece.material_override = _old_stone
	if from_way(Vector2(x, z)) < EDGE_REACH:
		match kind:
			"PierA", "PierB":
				_post(piece.position, 0.75 * size, kind)
			"Gate":
				for side: float in [-1.8, 1.8]:
					_box(piece.transform * Transform3D(Basis.IDENTITY, Vector3(side, 0.0, 0.0)), Vector3(1.35, 3.5, 1.0) * size, kind)
			"MasonryA", "MasonryB":
				_box(piece.transform, Vector3(4.3, 3.0, 0.8) * size, kind)
			"Keep":
				_box(piece.transform, Vector3(6.4, 4.0, 1.1) * size, kind)
			"Heap":
				_post(piece.position, 0.8 * size, kind)
	return piece


func _light(at: Vector3, reach: float, power: float, title: String, color: Color = FIRE_LIGHT) -> OmniLight3D:
	var light: OmniLight3D = OmniLight3D.new()
	light.position = at
	light.omni_range = reach
	light.light_energy = power
	light.light_color = color
	light.omni_attenuation = 1.2
	light.light_volumetric_fog_energy = 1.8
	return _add(light, title)


## The smith stands between the furnace and the anvil, with his face to who comes. The numbers are the ones of Battlefield.
func _smithy() -> void:
	var place: Transform3D = Transform3D(Basis(Vector3.UP, _place.SMITH_YAW), _place.SMITH)
	var furnace: Transform3D = place * Transform3D(Basis(Vector3.UP, deg_to_rad(-10.0)), Vector3(0.35, 0.0, -2.75))
	var oven: MeshInstance3D = _put(_own["Oven"], "Furnace", furnace.origin.x, furnace.origin.z, rad_to_deg(furnace.basis.get_euler().y), 1.0, 0.04)
	var coals: MeshInstance3D = _put(_own["Coals"], "Coals", furnace.origin.x, furnace.origin.z)
	coals.transform = oven.transform
	coals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box(oven.transform, Vector3(2.5, 4.0, 2.0), "Furnace")
	var heart: Marker3D = _add(Marker3D.new(), "Hearth")
	heart.position = oven.transform * Vector3(0.0, 1.05, 0.22)
	# The fire is inside: its light leaves by the mouth, so the piers cut it and the walls to the sides stay to the moon.
	var fire: SpotLight3D = _add(SpotLight3D.new(), "FireSmithy")
	fire.look_at_from_position(oven.transform * Vector3(0.0, 1.30, 0.72), oven.transform * Vector3(0.0, 1.00, 2.6))
	fire.spot_range = 11.0
	fire.spot_angle = 60.0
	fire.spot_angle_attenuation = 0.5
	fire.spot_attenuation = 1.1
	fire.light_color = FIRE_LIGHT
	fire.light_energy = 9.0
	fire.light_volumetric_fog_energy = 0.8
	fire.shadow_enabled = true
	fire.shadow_blur = 2.0
	fire.shadow_bias = 0.06
	fire.shadow_normal_bias = 2.0
	fire.light_size = 0.12
	oven.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	# The smith stands so near that the same light would burn a hole in his arm: he has his own, weaker, only for his edges.
	var rim: SpotLight3D = fire.duplicate()
	fire.light_cull_mask &= ~_place.SMITH_LAYER
	rim.light_cull_mask = _place.SMITH_LAYER
	rim.light_energy = 1.7
	rim.light_volumetric_fog_energy = 0.0
	rim.shadow_enabled = false
	_add(rim, "FireRim")
	_light(oven.transform * Vector3(0.0, 1.15, 0.05), 1.5, 1.1, "FireInside", Color(1.0, 0.40, 0.13)).light_volumetric_fog_energy = 0.0
	# What the ground and the smoke give back of it, weak and without a shape.
	var back: OmniLight3D = _light(oven.transform * Vector3(0.0, 0.7, 2.3), 5.5, 0.8, "FireBounce", Color(1.0, 0.60, 0.33))
	back.light_specular = 0.0
	back.light_volumetric_fog_energy = 0.0
	# From far the smithy has to call: this one is only there while the lens is away (Battlefield._process).
	_light(oven.transform * Vector3(0.0, 1.1, 2.2), 11.0, 2.6, "FireFar", Color(1.0, 0.54, 0.20)).light_volumetric_fog_energy = 1.6
	# The moon is behind the walls. A cold light from the open side draws their stones and the side of him that the fire does not see.
	var cold: SpotLight3D = _add(SpotLight3D.new(), "MoonFill")
	cold.look_at_from_position(place * Vector3(-5.5, 6.0, 6.5), place * Vector3(0.0, 1.2, -1.5))
	cold.spot_range = 17.0
	cold.spot_angle = 42.0
	cold.spot_angle_attenuation = 0.6
	cold.spot_attenuation = 0.7
	cold.light_energy = 2.2
	cold.light_color = Color(0.60, 0.74, 1.0)
	cold.light_volumetric_fog_energy = 0.15
	cold.shadow_enabled = true
	cold.shadow_blur = 1.5
	var block: Transform3D = place * Transform3D(Basis(Vector3.UP, _place.ANVIL_YAW), _place.ANVIL)
	for title: String in ["Stump", "Bands"]:
		var log_piece: MeshInstance3D = _put(_own[title], title, block.origin.x, block.origin.z)
		log_piece.transform = block
	var anvil: MeshInstance3D = _put(_own["Anvil"], "Anvil", 0, 0)
	anvil.transform = block * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.52, 0.0))
	_post(block.origin, 0.55, "Anvil")
	# What he needs near him.
	var around: Array[Array] = [["wine_barrel_01", Vector3(-1.75, 0, -1.6), 20.0, 1.05, 0.45], ["wooden_crate_01", Vector3(2.35, 0, -2.0), 35.0, 1.1, 0.5], ["wooden_bucket_01", Vector3(1.75, 0, -0.9), 0.0, 1.2, 0.0],
			["wooden_stool_01", Vector3(-1.9, 0, -0.3), 40.0, 1.1, 0.0], ["wooden_crate_02", Vector3(2.7, 0, -1.0), -10.0, 0.9, 0.4]]
	for item: Array in around:
		var at: Vector3 = place * (item[1] as Vector3)
		_map(item[0], at.x, at.z, rad_to_deg(_place.SMITH_YAW) + float(item[2]), item[3], 0.0, Vector3.ZERO, item[4])
	# The walls of a house that is no more, open to the south.
	for wall: Array in [["MasonryA", -3.9, -27.0, 62.0], ["MasonryA", -1.9, -28.9, 188.0], ["MasonryA", 2.6, -28.6, -14.0], ["MasonryB", 4.6, -26.4, -58.0]]:
		var piece: MeshInstance3D = _put(_own[wall[0]], "Wall", wall[1], wall[2], wall[3])
		_box(piece.transform, Vector3(4.3, 3.0, 0.8), "Wall")
	_ruin("Heap", 3.6, -24.2, 30.0, 0.8)
	_ruin("Heap", -4.6, -24.7, 130.0, 0.9)
	_ruin("PierA", -5.3, -23.0, 20.0)
	_ruin("PierB", 5.7, -22.4, 118.0)
	# What is seen over the walls and through their gaps.
	_ruin("Keep", 7.6, -31.0, -32.0, 1.0, 0.3)
	_ruin("Keep", -7.0, -31.5, 40.0, 0.85, 0.3)
	_ruin("Keep", 0.0, -32.6, 14.0, 0.95, 0.3)
	_ruin("PierA", 5.4, -29.2, 8.0, 1.1)


## x and z of a place on the field, that is not on the way nor over the hero.
func _free(near: float, far: float) -> Vector2:
	for i: int in 200:
		var at: Vector2 = Vector2(_dice.randf_range(-far, far), _dice.randf_range(-24.0 - far * 0.3, far + 6.0))
		var off: float = from_way(at)
		if off > near and off < far and at.distance_to(Vector2(-1.0, -25.5)) > 6.0:
			return at
	return Vector2(far, 0.0)


func _sword(kind: int, x: float, z: float, lean: float, turn: float, deep: float, size: float = 1.1) -> void:
	# The blade is along -Z of the mesh: it goes into the ground.
	var piece: MeshInstance3D = _put(_swords[kind % _swords.size()], "Sword", x, z)
	piece.basis = (Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, lean) * Basis(Vector3.RIGHT, -PI * 0.5)).scaled(Vector3.ONE * size)
	piece.position += piece.basis.z * (1.24 - deep)


func _dead(pose: String, x: float, z: float, turn: float, sink: float = 0.0) -> void:
	_put(_own["Dead_" + pose], "Dead", x, z, turn, 1.0, sink)


func _army() -> void:
	# The ones that the lens passes by (Opening): each has its place.
	_dead("kneel", 5.2, 7.4, 205.0)
	_sword(1, 5.2 - 0.23, 7.4 + 0.49, 0.03, 0.4, 0.42, 1.15)
	_dead("back", 2.9, 10.4, 40.0)
	_dead("face", 7.6, 10.6, 160.0)
	_dead("sit", -3.4, 4.6, 145.0)
	_map("rock_moss_set_02_c", -3.75, 4.95, 30.0, 0.9, 0.1)
	_dead("face", -4.6, -2.4, 70.0)
	_dead("back", 3.5, -4.9, 250.0)
	_dead("back", -2.7, 8.6, 300.0)
	_dead("face", 4.4, 2.0, 285.0)
	_dead("sit", 4.3, -11.2, 215.0)
	_map("rock_moss_set_02_a", 4.75, -11.8, 80.0, 0.9, 0.1)
	_dead("face", -4.2, -10.4, 120.0)
	_dead("kneel", -5.6, -15.4, 60.0)
	_sword(0, -5.6 + 0.47, -15.4 + 0.25, 0.04, 1.4, 0.42, 1.15)
	for i: int in 7:
		var far: Vector2 = _free(7.5, 17.0)
		_dead(["back", "face", "kneel"][i % 3], far.x, far.y, _dice.randf() * 360.0)
	# Near the hero, but never where he rises.
	for near: Array in [[1.9, 1.3, 0.22, 1.0], [-1.8, -1.9, 0.30, 4.0], [2.5, -2.3, 0.14, 2.4], [-2.3, 1.6, 0.35, 5.5], [3.2, 5.2, 0.20, 0.6], [6.4, 8.3, 0.28, 3.0], [4.1, 9.2, 0.12, 5.0], [1.2, 8.0, 0.33, 2.0], [-1.5, 6.1, 0.18, 1.0]]:
		_sword(_dice.randi() % 3, near[0], near[1], near[2], near[3], _dice.randf_range(0.30, 0.55))
	for i: int in 64:
		var at: Vector2 = _free(3.2, 22.0)
		_sword(_dice.randi() % 3, at.x, at.y, _dice.randf_range(0.05, 0.45), _dice.randf() * TAU, _dice.randf_range(0.28, 0.62))
	for i: int in 26:
		var at: Vector2 = _free(3.0, 17.0)
		_map("kite_shield", at.x, at.y, _dice.randf() * 360.0, 1.0, 0.0, Vector3(-82.0 + _dice.randf_range(-6.0, 6.0), 0.0, 0.0))
	for i: int in 8:
		var at: Vector2 = _free(2.6, 11.0)
		_put(_own["Loose_Helm"], "Helm", at.x, at.y, _dice.randf() * 360.0, 1.0, -0.12, Vector3(_dice.randf_range(-70.0, 70.0), 0.0, 70.0))
	for place: Array in [[2.2, 3.3, 60.0], [-3.2, 0.6, 200.0], [6.0, 5.4, 20.0], [-3.9, -6.8, 100.0]]:
		_put(_own["Loose_Chest"], "Chest", place[0], place[1], place[2], 1.0, -0.17, Vector3(78.0, 0.0, 0.0))


## A material of the game as aged.gdshader. detail: the real material that is laid over it, with its size (turns in a meter), how much it
## changes the color and the relief. marks: what the place did to it.
func _aged(old: Material, detail: String, marks: Dictionary) -> Material:
	var key: String = "%d %s %s" % [old.get_instance_id() if old != null else 0, detail, marks]
	if not _made.has(key):
		var own: ShaderMaterial = ShaderMaterial.new()
		own.shader = load("res://scenes/areas/shaders/aged.gdshader")
		if old is ShaderMaterial and (old as ShaderMaterial).get_shader_parameter("color_map") != null:
			for title: String in ["color_map", "normal_map", "orm_map", "saturation", "tint", "moss", "metal"]:
				var value: Variant = (old as ShaderMaterial).get_shader_parameter(title)
				if value != null:
					own.set_shader_parameter(title, value)
		elif old is BaseMaterial3D:
			var base: BaseMaterial3D = old
			own.set_shader_parameter("color_map", base.albedo_texture)
			own.set_shader_parameter("normal_map", base.normal_texture)
			own.set_shader_parameter("orm_map", base.roughness_texture)
			own.set_shader_parameter("metal", base.metallic)
			own.set_shader_parameter("saturation", 0.6)
		var laid: Array = DETAILS[detail]
		own.set_shader_parameter("detail_a", load("res://assets/textures/map/%s_a.png" % laid[0]))
		own.set_shader_parameter("detail_b", load("res://assets/textures/map/%s_b.png" % laid[0]))
		own.set_shader_parameter("detail_mean", MEANS[laid[0]])
		own.set_shader_parameter("detail_size", laid[1])
		own.set_shader_parameter("detail_color", laid[2])
		own.set_shader_parameter("detail_relief", laid[3])
		for title: String in marks:
			own.set_shader_parameter(title, marks[title])
		_made[key] = _keep(own, "aged_%02d.tres" % _made.size())
	return _made[key]


## What each piece of the map is made of.
func _dress(piece: MeshInstance3D, title: String) -> void:
	var detail: String = "scan"
	var marks: Dictionary = {"mud": 0.7, "fire_reach": 3.6}
	if title in ["wall", "pillar", "arch", "statue", "colossus_head", "colossus_hand"]:
		detail = "stone"
		marks["moss"] = 0.55
		marks["mud"] = 0.9
	elif title.begins_with("rubble"):
		detail = "stone"
		marks["moss"] = 0.35
	elif title.begins_with("wooden") or title.begins_with("wine"):
		detail = "wood_scan"
		marks["metal"] = 1.0
		marks["saturation"] = 0.26
		marks["rust"] = 0.7
		marks["mud"] = 0.5
	elif title.begins_with("dead_tree"):
		detail = "bark"
		marks["tint"] = Vector3(0.27, 0.25, 0.23)
		marks["fire_reach"] = 0.0
	elif title == "kite_shield":
		detail = "iron"
		marks = {"tint": Vector3(0.36, 0.32, 0.30), "rust": 0.8, "mud": 1.0, "blood": 0.8, "metal": 1.0}
	elif title.begins_with("rock") or title.begins_with("nama"):
		marks["moss"] = 0.4
	for k: int in piece.mesh.get_surface_count():
		var old: Material = piece.mesh.surface_get_material(k)
		if old is ShaderMaterial and (old as ShaderMaterial).get_shader_parameter("color_map") != null:
			piece.set_surface_override_material(k, _aged(old, detail, marks))
		elif title.begins_with("dead_tree"):
			piece.set_surface_override_material(k, _aged(null, "bark", {"tint": Vector3(0.085, 0.074, 0.064), "mud": 0.4, "moss": 0.3, "detail_size": 0.55, "detail_relief": 1.4, "detail_color": 1.0, "furrows": 1.0}))


func _ruins() -> void:
	var castle: MeshInstance3D = _map("castle", 9.0, -112.0, -8.0, 1.25, 4.0)
	var old: ShaderMaterial = castle.mesh.surface_get_material(0)
	var broken: ShaderMaterial = ShaderMaterial.new()
	broken.shader = load("res://scenes/areas/shaders/fallen_castle.gdshader")
	broken.set_shader_parameter("color_map", old.get_shader_parameter("color_map"))
	broken.set_shader_parameter("normal_map", old.get_shader_parameter("normal_map"))
	broken.set_shader_parameter("detail_a", load("res://assets/textures/map/rock_wall_08_a.png"))
	broken.set_shader_parameter("detail_b", load("res://assets/textures/map/rock_wall_08_b.png"))
	castle.material_override = _keep(broken, "castle.tres")
	castle.name = "Castle"
	castle.position.y = -3.0
	broken.set_shader_parameter("embers", 0.4)
	_ruin("Gate", -7.5, -13.0, 62.0, 1.1, 0.1)
	_ruin("Gate", 8.6, -18.0, -40.0, 1.05, 0.1)
	_map("colossus_head", 9.6, -5.4, -62.0, 1.15, 0.7, Vector3(10.0, 0.0, 22.0), 2.0)
	_ruin("Keep", -11.5, 3.5, 74.0, 1.05, 0.2)
	_ruin("Keep", 1.5, 21.0, 176.0, 1.1, 0.2)
	_ruin("Gate", 15.0, 3.0, -70.0, 1.0, 0.2)
	for i: int in 9:
		var at: Vector2 = _free(9.0, 19.0)
		var down: bool = i % 3 == 0
		_ruin("PierB" if down else "PierA", at.x, at.y, _dice.randf() * 360.0, _dice.randf_range(0.9, 1.25), 0.1, Vector3(_dice.randf_range(-5.0, 5.0), 0.0, _dice.randf_range(-5.0, 5.0)))
	for i: int in 14:
		var at: Vector2 = _free(6.5, 19.0)
		_ruin("Heap", at.x, at.y, _dice.randf() * 360.0, _dice.randf_range(0.8, 1.6))
	for i: int in 9:
		var at: Vector2 = _free(12.0, 24.0)
		_ruin(["MasonryA", "Keep", "MasonryB"][i % 3], at.x, at.y, _dice.randf() * 360.0, _dice.randf_range(0.9, 1.2), 0.25, Vector3(0.0, 0.0, _dice.randf_range(-3.0, 3.0)))
	for i: int in 30:
		var at: Vector2 = _free(4.5, 18.0)
		_map(["rock_moss_set_02_a", "rock_moss_set_02_c", "rock_moss_set_02_e", "rock_moss_set_01_b"][i % 4], at.x, at.y, _dice.randf() * 360.0, _dice.randf_range(0.4, 1.0), 0.12)
	for i: int in 26:
		var at: Vector2 = _free(13.0, 34.0)
		if absf(at.x - 6.0) < 9.0 and at.y < -20.0:
			continue
		# nor in front of the first picture of the opening
		if Geometry2D.get_closest_point_to_segment(at, Vector2(14.0, 32.0), Vector2(2.0, 4.0)).distance_to(at) < 7.0:
			continue
		_map(["dead_tree_a", "dead_tree_c", "dead_tree_b", "dead_tree_d"][i % 4], at.x, at.y, _dice.randf() * 360.0, _dice.randf_range(0.9, 1.35), 0.3)
	for i: int in 22:
		var angle: float = i / 22.0 * TAU
		var at: Vector2 = Vector2(sin(angle) * 33.0, -12.0 - cos(angle) * 44.0)
		if absf(at.x - 3.0) < 19.0 and at.y < -20.0:
			continue
		_map(["rock_face_01", "rock_face_02"][i % 2], at.x, at.y, _dice.randf() * 360.0, _dice.randf_range(0.7, 1.1), 0.9)


## Small things that make a floor out of a picture of a floor: stones, dead grass and twigs, in clumps and never in the way of a foot.
func _litter() -> void:
	_make_tufts()
	var dead: ShaderMaterial = ShaderMaterial.new()
	dead.shader = load("res://scenes/areas/shaders/grass.gdshader")
	for look: Array in [["root_color", Color(0.10, 0.085, 0.06)], ["tip_color", Color(0.23, 0.205, 0.155)], ["moss_color", Color(0.16, 0.15, 0.115)], ["dry_color", Color(0.29, 0.255, 0.20)]]:
		dead.set_shader_parameter(look[0], look[1])
	dead = _keep(dead, "dead_grass.tres")
	var spots: Dictionary = {}
	for i: int in 26000:
		var at: Vector2 = Vector2(_dice.randf_range(-20.0, 20.0), _dice.randf_range(-36.0, 24.0))
		var smithy: float = (at - Vector2(-1.0, -24.6)).length()
		var clump: float = _noise.get_noise_2dv(at * 9.0 + Vector2(0, 700)) + 0.5 * _noise.get_noise_2dv(at * 31.0)
		var off: float = from_way(at)
		var hero: float = at.distance_to(Vector2(-0.15, 0.2))
		if i % 5 > 2:
			continue
		var size: float = 0.018 + 0.16 * pow(_dice.randf(), 5.0)
		if clump < -0.05 or (hero < 1.1 and size > 0.035) or (off < 1.0 and size > 0.06) or (smithy < 3.6 and size > 0.05):
			continue
		_spot(spots, "Pebble%d" % (i % 4), at, size, size * 0.02, _dice.randf() * TAU, 0.5)
	# Dead grass: thick at the foot of what stands or lies there, a few islands between, none on the way.
	var roots: Array[Vector3] = []
	for piece: Node in _pieces.get_children():
		var name_of: String = String(piece.name)
		var spot: Vector3 = (piece as Node3D).position
		if name_of.begins_with("Dead"):
			roots.append(Vector3(spot.x, spot.z, 1.0))
		elif name_of.begins_with("Pier") or name_of.begins_with("Heap") or name_of.begins_with("rock") or name_of.begins_with("dead_tree") or name_of.begins_with("statue"):
			roots.append(Vector3(spot.x, spot.z, 1.3))
		elif name_of.begins_with("Gate") or name_of.begins_with("Keep") or name_of.begins_with("Masonry"):
			for step: float in [-2.0, -1.2, 1.2, 2.0]:
				var foot: Vector3 = (piece as Node3D).transform * Vector3(step, 0.0, _dice.randf_range(-0.8, 0.8))
				roots.append(Vector3(foot.x, foot.z, 1.0))
	for i: int in 46:
		var island: Vector2 = _free(2.0, 18.0)
		roots.append(Vector3(island.x, island.y, _dice.randf_range(0.5, 1.6)))
	for root: Vector3 in roots:
		for i: int in int(26.0 * root.z):
			var at: Vector2 = Vector2(root.x, root.y) + Vector2(_dice.randfn(), _dice.randfn()) * 0.55 * root.z
			if at.distance_to(Vector2(-0.15, 0.2)) < 1.5 or at.distance_to(Vector2(-1.0, -24.6)) < 4.2 or from_way(at) < 0.9 or (absf(at.x) < 3.2 and at.y > -4.2 and at.y < 0.6):
				continue
			_spot(spots, "Tuft%d" % (_dice.randi() % 4), at, _dice.randf_range(0.55, 1.25), -0.01, _dice.randf() * TAU, 0.15)
	for i: int in 70:
		var at: Vector2 = _free(1.6, 15.0)
		_spot(spots, "dry_branches_medium_01_%s" % ["a", "b", "c"][i % 3], at, _dice.randf_range(0.5, 1.0), 0.0, _dice.randf() * TAU, 0.0)
	# The lens lies on the ground beside his hand.
	for i: int in 1500:
		var at: Vector2 = Vector2(_dice.randf_range(-2.6, 1.4), _dice.randf_range(-3.0, 1.0))
		if _noise.get_noise_2dv(at * 60.0) < -0.1:
			continue
		var size: float = 0.005 + 0.026 * pow(_dice.randf(), 3.0)
		_spot(spots, "Pebble%d" % (i % 4), at, size, size * 0.12, _dice.randf() * TAU, 0.6)
	var folder: Node3D = _add(Node3D.new(), "Litter")
	for key: Array in spots:
		var buffer: PackedFloat32Array = spots[key]
		var multi: MultiMesh = MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = _own[key[0]] if _own.has(key[0]) else load(MESHES + key[0] + ".res")
		multi.instance_count = buffer.size() / 12
		multi.buffer = buffer
		var many: MultiMeshInstance3D = _add(MultiMeshInstance3D.new(), "Litter", folder)
		many.multimesh = multi
		many.position = Vector3(key[1] * CLUMP, 0.0, key[2] * CLUMP)
		many.custom_aabb = AABB(Vector3(-1.0, -3.0, -1.0), Vector3(CLUMP + 2.0, 8.0, CLUMP + 2.0))
		many.visibility_range_end = 34.0
		many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if String(key[0]).begins_with("dry") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if String(key[0]).begins_with("Tuft"):
			many.material_override = dead
		elif String(key[0]).begins_with("dry"):
			many.material_override = _aged(null, "bark", {"tint": Vector3(0.10, 0.085, 0.07), "mud": 0.0})


## Four tufts of thin dry blades, bent by their own weight and some of them broken.
func _make_tufts() -> void:
	for kind: int in 4:
		var tool: SurfaceTool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var high: float = [0.42, 0.30, 0.20, 0.34][kind]
		for blade: int in [34, 42, 46, 26][kind]:
			var turn: float = _dice.randf() * TAU
			var out: Vector3 = Vector3(cos(turn), 0.0, sin(turn))
			var side: Vector3 = Vector3(-out.z, 0.0, out.x)
			var from: Vector3 = Vector3(_dice.randfn(), 0.0, _dice.randfn()) * 0.055
			var long: float = high * _dice.randf_range(0.45, 1.25)
			var lean: float = _dice.randf_range(0.05, 0.55)
			var bow: float = _dice.randf_range(0.3, 1.5)
			var snap: int = _dice.randi_range(2, 3) if _dice.randf() < 0.25 else 99
			var wide: float = _dice.randf_range(0.0022, 0.0046)
			var spine: Array[Vector3] = [from]
			for k: int in range(1, 6):
				var angle: float = lean + bow * pow(k / 5.0, 2.0) + (1.5 if k > snap else 0.0)
				spine.append(spine[k - 1] + (out * sin(angle) + Vector3.UP * cos(angle)) * long / 5.0)
			for k: int in 5:
				var a: float = k / 5.0
				var b: float = (k + 1) / 5.0
				var wa: Vector3 = side * wide * (1.0 - a * a)
				var wb: Vector3 = side * wide * (1.0 - b * b)
				var up: Vector3 = side.cross(spine[k + 1] - spine[k]).normalized()
				for corner: Array in [[spine[k] - wa, a], [spine[k] + wa, a], [spine[k + 1] + wb, b], [spine[k] - wa, a], [spine[k + 1] + wb, b], [spine[k + 1] - wb, b]]:
					tool.set_normal(up)
					tool.set_uv(Vector2(0.5, corner[1]))
					tool.add_vertex(corner[0])
		_own["Tuft%d" % kind] = _keep(tool.commit(), "tuft_%d.res" % kind)


func _spot(spots: Dictionary, title: String, at: Vector2, size: float, lift: float, turn: float, tilt: float) -> void:
	var key: Array = [title, floori(at.x / CLUMP), floori(at.y / CLUMP)]
	if not spots.has(key):
		spots[key] = PackedFloat32Array()
	var spin: Basis = (Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, _dice.randf_range(-tilt, tilt))).scaled(Vector3.ONE * size)
	var where: Vector3 = Vector3(at.x - float(key[1]) * CLUMP, _height(at) + lift, at.y - float(key[2]) * CLUMP)
	var buffer: PackedFloat32Array = spots[key]
	for row: int in 3:
		buffer.append_array([spin.x[row], spin.y[row], spin.z[row], where[row]])
	spots[key] = buffer


## A picture of its own for a stain: height says how much of each place it covers, from 0 to 1, with x and y from -1 to 1.
func _stain_images(title: String, color: Color, rough: float, cover: Callable) -> Array[Texture2D]:
	var side: int = 256
	var colors: Image = Image.create(side, side, true, Image.FORMAT_RGBA8)
	var orm: Image = Image.create(side, side, true, Image.FORMAT_RGBA8)
	var heights: Image = Image.create(side, side, false, Image.FORMAT_RGBA8)
	for y: int in side:
		for x: int in side:
			var at: Vector2 = Vector2(x + 0.5, y + 0.5) / side * 2.0 - Vector2.ONE
			var much: float = clampf(cover.call(at), 0.0, 1.0) * smoothstep(1.0, 0.82, at.length())
			var grain: float = _noise.get_noise_2dv(at * 260.0) * 0.5 + 0.5
			colors.set_pixel(x, y, Color(color.r * (0.6 + 0.8 * grain), color.g * (0.6 + 0.8 * grain), color.b * (0.6 + 0.8 * grain), much))
			orm.set_pixel(x, y, Color(1.0 - much * 0.4, lerpf(rough + 0.3, rough, much) + grain * 0.15, 0.0, much))
			heights.set_pixel(x, y, Color(much, much, much))
	heights.bump_map_to_normal_map(6.0)
	var made: Array[Texture2D] = []
	for image: Image in [colors, heights, orm] as Array[Image]:
		image.generate_mipmaps()
		made.append(_keep(ImageTexture.create_from_image(image), "%s_%d.res" % [title, made.size()]))
	return made


## What was spilled and what broke: old blood under the dead, cracks in the slabs of the smithy and soot in front of the furnace.
func _stains() -> void:
	var blood: Array[Texture2D] = _stain_images("blood", Color(0.115, 0.017, 0.012), 0.40, func(at: Vector2) -> float:
		var edge: float = 0.52 + _noise.get_noise_2dv(at * 22.0 + Vector2(300, 0)) * 0.55
		var drops: float = smoothstep(0.42, 0.50, _noise.get_noise_2dv(at * 130.0 + Vector2(0, 90)))
		return maxf(smoothstep(edge, edge - 0.12, at.length()) * (0.45 + 0.30 * smoothstep(0.0, edge, at.length()) + 0.45 * smoothstep(-0.25, 0.30, _noise.get_noise_2dv(at * 48.0 + Vector2(0, 220)))), drops * 0.9))
	var cracks: Array[Texture2D] = _stain_images("cracks", Color(0.012, 0.011, 0.010), 0.85, func(at: Vector2) -> float:
		var bent: Vector2 = at + Vector2(_noise.get_noise_2dv(at * 40.0), _noise.get_noise_2dv(at * 40.0 + Vector2(70, 0))) * 0.22
		var line: float = absf(_noise.get_noise_2dv(bent * 24.0 + Vector2(0, 500)))
		return smoothstep(0.022 * (1.2 - at.length()), 0.004, line))
	var soot: Array[Texture2D] = _stain_images("soot", Color(0.014, 0.012, 0.011), 0.82, func(at: Vector2) -> float:
		return smoothstep(0.95, 0.15, at.length() + _noise.get_noise_2dv(at * 30.0) * 0.6) * 0.85)
	var place: Transform3D = Transform3D(Basis(Vector3.UP, _place.SMITH_YAW), _place.SMITH)
	_stain(soot, place * Vector3(0.3, 0, -1.2), 3.6)
	_stain(soot, place * Vector3(0.0, 0, 1.0), 2.2)
	for at: Vector3 in [Vector3(1.6, 0, 1.4), Vector3(-1.5, 0, 0.6), Vector3(0.4, 0, 2.6)] as Array[Vector3]:
		_stain(cracks, place * at, 2.0)
	for spot: Vector3 in [Vector3(0.35, 0, -0.45), Vector3(-0.7, 0, 0.35), Vector3(1.4, 0, -4.2), Vector3(-0.8, 0, -7.5)] as Array[Vector3]:
		_stain(cracks if spot.z < -4.0 else blood, spot, 1.7)
	for piece: Node in _pieces.get_children():
		if String(piece.name).begins_with("Dead") and _dice.randf() < 0.75:
			_stain(blood, (piece as Node3D).position + Vector3(_dice.randf_range(-0.3, 0.3), 0.0, _dice.randf_range(-0.3, 0.3)), _dice.randf_range(1.5, 2.4))


func _stain(images: Array[Texture2D], at: Vector3, wide: float) -> void:
	var stain: Decal = Decal.new()
	stain.size = Vector3(wide, 0.9, wide)
	stain.texture_albedo = images[0]
	stain.texture_normal = images[1]
	stain.texture_orm = images[2]
	stain.position = Vector3(at.x, _height(Vector2(at.x, at.z)), at.z)
	stain.rotation.y = _dice.randf() * TAU
	stain.normal_fade = 0.4
	stain.upper_fade = 0.6
	stain.distance_fade_enabled = true
	stain.distance_fade_begin = 22.0
	stain.distance_fade_length = 8.0
	# only on the ground (layer 3 of the picture), not on who walks over it
	stain.cull_mask = 1 << 2
	_add(stain, "Stain")


func _banners() -> void:
	var pole: CylinderMesh = CylinderMesh.new()
	pole.top_radius = 0.035
	pole.bottom_radius = 0.05
	pole.height = 5.2
	pole.radial_segments = 10
	pole.material = _aged(null, "wood", {"tint": Vector3(0.22, 0.18, 0.145), "mud": 0.8})
	var bar: CylinderMesh = CylinderMesh.new()
	bar.top_radius = 0.028
	bar.bottom_radius = 0.028
	bar.height = 1.45
	bar.radial_segments = 8
	bar.material = pole.material
	var number: int = 0
	for data: Array in [[-3.6, 11.0, 25.0, 4.0], [7.9, 3.4, -20.0, -7.0], [-5.6, 6.8, 40.0, 9.0], [6.3, -8.2, -35.0, 6.0], [-6.6, -6.4, 30.0, -5.0], [-6.4, -19.2, 20.0, 5.0], [7.4, -14.6, -30.0, -8.0], [-10.5, 9.0, 10.0, 12.0], [11.5, 9.5, -15.0, 5.0], [1.5, 15.5, 5.0, -6.0]]:
		var stand: Node3D = _add(Node3D.new(), "Banner", _pieces)
		stand.position = Vector3(data[0], _height(Vector2(data[0], data[1])), data[1])
		stand.rotation_degrees = Vector3(float(data[3]) * 0.4, data[2], data[3])
		var stick: MeshInstance3D = _add(MeshInstance3D.new(), "Pole", stand)
		stick.mesh = pole
		stick.position.y = 2.2
		var across: MeshInstance3D = _add(MeshInstance3D.new(), "Bar", stand)
		across.mesh = bar
		across.position = Vector3(0.0, 4.55, 0.05)
		across.rotation_degrees.z = 90.0
		var cloth: MeshInstance3D = _add(MeshInstance3D.new(), "Cloth", stand)
		cloth.mesh = _own["Cloth"]
		cloth.position = Vector3(0.0, 4.54, 0.08)
		var own: ShaderMaterial = (_own["Cloth"].surface_get_material(0) as ShaderMaterial).duplicate()
		own.set_shader_parameter("seed", number * 0.37)
		own.set_shader_parameter("torn", [0.45, 0.7, 0.6][number % 3])
		cloth.material_override = own
		cloth.extra_cull_margin = 1.0
		number += 1
