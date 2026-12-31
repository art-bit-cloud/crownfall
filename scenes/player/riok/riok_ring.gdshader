shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The light of his ring, seen from anywhere: a thin circle with fire around it, and nothing in the middle.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 hot = vec3(1.0, 0.58, 0.20);
uniform vec3 deep = vec3(0.55, 0.10, 0.03);
uniform float inner = 0.55;
uniform float power = 1.0;

void vertex() {
	mat4 eye = mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * eye;
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at);
	float turn = atan(at.y, at.x) / TAU;
	float rays = texture(noise, vec2(turn * 3.0, far * 0.3 - TIME * 0.30)).r;
	float line = exp(-pow((far - inner) / 0.028, 2.0));
	float outside = max(far - inner, 0.0) / (1.0 - inner);
	float fire = exp(-outside * mix(8.0, 2.4, rays)) * step(inner, far) + exp(-max(inner - far, 0.0) * 16.0) * step(far, inner);
	fire *= 1.0 - smoothstep(0.55, 1.0, far);
	ALBEDO = (hot * line * 1.7 + mix(deep, hot, fire * 0.6) * fire * 0.55) * power;
	ALPHA = clamp(line * 0.7, 0.0, 1.0);
}
