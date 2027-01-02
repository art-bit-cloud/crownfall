class_name BoltShot
extends EmberShot
## The bolt of the Besteira. It flies straight and fast, and stays stuck for a while in what stops it.

const LENGTH: float = 0.62
const STUCK_SECONDS: float = 3.0

static var _wood: StandardMaterial3D
static var _iron: StandardMaterial3D
static var _air: StandardMaterial3D

var _streak: MeshInstance3D
var _got_somebody: bool = false


func _dress() -> void:
	_burns = false
	if _wood == null:
		_wood = _paint(Color(0.24, 0.17, 0.10), 0.0)
		_iron = _paint(Color(0.55, 0.55, 0.57), 0.9)
		_air = _paint(Color(0.85, 0.88, 0.95, 0.16), 0.0)
		_air.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_air.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_air.cull_mode = BaseMaterial3D.CULL_DISABLED
	look_at_from_position(position, position + _direction)
	_rod(_wood, 0.013, 0.013, LENGTH, 0.0)
	_rod(_iron, 0.0, 0.026, 0.11, -LENGTH * 0.5 - 0.05)
	for turn: int in 2:
		var vane: BoxMesh = BoxMesh.new()
		vane.size = Vector3(0.10, 0.004, 0.14)
		vane.material = _wood
		var leaf: MeshInstance3D = MeshInstance3D.new()
		leaf.mesh = vane
		leaf.position.z = LENGTH * 0.5 - 0.08
		leaf.rotation.z = PI * 0.5 * turn
		add_child(leaf)
	_streak = _rod(_air, 0.022, 0.0, 1.5, LENGTH * 0.5 + 0.75)
	_streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _paint(color: Color, metal: float) -> StandardMaterial3D:
	var made: StandardMaterial3D = StandardMaterial3D.new()
	made.albedo_color = color
	made.metallic = metal
	made.roughness = 0.5
	return made


## Lying on the way of the flight; the top is ahead.
func _rod(material: Material, top: float, bottom: float, length: float, at: float) -> MeshInstance3D:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = length
	mesh.radial_segments = 6
	mesh.rings = 1
	mesh.material = material
	var rod: MeshInstance3D = MeshInstance3D.new()
	rod.mesh = mesh
	rod.rotation.x = -PI * 0.5
	rod.position.z = at
	add_child(rod)
	return rod


func _reached(_foe: Node3D) -> void:
	_got_somebody = true


func _burst() -> void:
	set_physics_process(false)
	remove_from_group(&"shots")
	_streak.hide()
	if _got_somebody or _flown > _attack.reach:
		queue_free()
		return
	_effects.dust(global_position, -_direction, 4)
	_effects.play_at(&"hit_armor", global_position, 1.5)
	get_tree().create_timer(STUCK_SECONDS).timeout.connect(queue_free)
