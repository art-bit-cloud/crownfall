extends SceneTree
## Dresses the props of assets/props, saves their meshes among those of the map and makes one scene for each, ready to be placed:
## mesh, collision, and fire with its light where there is one. The brazier takes the place of the old one in every scene that has it.
## Usage: godot --headless --path . -s res://tools/build_props.gd

const FROM: String = "res://assets/props/"
const MESHES: String = "res://assets/map/meshes/"
const MATERIALS: String = "res://assets/map/materials/"
const SCENES: String = "res://scenes/props/"

## By file: values of the shader; by object: name of the mesh, boxes of collision [middle, size], fires [mesh of the flame or none, place of the light, its power, its reach].
const PROPS: Dictionary[String, Dictionary] = {
	"brazier": {
		"look": {"ember": 1.0, "metal": 0.8, "tint": Vector3(0.42, 0.40, 0.39), "rough_from": 0.5},
		"parts": {"brazier": {"boxes": [[Vector3(0, 0.75, 0), Vector3(1.05, 1.5, 1.05)]], "fires": [["brazier1", Vector3(0, 1.75, 0), 2.4, 9.0]]}},
	},
	"irons": {
		"look": {"glass": 1.0, "metal": 0.8, "tint": Vector3(0.80, 0.76, 0.72), "rough_from": 0.45},
		"parts": {
			"wall_torch": {"fires": [["wall_torch1", Vector3(0, 1.05, 0.55), 1.7, 6.5]]},
			"candelabrum": {"boxes": [[Vector3(0, 0.95, 0), Vector3(0.5, 1.9, 0.5)]], "fires": [["candelabrum1", Vector3(0, 2.05, 0), 1.3, 5.5]]},
			"lantern_post": {"boxes": [[Vector3(0.05, 1.1, 0), Vector3(0.55, 2.2, 0.5)]], "fires": [["", Vector3(-0.13, 1.05, 0.30), 1.2, 5.5]]},
		},
	},
	"knight": {
		"look": {"metal": 0.0, "tint": Vector3(0.62, 0.63, 0.67), "saturation": 0.45, "rough_from": 0.9, "moss": 0.35, "grain": 0.8, "damp_share": 0.25},
		"parts": {"broken_knight": {"boxes": [[Vector3(0, 0.65, 0), Vector3(1.35, 1.3, 1.35)], [Vector3(0, 2.75, 0), Vector3(1.0, 3.0, 0.8)]]}},
	},
	"columns": {
		"look": {"metal": 0.0, "tint": Vector3(0.95, 0.93, 0.92), "saturation": 0.5, "rough_from": 0.95, "moss": 0.4, "grain": 1.0, "damp_share": 0.2, "relief": 0.8},
		"parts": {
			"column_tall": {"boxes": [[Vector3(0, 0.55, 0), Vector3(1.5, 1.1, 1.6)], [Vector3(0, 3.2, 0), Vector3(1.0, 4.4, 1.0)]]},
			"column_broken": {"boxes": [[Vector3(0, 0.55, 0), Vector3(1.45, 1.1, 1.6)], [Vector3(0, 2.7, 0), Vector3(1.0, 3.4, 1.0)]]},
			"column_fallen": {"boxes": [[Vector3(0, 0.9, 0), Vector3(1.75, 1.8, 2.3)], [Vector3(0.2, 3.2, 0), Vector3(1.0, 3.3, 1.0)]]},
		},
	},
	"chest": {
		"look": {"metal": 0.7, "tint": Vector3(1.45, 1.22, 1.02), "rough_from": 0.6, "grain": 0.6, "damp_share": 0.4},
		"parts": {"gothic_chest": {"boxes": [[Vector3(0, 0.42, 0), Vector3(1.0, 0.84, 0.78)]]}},
	},
	"banner_stand": {
		"look": {"metal": 0.8, "tint": Vector3(0.50, 0.44, 0.44), "saturation": 0.8, "rough_from": 0.7, "grain": 0.5, "damp_share": 0.2},
		"parts": {"banner_stand": {"boxes": [[Vector3(0, 0.2, 0), Vector3(0.7, 0.4, 0.7)], [Vector3(0, 1.9, 0), Vector3(0.3, 3.0, 0.3)]]}},
	},
	"supplies": {
		"look": {"metal": 0.7, "tint": Vector3(0.78, 0.66, 0.54), "saturation": 0.8, "rough_from": 0.78, "grain": 0.75, "damp_share": 0.3},
		"parts": {
			"old_barrel": {"boxes": [[Vector3(0, 0.52, 0), Vector3(0.72, 1.04, 0.72)]]},
			"old_crates": {"boxes": [[Vector3(0, 0.66, 0), Vector3(0.78, 1.32, 1.05)]]},
			"broken_crate": {"boxes": [[Vector3(0, 0.4, 0), Vector3(0.95, 0.8, 1.3)]]},
		},
	},
}
## The tops of the candles, as art/props/make.py found them.
const CANDLES: Array[Vector3] = [Vector3(-0.118, 1.855, 0.24), Vector3(0.112, 1.853, -0.242), Vector3(0.26, 1.852, 0.004), Vector3(-0.263, 1.852, 0.158),
	Vector3(0.258, 1.85, -0.157), Vector3(-0.232, 1.848, -0.179), Vector3(0.025, 1.848, 0.311)]

