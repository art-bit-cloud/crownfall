shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Always looks to the eye: the fire around a black sun, or with dark at zero the light around a star.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 hot = vec3(1.0, 0.20, 0.10);
uniform vec3 deep = vec3(0.26, 0.05, 0.50);
/// How black the middle is, and its size.
uniform float dark = 1.0;
uniform float inner = 0.42;
uniform float there = 1.0;
uniform float power = 1.0;

void vertex() {
	mat4 eye = mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * eye;
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at);
	float turn = atan(at.y, at.x) / TAU;
	float rays = texture(noise, vec2(turn * 3.0, TIME * 0.10)).r * 0.6 + texture(noise, vec2(turn * 7.0 + 0.3, far * 0.25 - TIME * 0.35)).r * 0.6;
	float out_of = max(far - inner, 0.0) / (1.0 - inner);
	float fade = 1.0 - smoothstep(0.55, 1.0, far);
	float fire = exp(-out_of * mix(9.0, 2.6, clamp(rays, 0.0, 1.0))) * fade * smoothstep(inner - 0.05, inner, far + (1.0 - dark));
	float solid = (1.0 - smoothstep(inner - 0.02, inner + 0.01, far)) * dark;
	float line = 1.0 - smoothstep(0.0, 0.045, abs(far - inner));
	ALBEDO = (mix(deep, hot, clamp(fire * 1.5, 0.0, 1.0)) * fire * 1.25 + hot * line * dark * 1.1) * there * power;
	ALPHA = clamp(solid + fire * 0.18, 0.0, 1.0) * there;
}
