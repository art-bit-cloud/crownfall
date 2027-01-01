shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Gold heart and blue edge around a closed hand, always turned to the eye. Flames of noise climb from it.

uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform float power = 0.0;
uniform float own = 0.0;
uniform vec3 gold : source_color = vec3(1.0, 0.66, 0.24);
uniform vec3 blue : source_color = vec3(0.22, 0.48, 1.0);

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	q.y = -q.y;
	float n = texture(noise_map, vec2(q.x * 0.35 + own, q.y * 0.30 - TIME * 1.1)).r;
	float m = texture(noise_map, vec2(q.x * 0.8 - own, q.y * 0.55 - TIME * 1.9)).r;
	vec2 bent = q + vec2((n - 0.5) * 0.7 * smoothstep(-0.2, 0.8, q.y), 0.0);
	bent.y = bent.y > 0.0 ? bent.y * 0.72 : bent.y * 1.5;
	float far = length(bent) + (m - 0.5) * 0.45 * smoothstep(-0.3, 0.6, q.y);
	float heart = smoothstep(0.30, 0.0, far);
	float skin = smoothstep(0.62, 0.30, far) * (1.0 - heart);
	float square = 1.0 - smoothstep(0.75, 1.0, max(abs(q.x), abs(q.y)));
	ALBEDO = (vec3(1.0, 0.93, 0.80) * heart * heart * 1.6 + gold * heart * 1.9 + blue * skin * 1.15) * power * square;
}
