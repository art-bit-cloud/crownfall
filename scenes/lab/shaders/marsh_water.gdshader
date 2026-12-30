shader_type spatial;
// Black still water, that shows the sky at a low angle, with carpets of duckweed that open in channels.
render_mode depth_draw_always, cull_back;
#include "marsh.gdshaderinc"
uniform sampler2D depth_map : hint_depth_texture, filter_nearest;
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = place.xz;
	float away = length(VERTEX);
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_map, SCREEN_UV).r, 1.0);
	float deep = max(VERTEX.z - behind.z / behind.w, 0.0) * abs(dot(normalize(VIEW), normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz)));

	// the ripples die with the distance: far away the water is a mirror and does not flicker
	float calm = 1.0 - smoothstep(12.0, 75.0, away);
	vec2 a = p * 0.85 + vec2(TIME * 0.10, TIME * 0.06);
	vec2 b = p * 1.9 + vec2(-TIME * 0.09, TIME * 0.12) + 31.0;
	const float e = 0.12;
	float here = marsh_noise(a) + marsh_noise(b) * 0.5;
	vec2 slope = vec2(marsh_noise(a + vec2(e, 0.0)) + marsh_noise(b + vec2(e, 0.0)) * 0.5 - here, marsh_noise(a + vec2(0.0, e)) + marsh_noise(b + vec2(0.0, e)) * 0.5 - here);
	vec3 normal = normalize(vec3(-slope.x * 0.42 * calm, 1.0, -slope.y * 0.42 * calm));

	// duckweed: broad carpets with torn edges, made of small dots near the eye
	float carpet = marsh_cloud(p * 0.060 + vec2(TIME * 0.0012, 4.0)) + (marsh_cloud(p * 0.42) - 0.5) * 0.24;
	float dots = marsh_noise(p * 9.0) * 0.6 + marsh_noise(p * 21.0) * 0.4;
	float edge = mix(0.5, dots, 1.0 - smoothstep(10.0, 42.0, away));
	float weed = smoothstep(0.615, 0.640, carpet + (edge - 0.5) * 0.15);
	vec3 leaf = mix(vec3(0.014, 0.026, 0.010), vec3(0.046, 0.066, 0.022), clamp(marsh_cloud(p * 0.7) * 0.7 + (edge - 0.5) * 0.8 + 0.1, 0.0, 1.0));

	NORMAL = normalize((VIEW_MATRIX * vec4(mix(normal, vec3(0.0, 1.0, 0.0), weed), 0.0)).xyz);
	float graze = pow(1.0 - clamp(dot(normalize(VIEW), NORMAL), 0.0, 1.0), 4.0);
	ALBEDO = mix(mix(vec3(0.030, 0.030, 0.014), vec3(0.006, 0.011, 0.008), smoothstep(0.0, 0.8, deep)), leaf, weed);
	ROUGHNESS = mix(0.05 + 0.10 * (1.0 - calm), 0.80, weed);
	SPECULAR = mix(0.5, 0.15, weed);
	// light line where the water touches the mud
	float line = smoothstep(0.10, 0.02, deep + (marsh_noise(p * 2.4 + TIME * 0.2) - 0.5) * 0.06) * (1.0 - weed);
	ALBEDO += vec3(0.05, 0.06, 0.035) * line;
	ALPHA = clamp(max(smoothstep(0.0, 0.45, deep) * 0.96 + graze, weed * smoothstep(0.0, 0.05, deep)), 0.0, 1.0);
}
