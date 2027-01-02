shader_type spatial;
// One sheet of the fog that closes the way to the haunted wood. It rises slowly, and ends softly at its edges and on what it touches.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, diffuse_lambert_wrap;

uniform sampler2D depth_map : hint_depth_texture, filter_linear;
uniform vec3 color : source_color = vec3(0.60, 0.68, 0.70);
uniform vec3 glow : source_color = vec3(0.0);
uniform float luck = 0.0;
// 0: a wall. 1: torn in the middle, so that the way shows.
uniform float opening = 0.0;

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * vec2(4.2, 2.6) + vec2(luck, luck * 1.7);
	vec2 push = vec2(noise(p * 0.8 + TIME * 0.07), noise(p * 0.8 - TIME * 0.06 + 9.0)) * 1.3;
	float cloud = noise(p + push + vec2(0.0, TIME * 0.11)) * 0.55 + noise(p * 2.2 + push - vec2(TIME * 0.05, 0.0)) * 0.30 + noise(p * 4.9 + push) * 0.15;
	vec2 off = (UV - vec2(0.5, 0.62)) * 2.0;
	float shape = smoothstep(1.0, 0.45, abs(off.x)) * smoothstep(0.0, 0.42, UV.y) * smoothstep(1.02, 0.86, UV.y);
	float torn = smoothstep(0.16, 0.62, length(off * vec2(1.25, 0.72)) + (cloud - 0.5) * 0.75);
	float thick = mix(smoothstep(0.20, 0.55, cloud), smoothstep(0.34, 0.72, cloud) * mix(0.22, 1.0, torn), opening);
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_map, SCREEN_UV).r, 1.0);
	float gap = VERTEX.z - behind.z / behind.w;
	ALBEDO = color * mix(0.72, 1.05, cloud);
	EMISSION = color * 0.030 + glow * (1.0 - torn) * 0.22 * cloud;
	ALPHA = clamp(shape * thick, 0.0, 1.0) * smoothstep(0.0, 1.1, gap) * smoothstep(0.35, 1.6, -VERTEX.z) * 0.80;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + vec3(0.0, 0.0, 0.8));
}
