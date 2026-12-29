shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// The broken crown over an enemy. The white goes down with the time that is left.

uniform sampler2D crown : filter_linear_mipmap, repeat_disable;
uniform float part = 1.0;
uniform float pulse = 0.0;
uniform float seen = 1.0;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	float shape = texture(crown, UV).a;
	float around = max(textureLod(crown, UV, 2.6).a, textureLod(crown, UV + vec2(0.0, -0.02), 2.0).a);
	// The crown itself goes from 0.10 to 0.90 of the picture.
	float level = 1.0 - (0.10 + part * 0.80);
	float full = smoothstep(level - 0.012, level + 0.012, UV.y);
	vec3 white = mix(vec3(0.20, 0.22, 0.26), vec3(1.25, 1.30, 1.38), full);
	ALBEDO = mix(vec3(0.0), white * (1.0 + pulse * 1.3), shape);
	ALPHA = clamp(max(shape, smoothstep(0.02, 0.45, around) * 0.72), 0.0, 1.0) * seen;
}
