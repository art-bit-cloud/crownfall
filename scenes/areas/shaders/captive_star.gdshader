shader_type spatial;
// The star in the cage: a white heart, a crown of threads that turns, and a wide soft halo. Always faces the lens.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform, fog_disabled;

uniform vec3 color : source_color = vec3(0.45, 0.28, 1.0);
uniform vec3 hot : source_color = vec3(0.92, 0.88, 1.0);
uniform float power = 1.0;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	vec4 middle = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	VERTEX = middle.xyz + vec3(VERTEX.xy * length(MODEL_MATRIX[0].xyz), 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float far = length(p);
	// noise around a circle, so that no seam shows
	vec2 way = p / max(far, 0.001);
	float thread = noise(way * 5.0 + vec2(TIME * 0.21, far * 3.0 - TIME * 0.5)) * 0.6 + noise(way * 13.0 - vec2(TIME * 0.33, TIME * 0.7)) * 0.4;
	float core = exp(-far * far * 330.0) * 3.0;
	float corona = exp(-far * (10.0 + 12.0 * thread)) * 1.15;
	float halo = pow(max(1.0 - far, 0.0), 3.0) * 0.20;
	float beat = 0.92 + 0.08 * sin(TIME * 1.3) * sin(TIME * 0.77);
	ALBEDO = (hot * core + mix(color, hot, thread * 0.4) * corona + color * halo) * power * beat;
}
