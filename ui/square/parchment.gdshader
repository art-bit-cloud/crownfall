shader_type canvas_item;
// A sheet of old paper: worn edges, stains, folds and a darker border. seed makes each one different.

uniform vec2 room = vec2(420.0, 600.0);
uniform float seed = 0.0;
uniform float light : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float cloud(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.1 + 7.0) * 0.27 + noise(p * 4.3 + 3.0) * 0.15 + noise(p * 8.7) * 0.08;
}

void fragment() {
	vec2 at = UV * room;
	vec2 far = min(at, room - at);
	float torn = (cloud(at * 0.045 + seed * 31.0) - 0.5) * 16.0 + (noise(at * 0.35 + seed) - 0.5) * 3.0;
	float edge = min(far.x, far.y) - 10.0 + torn;
	float sheet = smoothstep(0.0, 1.5, edge);
	float stain = cloud(at * 0.011 + seed * 13.0);
	float grain = noise(at * vec2(0.9, 0.35)) * 0.5 + noise(at * 1.3) * 0.5;
	vec3 paper = mix(vec3(0.46, 0.36, 0.235), vec3(0.70, 0.585, 0.415), smoothstep(0.25, 0.75, stain));
	paper *= 0.91 + 0.14 * grain;
	// burnt towards the edge
	paper *= mix(0.34, 1.0, smoothstep(0.0, 46.0, edge + (stain - 0.5) * 30.0));
	// two folds, light on one side and dark on the other
	float fold = at.y - room.y * 0.5 + (noise(vec2(at.x * 0.03, seed)) - 0.5) * 5.0;
	paper *= 1.0 - 0.17 * exp(-fold * fold * 0.12) + 0.10 * exp(-(fold - 4.0) * (fold - 4.0) * 0.10);
	paper *= 1.0 + 0.20 * light;
	// the shadow on the wall is seen where the sheet ends
	float shadow = smoothstep(-10.0, 6.0, edge) * 0.55;
	COLOR = mix(vec4(0.0, 0.0, 0.0, shadow), vec4(paper, 1.0), sheet) * COLOR.a;
	COLOR.a = max(sheet, shadow);
}
