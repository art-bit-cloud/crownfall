shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// A pool of wax on the floor. hot: slows. set: the rim closes to the middle and says that it will harden. hard: a dull crust that breaks.

uniform float share : hint_range(0.0, 1.0) = 0.0;
uniform float set : hint_range(0.0, 1.0) = 0.0;
uniform float hard : hint_range(0.0, 1.0) = 0.0;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;
varying vec3 where;

// without a sine: its rounding made steps between the cells, and they shone as dark squares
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
float height(vec2 p) {
	float flow = TIME * 0.35 * (1.0 - hard);
	return noise(p * 1.6 + flow) * 0.65 + noise(p * 4.2 - flow * 1.4) * 0.35;
}

void vertex() {
	// from its own middle: far from the middle of the world the noise breaks into squares
	where = VERTEX + vec3(seed * 3.0, 0.0, seed * 5.0);
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at);
	float turn = atan(at.y, at.x);
	float edge = share * (0.90 + 0.07 * sin(turn * 3.0 + seed) + 0.05 * sin(turn * 7.0 + seed * 2.0));
	float inside = 1.0 - smoothstep(edge - 0.045, edge, far);
	vec2 p = where.xz;
	float h = height(p);
	float dx = height(p + vec2(0.05, 0.0)) - h;
	float dy = height(p + vec2(0.0, 0.05)) - h;
	// The thick lip of the edge.
	float lip = smoothstep(edge - 0.20, edge - 0.03, far);
	vec3 slope = vec3(-dx * 3.0, 1.0, -dy * 3.0) + vec3(at.x, 0.0, at.y) * lip * 1.1;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(slope), 0.0)).xyz);
	vec3 hot = vec3(0.27, 0.155, 0.065);
	vec3 pale = vec3(0.30, 0.25, 0.18);
	float closing = set * smoothstep(1.0 - set - 0.12, 1.0 - set, far / max(edge, 0.01));
	float is_hard = max(hard, closing);
	float crack = smoothstep(0.035, 0.0, abs(noise(p * 1.3 + noise(p * 5.0) * 0.35 + seed) - 0.5)) * hard;
	ALBEDO = mix(hot, pale, is_hard) * (0.75 + 0.45 * h) * (1.0 - 0.75 * crack);
	ROUGHNESS = mix(0.14, 0.8, is_hard);
	SPECULAR = 0.55;
	float line = set * (1.0 - hard) * smoothstep(0.05, 0.0, abs(far / max(edge, 0.01) - (1.0 - set)));
	EMISSION = hot * (1.0 - is_hard) * (0.05 + 0.30 * h * h) + vec3(1.0, 0.62, 0.22) * line * 1.6;
	ALPHA = inside * strength;
}
