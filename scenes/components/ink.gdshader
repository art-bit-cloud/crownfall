shader_type spatial;
// The line of ink around the characters: the back of the body, a little bigger, all black. It swells and thins like a brush,
// is heavier below, where the weight is, and never gets thicker than cap, so that who is far does not turn into a stain.
render_mode unshaded, cull_front, shadows_disabled, skip_vertex_transform;

// Pixels on a screen of 1080 lines. 0 is no line.
global uniform float ink_width;
uniform vec3 color : source_color = vec3(0.035, 0.03, 0.04);
uniform float cap = 0.04;
uniform float behind = 0.05;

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
	vec3 at = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 way = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	float pixel = 2.0 * max(-at.z, 0.0) / (abs(PROJECTION_MATRIX[1][1]) * 1080.0);
	float brush = mix(0.45, 1.45, smoothstep(0.25, 0.75, noise(UV * 13.0) * 0.65 + noise(UV * 41.0) * 0.35));
	brush *= mix(1.25, 0.75, way.y * 0.5 + 0.5);
	float wide = min(ink_width * pixel, cap) * brush;
	at += way * wide;
	// Pushed away along the sight, it keeps its place on the screen and stays behind thin cloth. Between two parts of the body
	// there is a line only where one is well in front of the other.
	VERTEX = at * (1.0 + behind / max(length(at), 0.1));
	NORMAL = way;
}

void fragment() {
	if (ink_width <= 0.0 || IN_SHADOW_PASS) {
		discard;
	}
	ALBEDO = color;
}
