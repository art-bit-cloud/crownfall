shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Dust and ice around the last planet.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(0.95, 0.66, 0.42);
uniform float there = 1.0;

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at);
	float band = texture(noise, vec2(0.13, far * 1.7)).r;
	float grain = texture(noise, at * 1.3).r;
	float place = smoothstep(0.55, 0.60, far) * (1.0 - smoothstep(0.95, 1.0, far));
	float gap = smoothstep(0.012, 0.030, abs(far - 0.79));
	ALBEDO = tint * (0.45 + band * 0.9);
	ALPHA = clamp(place * gap * smoothstep(0.25, 0.60, band * 0.75 + grain * 0.3) * there, 0.0, 0.92);
}
