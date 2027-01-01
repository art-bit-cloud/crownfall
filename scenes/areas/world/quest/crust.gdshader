shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque;
// Wax over a body. share: how much of it is left; it melts from the head to the feet, with a hot lip where it ends.

uniform float share : hint_range(0.0, 1.0) = 1.0;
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
	VERTEX += NORMAL * 0.022;
}

void fragment() {
	float around = atan(at.z, at.x) * 3.0;
	float runs = noise(vec2(around * 2.0, at.y * 3.0)) * 0.6 + noise(vec2(around * 6.0, at.y * 5.0)) * 0.4;
	float edge = share * 1.35 - at.y - (runs - 0.5) * 0.35 - 0.02;
	if (edge < 0.0) {
		discard;
	}
	float lip = 1.0 - smoothstep(0.0, 0.10, edge);
	ALBEDO = mix(vec3(0.62, 0.45, 0.27), vec3(0.80, 0.66, 0.46), runs);
	ROUGHNESS = 0.38;
	SPECULAR = 0.6;
	EMISSION = vec3(1.0, 0.36, 0.07) * lip * 1.6 * step(share, 0.999);
	ALPHA = 0.97;
}
