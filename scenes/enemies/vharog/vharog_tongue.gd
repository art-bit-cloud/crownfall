class_name VharogTongue
extends MeshInstance3D
## Wet flesh from the mouth to whoever it caught. The rules say how far it is; this only draws it.

const RINGS: int = 14
const SIDES: int = 8

var from: Callable
## Where the point is, in the world.
var point: Vector3
## 0 inside of the mouth, 1 at the point.
var out: float = 0.0

var _drawn: ImmediateMesh = ImmediateMesh.new()
var _paint: StandardMaterial3D = StandardMaterial3D.new()


func _ready() -> void:
	mesh = _drawn
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	extra_cull_margin = 8.0
	_paint.albedo_color = Color(0.52, 0.13, 0.15)
	_paint.roughness = 0.16
	_paint.metallic_specular = 0.75
	_paint.rim_enabled = true
	_paint.rim = 0.35
	hide()


func _process(_delta: float) -> void:
	visible = out > 0.02 and from.is_valid()
	if not visible:
		return
	var start: Vector3 = from.call()
	var end: Vector3 = start.lerp(point, out)
	var way: Vector3 = end - start
	var length: float = way.length()
	if length < 0.05:
		hide()
		return
	var ahead: Vector3 = way / length
	var aside: Vector3 = ahead.cross(Vector3.UP).normalized()
	var up: Vector3 = aside.cross(ahead)
	var rings: Array[PackedVector3Array] = []
	var normals: Array[PackedVector3Array] = []
	for i: int in RINGS + 1:
		var t: float = float(i) / RINGS
		var middle: Vector3 = start + way * t + up * sin(t * PI) * minf(length * 0.05, 0.22) + aside * sin(t * TAU * 1.2) * 0.05
		# flat like a tongue, thin in the middle and with a club at the point
		var wide: float = lerpf(0.15, 0.085, smoothstep(0.0, 0.5, t)) + 0.085 * smoothstep(0.80, 0.93, t)
		wide *= sqrt(maxf(1.0 - pow(maxf(t - 0.94, 0.0) / 0.06, 2.0), 0.02))
		var ring: PackedVector3Array = []
		var out_ways: PackedVector3Array = []
		for k: int in SIDES:
			var a: float = TAU * k / SIDES
			var normal: Vector3 = aside * cos(a) + up * sin(a)
			ring.append(middle + aside * cos(a) * wide + up * sin(a) * wide * 0.55)
			out_ways.append(normal)
		rings.append(ring)
		normals.append(out_ways)
	_drawn.clear_surfaces()
	_drawn.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _paint)
	for i: int in RINGS:
		for k: int in SIDES:
			var n: int = (k + 1) % SIDES
			for corner: Vector2i in [Vector2i(i, k), Vector2i(i, n), Vector2i(i + 1, k), Vector2i(i, n), Vector2i(i + 1, n), Vector2i(i + 1, k)]:
				_drawn.surface_set_normal(normals[corner.x][corner.y])
				_drawn.surface_add_vertex(rings[corner.x][corner.y])
	_drawn.surface_end()
