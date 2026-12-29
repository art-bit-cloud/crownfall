class_name WaxArm
extends Node3D
## The hand that leaves his sleeve on a rope of wax. from and point are in the world; out goes from 0 to 1.

const HAND: PackedScene = preload("res://assets/models/bosses/wax_hand.glb")
const WAX: Shader = preload("res://scenes/enemies/bosses/wax.gdshader")

var from: Callable
var point: Vector3 = Vector3.ZERO
var out: float = 0.0
var size: float = 2.1

var _hand: Node3D = HAND.instantiate()
var _rope: MeshInstance3D = MeshInstance3D.new()


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_transform = Transform3D.IDENTITY
	var tube: CylinderMesh = CylinderMesh.new()
	tube.top_radius = 0.11
	tube.bottom_radius = 0.14
	tube.height = 1.0
	tube.rings = 48
	tube.radial_segments = 14
	tube.cap_top = false
	tube.cap_bottom = false
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = WAX
	paint.set_shader_parameter(&"is_rope", true)
	tube.material = paint
	_rope.mesh = tube
	_rope.layers = 2
	add_child(_rope)
	add_child(_hand)
	Ink.draw(_hand)
	hide()


func _process(_delta: float) -> void:
	visible = out > 0.01
	if not visible:
		return
	var start: Vector3 = from.call()
	var end: Vector3 = start.lerp(point, out)
	var way: Vector3 = end - start
	if way.length() < 0.05:
		hide()
		return
	var turned: Basis = _up_to(way.normalized())
	_hand.global_transform = Transform3D(turned.scaled(Vector3.ONE * size), end - way.normalized() * 0.55 * size * 0.6)
	var rope: Vector3 = _hand.global_position + way.normalized() * 0.1 - start
	_rope.global_transform = Transform3D(turned * Basis.from_scale(Vector3(1.0, maxf(rope.length(), 0.01), 1.0)), start + rope * 0.5)


## The Y axis of a mesh along a direction.
static func _up_to(way: Vector3) -> Basis:
	var side: Vector3 = way.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
	return Basis(side, way, side.cross(way))
