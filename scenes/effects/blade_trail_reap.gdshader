shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Behind the great scythe: smoke that darkens, with the light only where the edge went.
// UV.x: age, from new to gone. UV.y: from the shaft to the belly of the blade.

uniform vec3 tint = vec3(0.5, 0.18, 1.0);
uniform float power = 1.6;
uniform sampler2D noise : repeat_enable, filter_linear;

void fragment() {
	float left = 1.0 - UV.x;
	float grain = texture(noise, vec2(UV.x * 1.1, UV.y * 0.8)).r;
	float body = smoothstep(0.05, 0.6, UV.y) * smoothstep(0.0, 0.08, 1.0 - UV.y) * smoothstep(UV.x * 0.9, UV.x * 0.9 + 0.25, grain + left * 0.35);
	float edge = smoothstep(0.86, 0.985, UV.y) * smoothstep(0.0, 0.015, 1.0 - UV.y);
	vec3 hot = mix(tint, vec3(1.0, 0.84, 0.98), 0.65 * left);
	ALBEDO = (hot * edge * 1.7 + tint * body * smoothstep(0.45, 0.85, grain) * 0.8) * left * COLOR.a * power;
	ALPHA = clamp(body * 0.62 * left * COLOR.a, 0.0, 0.8);
}
