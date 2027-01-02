class_name FogGate
extends Node3D
## A bank of fog between two dead trees: the way to the haunted wood, and back. Closed, it is thick, and whoever comes near hears why;
## open, it is torn, and a lamp of the circus burns behind it. No stone: it has to look like something that came by itself.

const REACH: float = 4.2
const VEIL: Shader = preload("res://scenes/areas/haunt/fog_gate.gdshader")
const TREE: Mesh = preload("res://assets/map/world/tree_dead.res")
const LAMP: PackedScene = preload("res://assets/models/circus/lamp.glb")
const GLOW: Color = Color(1.0, 0.45, 0.20)

var is_open: bool = false
var _veils: Array[ShaderMaterial] = []
var _light: OmniLight3D = OmniLight3D.new()


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for side: float in [-1.0, 1.0]:
		var tree: MeshInstance3D = MeshInstance3D.new()
		tree.mesh = TREE
		tree.position = Vector3(side * 4.1, -0.35, 0.0)
		# they bend to one another over the way
		tree.rotation = Vector3(0.0, 0.9 * side, side * 0.20)
		tree.scale = Vector3.ONE * 0.85
		add_child(tree)
		var body: StaticBody3D = StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = Vector3(side * 4.1, 2.0, 0.0)
		var touch: CollisionShape3D = CollisionShape3D.new()
		var pole: CylinderShape3D = CylinderShape3D.new()
		pole.radius = 0.3
		pole.height = 5.0
		touch.shape = pole
		body.add_child(touch)
		add_child(body)
	# one sheet behind the other, each with its own clouds
	for i: int in 4:
		var sheet: QuadMesh = QuadMesh.new()
		sheet.size = Vector2(10.5 + i * 1.6, 5.6 + i * 0.7)
		var paint: ShaderMaterial = ShaderMaterial.new()
		paint.shader = VEIL
		paint.set_shader_parameter(&"luck", i * 7.3)
		var veil: MeshInstance3D = MeshInstance3D.new()
		veil.mesh = sheet
		veil.material_override = paint
		veil.position = Vector3(0.0, 2.1 + i * 0.25, 0.75 * (i - 1.5))
		veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(veil)
		_veils.append(paint)
	_light.light_color = GLOW
	_light.omni_range = 9.0
	_light.position = Vector3(0.0, 1.6, 0.0)
	_light.light_specular = 0.2
	add_child(_light)
	open(false)


func open(now: bool) -> void:
	is_open = now
	_light.light_energy = 3.2 if now else 0.0
	for paint: ShaderMaterial in _veils:
		paint.set_shader_parameter(&"opening", 1.0 if now else 0.0)
		paint.set_shader_parameter(&"glow", GLOW if now else Color.BLACK)
