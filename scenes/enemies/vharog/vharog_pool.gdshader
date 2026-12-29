shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// Poison on the floor. The edge that is drawn is the edge that hurts.

uniform float share : hint_range(0.0, 1.0) = 1.0;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float pulse = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

varying vec3 where;

void vertex() {
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float far = length(UV - 0.5) * 2.0 / max(share, 0.01);
	vec2 drift = vec2(noise(where.xz * 2.3 + TIME * 0.15), noise(where.zx * 2.3 - TIME * 0.12));
	float slow = noise(where.xz * 1.7 + drift * 1.8);
	vec2 cell = floor(where.xz * 4.0);
	float born = fract(hash(cell) + TIME * (0.35 + 0.3 * hash(cell + 7.0)));
	float fine = length(fract(where.xz * 4.0) - 0.3 - 0.4 * vec2(hash(cell + 3.0), hash(cell + 5.0)));
	float body = 1.0 - smoothstep(0.95, 1.0, far);
	float rim = smoothstep(0.86, 0.95, far) * body;
	float size = born * 0.26;
	float bubble = smoothstep(size, size - 0.03, fine) * smoothstep(size - 0.11, size - 0.03, fine) * step(0.45, hash(cell + 11.0)) * (1.0 - born);
	ALBEDO = mix(vec3(0.012, 0.028, 0.004), vec3(0.05, 0.10, 0.012), slow);
	ROUGHNESS = 0.42;
	SPECULAR = 0.18;
	EMISSION = vec3(0.30, 0.80, 0.07) * (rim * 0.75 + bubble * 0.7 + slow * slow * 0.10 + pulse * 0.22) * strength;
	ALPHA = body * strength * 0.88;
}
