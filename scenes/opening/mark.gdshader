shader_type spatial;
// The palm of the glove with the mark: a broken crown, burnt into the leather. It is part of the surface, so it bends with the hand.
render_mode cull_disabled;

uniform vec3 leather : source_color = vec3(0.085, 0.058, 0.042);
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// how much of it was already burnt, from the lowest point to the top
uniform float burnt : hint_range(0.0, 1.0) = 0.0;
uniform float heat = 0.0;
uniform vec3 ember : source_color = vec3(1.0, 0.33, 0.06);

float line(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return distance(p, a + d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

float piece(vec2 p, vec2 a, vec2 b, vec2 c, vec2 d, vec2 e, vec2 f) {
	return min(min(min(line(p, a, b), line(p, b, c)), min(line(p, c, d), line(p, d, e))), line(p, e, f));
}

// distance to the drawing: two halves that fell apart
float crown(vec2 p) {
	vec2 l = p - vec2(-0.03, 0.02);
	float s = sin(0.10);
	float c = cos(0.10);
	l = mat2(vec2(c, -s), vec2(s, c)) * l;
	float left = piece(l, vec2(-0.08, -0.36), vec2(-0.52, -0.36), vec2(-0.62, 0.34), vec2(-0.34, -0.02), vec2(-0.10, 0.52), vec2(-0.02, 0.16));
	left = min(left, line(l, vec2(-0.02, 0.16), vec2(-0.12, 0.02)));
	left = min(left, line(l, vec2(-0.12, 0.02), vec2(-0.01, -0.12)));
	left = min(left, line(l, vec2(-0.01, -0.12), vec2(-0.08, -0.36)));
	left = min(left, line(l, vec2(-0.53, -0.20), vec2(-0.05, -0.20)));
	vec2 r = p - vec2(0.07, -0.05);
	s = sin(-0.17);
	c = cos(-0.17);
	r = mat2(vec2(c, -s), vec2(s, c)) * r;
	float right = piece(r, vec2(-0.02, -0.36), vec2(0.50, -0.36), vec2(0.60, 0.34), vec2(0.33, -0.02), vec2(0.14, 0.36), vec2(0.05, 0.14));
	right = min(right, line(r, vec2(0.05, 0.14), vec2(-0.05, 0.01)));
	right = min(right, line(r, vec2(-0.05, 0.01), vec2(0.06, -0.13)));
	right = min(right, line(r, vec2(0.06, -0.13), vec2(-0.02, -0.36)));
	right = min(right, line(r, vec2(0.03, -0.20), vec2(0.51, -0.20)));
	float jewels = min(min(distance(l, vec2(-0.64, 0.43)), distance(l, vec2(-0.09, 0.62))), distance(r, vec2(0.62, 0.43))) - 0.022;
	return min(min(left, right), jewels);
}

void fragment() {
	float dirt = texture(grain, UV * 0.55).r;
	float fine = texture(grain, UV * 3.0 + 0.4).r;
	vec2 p = (UV - vec2(0.5, 0.56)) * 1.56;
	float far = crown(p) + (fine - 0.5) * 0.030;
	float when = clamp((p.y + 0.7) / 1.4, 0.0, 1.0) * 0.8 + dirt * 0.2;
	float open = smoothstep(when - 0.03, when + 0.03, burnt * 1.10 - 0.04);
	float cut = (1.0 - smoothstep(0.022, 0.050, far)) * open;
	float scorch = (1.0 - smoothstep(0.03, 0.19, far)) * open;
	float edge = exp(-pow((when - burnt * 1.10 + 0.04) / 0.07, 2.0)) * step(0.001, burnt) * step(burnt, 0.999);
	ALBEDO = leather * (0.55 + 0.8 * dirt) * (1.0 - 0.75 * scorch) * (1.0 - 0.5 * cut);
	ROUGHNESS = clamp(0.62 + 0.3 * (fine - 0.5) + 0.25 * scorch, 0.0, 1.0);
	NORMAL_MAP = texture(grain_normal, UV * 0.5).xyz;
	NORMAL_MAP_DEPTH = 0.9 + 0.5 * scorch;
	AO = 1.0 - 0.6 * cut;
	EMISSION = ember * cut * (heat * (2.2 + 2.0 * fine) + edge * 5.0) + ember * scorch * (0.08 * heat + 0.3 * edge);
}