var _dice: RandomNumberGenerator = RandomNumberGenerator.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(SCENES)
	# tongues [foot, width, height, strength], smoke, sparks [how many, radius of the bed, height of the bed]
	var tongues: Array = [[Vector3(0, 1.04, 0), 1.35, 1.80, 1.0], [Vector3(0.22, 1.05, 0.12), 0.75, 1.0, 0.8], [Vector3(-0.22, 1.05, 0.10), 0.80, 1.15, 0.8], [Vector3(0.02, 1.05, -0.24), 0.75, 1.05, 0.8]]
	_fire("brazier1", tongues, [[Vector3(0, 1.75, 0), 1.2, 2.0, 0.34]], [16, 0.36, 1.15, 0.026], 1.0, 1.0)
	# the bonfire of the camp of the hunt, on its own logs
	_fire("bonfire1", [[Vector3(0, 0.10, 0), 2.1, 2.7, 1.0], [Vector3(0.36, 0.12, 0.18), 1.2, 1.5, 0.8], [Vector3(-0.36, 0.12, 0.14), 1.3, 1.7, 0.8], [Vector3(0.04, 0.12, -0.38), 1.2, 1.6, 0.8]],
			[[Vector3(0, 1.5, 0), 1.8, 3.0, 0.34]], [20, 0.5, 0.3, 0.03], 1.0, 0.8)
	var torch: Vector3 = Vector3(-0.02, 0.70, 0.40)
	_fire("wall_torch1", [[torch, 0.46, 1.0, 1.0], [torch + Vector3(0.03, 0.0, 0.03), 0.36, 0.66, 0.8]],
			[[torch + Vector3.UP * 0.45, 0.5, 1.0, 0.25]], [6, 0.08, 0.80, 0.016], 1.0, 1.2)
	var lit: Array = []
	for top: Vector3 in CANDLES:
		lit.append([top - Vector3.UP * 0.02, 0.075, 0.17, 1.0, 0.2])
	_fire("candelabrum1", lit, [], [0, 0.0, 0.0, 0.0], 1.0, 0.45)
	for file: String in PROPS:
		_prop(file, PROPS[file])
	print("PROPS_DONE")
	quit()


func _keep(what: Resource, path: String) -> void:
	var result: Error = ResourceSaver.save(what, path, ResourceSaver.FLAG_COMPRESS)
	if result != OK:
		push_error("%s: %s" % [path, error_string(result)])
	what.take_over_path(path)


func _prop(file: String, data: Dictionary) -> void:
	var source: Node = (load(FROM + file + ".glb") as PackedScene).instantiate()
	var material: ShaderMaterial = null
	for node: Node in source.find_children("*", "MeshInstance3D", true, false):
		var found: MeshInstance3D = node as MeshInstance3D
		var part: Dictionary = data["parts"][String(found.name)]
		if material == null:
			var old: BaseMaterial3D = found.mesh.surface_get_material(0)
			material = ShaderMaterial.new()
			material.shader = load("res://scenes/areas/shaders/forged.gdshader")
			material.set_shader_parameter("color_map", old.albedo_texture)
			material.set_shader_parameter("normal_map", old.normal_texture)
			material.set_shader_parameter("orm_map", old.roughness_texture)
			for key: String in data["look"]:
				material.set_shader_parameter(key, data["look"][key])
			_keep(material, MATERIALS + "prop_%s.tres" % file)
		var mesh: ArrayMesh = found.mesh.duplicate()
		mesh.surface_set_material(0, material)
		_keep(mesh, MESHES + String(found.name) + ".res")
		_scene(String(found.name), mesh, part)
	source.free()


