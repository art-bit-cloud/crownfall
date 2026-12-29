class_name GlintStar
extends MeshInstance3D
## A star of light on the mirror of the face, that opens and closes. It goes away by itself.

const PAINT: String = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, depth_test_disabled;
uniform float power = 0.0;
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * (0.4 + power * 0.8);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}
void fragment() {
	vec2 at = abs(UV * 2.0 - 1.0);
	float rays = 0.012 / (at.x + 0.012) * (1.0 - at.y) + 0.012 / (at.y + 0.012) * (1.0 - at.x);
	float core = 0.05 / (length(at) + 0.03);
	ALBEDO = vec3(0.78, 0.90, 1.0) * (rays + core) * power * 2.2;
	ALPHA = clamp((rays + core) * (1.0 - max(at.x, at.y)), 0.0, 1.0) * power;
}
"""

static var _shader: Shader


func _ready() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = PAINT
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * 1.9
	mesh = quad
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = _shader
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 2.0
	var tween: Tween = create_tween()
	tween.tween_method(func(value: float) -> void: paint.set_shader_parameter(&"power", sin(value * PI)), 0.0, 1.0, 0.55)
	tween.tween_callback(func() -> void: get_parent().queue_free() if get_parent() is BoneAttachment3D else queue_free())
