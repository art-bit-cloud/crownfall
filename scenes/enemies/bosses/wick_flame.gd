class_name WickFlame
extends MeshInstance3D
## The flame of a candle. It goes out with a thread of smoke and may be lit again.

const PAINT: String = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float seed = 0.0;
uniform float life = 1.0;
uniform float power = 1.15;
void vertex() {
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	float size = length(MODEL_MATRIX[1].xyz);
	float sway = (sin(TIME * 7.0 + seed) + sin(TIME * 12.7 + seed * 3.0)) * 0.10 * UV.y;
	vec3 at = MODEL_MATRIX[3].xyz + (side * (VERTEX.x + sway * (1.0 - UV.y) * 0.4) + vec3(0.0, VERTEX.y, 0.0)) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}
void fragment() {
	float up = 1.0 - UV.y;
	float lick = sin(TIME * 9.0 + seed + up * 5.0) * 0.05 * up;
	float wide = 0.30 * sqrt(max(up * 1.25, 0.0)) * pow(max(1.0 - up, 0.0), 0.8) * 1.75;
	float body = 1.0 - smoothstep(wide * 0.45, wide, abs(UV.x - 0.5 + lick));
	float core = 1.0 - smoothstep(0.0, wide * 0.7, abs(UV.x - 0.5 + lick));
	float beat = 0.88 + 0.12 * sin(TIME * 15.0 + seed * 5.0);
	ALBEDO = mix(vec3(1.0, 0.30, 0.05), vec3(1.0, 0.80, 0.42), core) * power * beat * life;
	ALPHA = body * life;
}
"""

static var _shader: Shader
static var _puff: QuadMesh
var is_lit: bool = true

var _paint: ShaderMaterial = ShaderMaterial.new()


func _init(size: float = 0.2) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = PAINT
	_paint.shader = _shader
	_paint.set_shader_parameter(&"seed", randf() * 50.0)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(size * 0.75, size)
	quad.center_offset = Vector3(0.0, size * 0.46, 0.0)
	mesh = quad
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 1.0


func light(on: bool) -> void:
	if on == is_lit:
		return
	is_lit = on
	show()
	var tween: Tween = create_tween()
	tween.tween_method(func(value: float) -> void: _paint.set_shader_parameter(&"life", value), 0.0 if on else 1.0, 1.0 if on else 0.0, 0.25)
	if not on:
		tween.tween_callback(hide)
		var smoke: CPUParticles3D = Vfx.smoke(5, 1.2, 0.16, Color(0.5, 0.48, 0.46, 0.3))
		# A thread that goes up, never a cloud over the face.
		if _puff == null:
			_puff = smoke.mesh.duplicate()
			var paint: StandardMaterial3D = _puff.material.duplicate()
			paint.billboard_keep_scale = true
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_puff.material = paint
		smoke.mesh = _puff
		smoke.emission_sphere_radius = 0.01
		smoke.direction = Vector3.UP
		smoke.spread = 8.0
		smoke.explosiveness = 0.0
		smoke.initial_velocity_min = 0.25
		smoke.initial_velocity_max = 0.45
		smoke.one_shot = true
		smoke.local_coords = false
		add_sibling(smoke)
		smoke.global_position = global_position
		smoke.emitting = true
		smoke.finished.connect(smoke.queue_free)
