class_name Passage
extends Node3D
## The gate of the square, smaller, wherever a way opens. The veil and the light take the color of the place that it leads to.

const SIZE: float = 0.5
const VIOLET: Color = Color(0.50, 0.36, 1.0)
const REACH: float = 4.2

var light: OmniLight3D = OmniLight3D.new()


func _init(color: Color = VIOLET) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var gate: MeshInstance3D = MeshInstance3D.new()
	gate.mesh = load("res://assets/map/lobby/portal.res")
	gate.position.y = -0.15
	gate.scale = Vector3.ONE * SIZE
	add_child(gate)
	var veil: MeshInstance3D = MeshInstance3D.new()
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2(6.6, 6.6)
	var glow: ShaderMaterial = ShaderMaterial.new()
	glow.shader = load("res://scenes/areas/shaders/portal.gdshader")
	sheet.material = glow
	veil.mesh = sheet
	veil.position.y = 4.75
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gate.add_child(veil)
	light.light_color = color
	light.light_energy = 3.0
	light.omni_range = 8.0
	light.position = Vector3(0.0, 2.25, 1.6)
	add_child(light)
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(9.2, 8.0, 3.6) * SIZE
	shape.shape = box
	shape.position.y = 4.0 * SIZE
	body.add_child(shape)
	if color != VIOLET:
		glow.set_shader_parameter(&"deep", Color.from_hsv(color.h, 0.85, 0.30))
		glow.set_shader_parameter(&"bright", color.lerp(Color.WHITE, 0.15))
