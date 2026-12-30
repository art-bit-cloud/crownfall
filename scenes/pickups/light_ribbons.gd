class_name LightRibbons
extends MeshInstance3D
## Strands of light that turn to the camera, all in one mesh. Whoever uses it says where each head is, every frame.

## How long the tail lasts behind the head.
const TAIL_SECONDS: float = 0.22
const MOST_POINTS: int = 24

static var _light: ShaderMaterial


class Strand:
	extends RefCounted
	var color: Color
	var width: float
	var head: float
	## 1 is full light, 0 is out.
	var power: float = 1.0
	var points: PackedVector3Array = []
	var ages: PackedFloat32Array = []


var strands: Array[Strand] = []

var _strip: ImmediateMesh = ImmediateMesh.new()


func _init() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _strip
	if _light == null:
		_light = ShaderMaterial.new()
		_light.shader = preload("res://scenes/pickups/light_ribbons.gdshader")
	material_override = _light


func add_strand(color: Color, width: float, head: float) -> Strand:
	var strand: Strand = Strand.new()
	strand.color = color
	strand.width = width
	strand.head = head
	strands.append(strand)
	return strand


## Moves the head. Without a place, only the tail goes on ending.
func move(strand: Strand, delta: float, place: Variant = null) -> void:
	for i: int in strand.ages.size():
		strand.ages[i] += delta
	if place != null:
		strand.points.insert(0, place)
		strand.ages.insert(0, 0.0)
	while not strand.ages.is_empty() and (strand.ages[-1] > TAIL_SECONDS or strand.ages.size() > MOST_POINTS):
		strand.points.remove_at(strand.points.size() - 1)
		strand.ages.remove_at(strand.ages.size() - 1)


func is_out() -> bool:
	return strands.all(func(strand: Strand) -> bool: return strand.points.is_empty())


func draw() -> void:
	_strip.clear_surfaces()
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or is_out():
		return
	_strip.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for strand: Strand in strands:
		_draw_strand(strand, camera)
	_strip.surface_end()


func _draw_strand(strand: Strand, camera: Camera3D) -> void:
	var count: int = strand.points.size()
	if count == 0:
		return
	_strip.surface_set_color(Color(strand.color, strand.power))
	_strip.surface_set_uv2(Vector2.ZERO)
	var left: PackedVector3Array = []
	var right: PackedVector3Array = []
	for i: int in count:
		var way: Vector3 = strand.points[maxi(i - 1, 0)] - strand.points[mini(i + 1, count - 1)]
		var side: Vector3 = way.cross(camera.global_position - strand.points[i]).normalized()
		side *= strand.width * 0.5 * (1.0 - 0.7 * strand.ages[i] / TAIL_SECONDS)
		left.append(strand.points[i] - side)
		right.append(strand.points[i] + side)
	for i: int in count - 1:
		var near: float = strand.ages[i] / TAIL_SECONDS
		var far: float = strand.ages[i + 1] / TAIL_SECONDS
		_corner(left[i], Vector2(0.0, near))
		_corner(right[i], Vector2(1.0, near))
		_corner(right[i + 1], Vector2(1.0, far))
		_corner(left[i], Vector2(0.0, near))
		_corner(right[i + 1], Vector2(1.0, far))
		_corner(left[i + 1], Vector2(0.0, far))
	# A head that stopped goes out with its tail.
	var size: float = strand.head * 0.5 * clampf(1.0 - strand.ages[0] / TAIL_SECONDS, 0.0, 1.0)
	var x: Vector3 = camera.global_basis.x * size
	var y: Vector3 = camera.global_basis.y * size
	var middle: Vector3 = strand.points[0]
	_strip.surface_set_uv2(Vector2.RIGHT)
	_corner(middle - x - y, Vector2(0.0, 0.0))
	_corner(middle + x - y, Vector2(1.0, 0.0))
	_corner(middle + x + y, Vector2(1.0, 1.0))
	_corner(middle - x - y, Vector2(0.0, 0.0))
	_corner(middle + x + y, Vector2(1.0, 1.0))
	_corner(middle - x + y, Vector2(0.0, 1.0))


func _corner(place: Vector3, uv: Vector2) -> void:
	_strip.surface_set_uv(uv)
	_strip.surface_add_vertex(place)
