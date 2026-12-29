shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Thick poison that falls from the mouth: whole at the start, broken in threads and drops at the end.

uniform float head = 0.0;
uniform float tail = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float liquid(vec2 uv) {
	float run = uv.y * 5.0 - TIME * 8.0;
	return noise(vec2(uv.x * 13.0, run)) * 0.62 + noise(vec2(uv.x * 31.0 + 4.0, run * 2.6)) * 0.38;
}

void fragment() {
	float edge = 1.0 - abs(UV.x - 0.5) * 2.0;
	float body = liquid(UV);
	float need = mix(0.02, 0.60, smoothstep(0.0, 0.75, UV.y)) + (1.0 - smoothstep(0.0, 0.35, edge)) * 0.30;
	if (body < need || UV.y > head || UV.y < tail) {
		discard;
	}
	float thick = smoothstep(need, need + 0.22, body);
	vec2 slope = vec2(liquid(UV + vec2(0.012, 0.0)) - body, liquid(UV + vec2(0.0, 0.03)) - body);
	NORMAL = normalize((FRONT_FACING ? NORMAL : -NORMAL) + vec3(slope * -2.4, 0.0));
	ALBEDO = mix(vec3(0.16, 0.26, 0.03), vec3(0.045, 0.085, 0.012), thick);
	EMISSION = vec3(0.24, 0.55, 0.05) * (1.0 - thick) * 0.55;
	ROUGHNESS = 0.14;
	SPECULAR = 0.7;
}