func _scene(title: String, mesh: ArrayMesh, part: Dictionary) -> void:
	var root: StaticBody3D = StaticBody3D.new()
	root.name = title.to_pascal_case()
	root.collision_layer = 1 | 64
	root.collision_mask = 0
	var body: MeshInstance3D = MeshInstance3D.new()
	body.name = "Mesh"
	body.mesh = mesh
	_put(body, root, root)
	for box: Array in part.get("boxes", []):
		var form: BoxShape3D = BoxShape3D.new()
		form.size = box[1]
		var shape: CollisionShape3D = CollisionShape3D.new()
		shape.name = "Shape"
		shape.shape = form
		shape.position = box[0]
		_put(shape, root, root)
	for fire: Array in part.get("fires", []):
		if fire[0] != "":
			var flame: MeshInstance3D = MeshInstance3D.new()
			flame.name = "Flame"
			flame.mesh = load(MESHES + fire[0] + ".res")
			flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_put(flame, root, root)
		var light: OmniLight3D = OmniLight3D.new()
		light.name = "Fire"
		light.position = fire[1]
		light.light_energy = fire[2]
		light.omni_range = fire[3]
		light.light_color = Color(1.0, 0.56, 0.25)
		light.omni_attenuation = 1.15
		light.distance_fade_enabled = true
		light.distance_fade_begin = 34.0
		light.distance_fade_length = 10.0
		light.add_to_group(&"flicker", true)
		_put(light, root, root)
	var scene: PackedScene = PackedScene.new()
	scene.pack(root)
	_keep(scene, SCENES + title + ".tscn")
	root.free()


func _put(node: Node, parent: Node, owned_by: Node) -> void:
	parent.add_child(node, true)
	node.owner = owned_by


## All the cards of a fire in one mesh: a single draw.
func _fire(title: String, tongues: Array, smokes: Array, sparks: Array, power: float, pace: float) -> void:
	_dice.seed = title.hash()
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for smoke: Array in smokes:
		_card(tool, smoke[0], smoke[1], smoke[2], 0.5, smoke[3])
	for tongue: Array in tongues:
		_card(tool, tongue[0], tongue[1], tongue[2], tongue[4] if tongue.size() > 4 else 0.0, tongue[3])
	var top: float = 0.0
	for i: int in int(sparks[0]):
		var foot: Vector3 = Vector3(_dice.randf_range(-1, 1), 0.0, _dice.randf_range(-1, 1)).limit_length() * float(sparks[1]) + Vector3.UP * float(sparks[2])
		_card(tool, foot, sparks[3], sparks[3], 1.0, 1.0)
	for card: Array in tongues + smokes:
		top = maxf(top, (card[0] as Vector3).y + float(card[2]))
	var mesh: ArrayMesh = tool.commit()
	mesh.custom_aabb = AABB(Vector3(-1.0, 0.0, -1.0), Vector3(2.0, top + 1.0, 2.0))
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load("res://scenes/areas/shaders/flame.gdshader")
	material.set_shader_parameter("power", power)
	material.set_shader_parameter("pace", pace)
	material.set_shader_parameter("sheet", load("res://assets/map/textures/fire_sheet.png"))
	_keep(material, MATERIALS + "flame_%s.tres" % title)
	mesh.surface_set_material(0, material)
	_keep(mesh, MESHES + title + ".res")


func _card(tool: SurfaceTool, foot: Vector3, wide: float, high: float, kind: float, strength: float) -> void:
	var seed_: float = _dice.randf()
	for corner: Vector2 in [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)] as Array[Vector2]:
		tool.set_color(Color(seed_, kind, strength))
		tool.set_uv(corner)
		tool.set_uv2(Vector2(wide, high))
		tool.set_normal(Vector3.UP)
		tool.add_vertex(foot)
