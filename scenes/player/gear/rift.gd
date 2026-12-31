class_name Rift
extends MeshInstance3D
## A crack that runs along the ground and follows its height. Who made it says how far it is open and how hot it is.

const SHADER: Shader = preload("res://scenes/player/gear/rift.gdshader")
const WIDE: float = 1.7
const STEP: float = 0.35

var long: float
var _paint: ShaderMaterial = ShaderMaterial.new()


static func make(effects: Effects, from: Vector3, way: Vector3, p_long: float, tint: Color, fill: float = 1.0) -> Rift:
	var rift: Rift = Rift.new()
	rift.long = p_long
	var side: Vector3 = way.cross(Vector3.UP).normalized() * WIDE * 0.5
	var drawn: SurfaceTool = SurfaceTool.new()
	drawn.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var steps: int = maxi(ceili(p_long / STEP), 2)
	for i: int in steps + 1:
		var along: float = p_long * i / steps
		for edge: int in 2:
			var place: Vector3 = effects.ground(from + way * along + side * (edge * 2.0 - 1.0)) + Vector3.UP * 0.05
			drawn.set_uv(Vector2(edge, along))
			drawn.add_vertex(place - from)
	rift.mesh = drawn.commit()
	rift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rift.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	rift._paint.shader = SHADER
	# The warnings of the ground are drawn over it.
	rift._paint.render_priority = -1
	rift._paint.set_shader_parameter(&"noise", Vfx.NOISE)
	rift._paint.set_shader_parameter(&"tint", Vector3(tint.r, tint.g, tint.b))
	rift._paint.set_shader_parameter(&"seed", randf() * 7.0)
	rift._paint.set_shader_parameter(&"fill", fill)
	rift._paint.set_shader_parameter(&"wide", WIDE)
	rift._paint.set_shader_parameter(&"power", Settings.effects_power)
	rift.material_override = rift._paint
	effects.add_child(rift)
	rift.global_position = from
	return rift


func write(reach: float, heat: float, fade: float) -> void:
	_paint.set_shader_parameter(&"reach", reach)
	_paint.set_shader_parameter(&"heat", heat)
	_paint.set_shader_parameter(&"fade", fade)
