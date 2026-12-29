class_name BreachBurst
extends MeshInstance3D
## A breach that is closed: the crack tears open, the glass flies and a short light. With two heroes it is bigger, and a line of light
## comes from each of them.

const SECONDS: float = 0.34

var _paint: ShaderMaterial = ShaderMaterial.new()
var _age: float = 0.0
var _seconds: float = SECONDS
var _is_line: bool = false


static func show_at(effects: Effects, middle: Vector3, height: float, body_radius: float, is_duo: bool) -> void:
	var size: float = 1.5 if is_duo else 1.0
	for turn: int in 2 if is_duo else 1:
		var tear: BreachBurst = BreachBurst.new()
		tear.mesh = QuadMesh.new()
		tear.scale = Vector3(1.25 * height * size, 1.15 * height * size * (0.8 if turn == 1 else 1.0), 1.0)
		tear._seconds = SECONDS * (1.25 if is_duo else 1.0)
		tear._paint.shader = BreachMark.FISSURE_SHADER
		tear._paint.set_shader_parameter(&"seed", randf())
		tear._paint.set_shader_parameter(&"ahead", body_radius + 0.3)
		tear.material_override = tear._paint
		tear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tear.extra_cull_margin = 2.0
		effects.add_child(tear)
		tear.global_position = middle
	var glass: ShardBurst = ShardBurst.new(ShardBurst.splinters(Settings.amount(95 if is_duo else 42), Vector3(0.35, height * 0.34, 0.35), 0.34 * size), Vector3.ZERO,
			0.95 if is_duo else 0.7, 8.5 if is_duo else 5.5, 9.0, BreachMark.LIGHT, false)
	effects.add_child(glass)
	glass.global_position = middle
	effects.lamp(middle + Vector3.UP * 0.5, BreachMark.LIGHT, 5.0 if is_duo else 2.8, 9.0 if is_duo else 5.0, 0.3 if is_duo else 0.2)
	effects.play_at(&"breach_duo" if is_duo else &"breach_close", middle)
	effects.shake(0.16 if is_duo else 0.06)


static func link(effects: Effects, from: Vector3, to: Vector3) -> void:
	var line: BreachBurst = BreachBurst.new()
	line._is_line = true
	line._seconds = 0.26
	var eye: Camera3D = effects.get_viewport().get_camera_3d()
	var side: Vector3 = (to - from).cross((eye.global_position if eye != null else Vector3.UP * 9.0) - from).normalized()
	var drawn: ImmediateMesh = ImmediateMesh.new()
	drawn.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in 9:
		var t: float = i / 8.0
		var at: Vector3 = from.lerp(to, t) + Vector3.UP * (randf_range(-0.07, 0.07) if i > 0 and i < 8 else 0.0)
		var wide: float = lerpf(0.015, 0.07, t)
		for edge: float in [-1.0, 1.0]:
			drawn.surface_add_vertex(at + side * wide * edge)
	drawn.surface_end()
	line.mesh = drawn
	var light: StandardMaterial3D = StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.cull_mode = BaseMaterial3D.CULL_DISABLED
	light.disable_fog = true
	light.albedo_color = BreachMark.LIGHT * 1.6
	line.material_override = light
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effects.add_child(line)


func _process(delta: float) -> void:
	_age += delta
	var t: float = _age / _seconds
	if t >= 1.0:
		queue_free()
	elif _is_line:
		(material_override as StandardMaterial3D).albedo_color.a = 1.0 - t * t
	else:
		_paint.set_shader_parameter(&"open_part", minf(0.55 + t * 2.2, 1.0))
		_paint.set_shader_parameter(&"burst", sin(PI * sqrt(t)))
		_paint.set_shader_parameter(&"light", (1.0 - t * t) * (1.0 if _seconds > SECONDS else 0.9) * Settings.effects_power)
