class_name PotionBottle
extends Node3D
## The bottle of the potion of life: thick glass, a brass collar and the red liquid. The middle of the fist is at the origin and the neck goes up.

const RINGS: int = 12
## Radius and height.
const GLASS: Array[Vector2] = [Vector2(0.0, -0.125), Vector2(0.052, -0.120), Vector2(0.074, -0.090), Vector2(0.076, -0.055), Vector2(0.058, -0.010), Vector2(0.030, 0.030), Vector2(0.024, 0.095), Vector2(0.024, 0.150)]
const LIQUID: Array[Vector2] = [Vector2(0.0, -0.114), Vector2(0.044, -0.110), Vector2(0.064, -0.086), Vector2(0.065, -0.056), Vector2(0.050, -0.016), Vector2(0.022, 0.026), Vector2(0.0, 0.030)]
const COLLAR: Array[Vector2] = [Vector2(0.028, 0.128), Vector2(0.036, 0.134), Vector2(0.036, 0.158), Vector2(0.027, 0.164)]
const RED: Color = Color(0.72, 0.012, 0.02)

static var _meshes: Array[ArrayMesh] = []

var _liquid: MeshInstance3D


func _init() -> void:
	if _meshes.is_empty():
		_meshes = [_lathe(GLASS, _glass()), _lathe(LIQUID, _wine()), _lathe(COLLAR, _brass())]
	for mesh: ArrayMesh in _meshes:
		var part: MeshInstance3D = MeshInstance3D.new()
		part.mesh = mesh
		part.layers = 2
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
	_liquid = get_child(1) as MeshInstance3D


func paint(color: Color) -> void:
	var wine: StandardMaterial3D = _meshes[1].surface_get_material(0).duplicate()
	wine.albedo_color = color
	wine.emission = color
	_liquid.material_override = wine


func fill(share: float) -> void:
	_liquid.visible = share > 0.03
	_liquid.scale = Vector3(1.0, maxf(share, 0.05), 1.0)
	# It gathers in the neck while he drinks.
	_liquid.position.y = 0.03 * (1.0 - maxf(share, 0.05))


static func _lathe(shape: Array[Vector2], material: Material) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point: Vector2 in shape:
		for i: int in RINGS + 1:
			var around: float = TAU * i / RINGS
			tool.set_uv(Vector2(float(i) / RINGS, point.y))
			tool.add_vertex(Vector3(cos(around) * point.x, point.y, sin(around) * point.x))
	for row: int in shape.size() - 1:
		for i: int in RINGS:
			var a: int = row * (RINGS + 1) + i
			var b: int = a + RINGS + 1
			for index: int in [a, a + 1, b, a + 1, b + 1, b]:
				tool.add_index(index)
	tool.generate_normals()
	tool.set_material(material)
	return tool.commit()


static func _glass() -> StandardMaterial3D:
	var glass: StandardMaterial3D = StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.80, 0.72, 0.13)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.08
	glass.metallic_specular = 0.6
	glass.rim_enabled = true
	glass.rim = 0.35
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	return glass


static func _wine() -> StandardMaterial3D:
	var wine: StandardMaterial3D = StandardMaterial3D.new()
	wine.albedo_color = RED
	wine.roughness = 0.25
	wine.emission_enabled = true
	wine.emission = RED
	wine.emission_energy_multiplier = 0.16
	wine.cull_mode = BaseMaterial3D.CULL_DISABLED
	return wine


static func _brass() -> StandardMaterial3D:
	var brass: StandardMaterial3D = StandardMaterial3D.new()
	brass.albedo_color = Color(0.62, 0.43, 0.18)
	brass.metallic = 0.85
	brass.roughness = 0.4
	brass.cull_mode = BaseMaterial3D.CULL_DISABLED
	return brass
