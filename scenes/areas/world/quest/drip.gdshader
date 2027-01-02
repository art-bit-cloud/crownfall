shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque;
// Wax poured over the head of a body: it covers the shoulders and runs down in threads. tall: the height of the body, in its own meters.

uniform float tall = 2.5;
uniform float low : hint_range(0.0, 1.0) = 0.66;
varying vec3 at;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	at = VERTEX;
	VERTEX += NORMAL * 0.012;
}

void fragment() {
	// each thread has its own length
	float runs = noise(vec2(at.x * 11.0, at.z * 11.0)) * 0.65 + noise(vec2(at.x * 27.0, at.z * 27.0)) * 0.35;
	float edge = at.y / tall - low - (runs - 0.5) * 0.62;
	if (edge < 0.0) {
		discard;
	}
	float lip = 1.0 - smoothstep(0.0, 0.05, edge);
	ALBEDO = mix(vec3(0.30, 0.19, 0.10), vec3(0.50, 0.36, 0.21), runs) * (1.0 - lip * 0.35);
	ROUGHNESS = 0.34;
	SPECULAR = 0.55;
	EMISSION = vec3(1.0, 0.34, 0.06) * lip * 0.35;
	ALPHA = 0.95;
}
