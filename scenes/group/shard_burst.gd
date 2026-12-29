class_name ShardBurst
extends MeshInstance3D
## Many pieces that fly from where they were and go away. It is one mesh: the flight is in the shader, so a big one costs as little as a small one.

const SHADER: Shader = preload("res://scenes/group/shards.gdshader")

var _seconds: float
var _age: float = 0.0
var _paint: ShaderMaterial = ShaderMaterial.new()


## corners: three for each piece, in the space of this node.
func _init(corners: PackedVector3Array, middle: Vector3, seconds: float, speed: float, fall: float, tint: Color, is_shadow: bool) -> void:
	_seconds = seconds
	var normals: PackedVector3Array = []
	var uvs: PackedVector2Array = []
	var own: PackedFloat32Array = []
	for i: int in corners.size() / 3:
		var a: Vector3 = corners[i * 3]
		var b: Vector3 = corners[i * 3 + 1]
		var c: Vector3 = corners[i * 3 + 2]
		var home: Vector3 = (a + b + c) / 3.0
		var normal: Vector3 = (b - a).cross(c - a).normalized()
		var number: float = randf()
		for corner: int in 3:
			normals.append(normal)
			uvs.append([Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN][corner])
			own.append_array([home.x, home.y, home.z, number])
	var parts: Array = []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = corners
	parts[Mesh.ARRAY_NORMAL] = normals
	parts[Mesh.ARRAY_TEX_UV] = uvs
	parts[Mesh.ARRAY_CUSTOM0] = own
	var pieces: ArrayMesh = ArrayMesh.new()
	pieces.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh = pieces
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = speed
	_paint.shader = SHADER
	# The warnings of the ground are drawn over it.
	_paint.render_priority = -1
	_paint.set_shader_parameter(&"middle", middle)
	_paint.set_shader_parameter(&"seconds", seconds)
	_paint.set_shader_parameter(&"speed", speed)
	_paint.set_shader_parameter(&"fall", fall)
	_paint.set_shader_parameter(&"tint", Vector3(tint.r, tint.g, tint.b))
	_paint.set_shader_parameter(&"shadow", 1.0 if is_shadow else 0.0)
	_paint.set_shader_parameter(&"power", Settings.effects_power)
	material_override = _paint


func _process(delta: float) -> void:
	_age += delta
	_paint.set_shader_parameter(&"age", _age)
	if _age >= _seconds:
		queue_free()


## Long splinters of glass around a point, with the points outwards.
static func splinters(amount: int, room: Vector3, length: float) -> PackedVector3Array:
	var corners: PackedVector3Array = []
	for i: int in amount:
		var way: Vector3 = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
		var home: Vector3 = way * room * randf_range(0.2, 1.0)
		var side: Vector3 = way.cross(Vector3(randf(), 1.0, randf())).normalized()
		var size: float = length * randf_range(0.35, 1.0)
		corners.append_array([home + way * size, home - way * size * 0.35 + side * size * 0.24, home - way * size * 0.2 - side * size * 0.2])
	return corners
