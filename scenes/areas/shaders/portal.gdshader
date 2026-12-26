shader_type spatial;
// The veil inside the portal: cold light that turns around the middle.
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 deep : source_color = vec3(0.05, 0.09, 0.30);
uniform vec3 bright : source_color = vec3(0.55, 0.75, 1.0);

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

float cloud(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.1 + 7.0) * 0.3 + noise(p * 4.3 + 3.0) * 0.2;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float away = length(p);
	// the inside goes around faster than the border
	float turn = 3.2 * (1.0 - away) + TIME * 0.35;
	mat2 spin = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn)));
	vec2 q = spin * p * 3.4;
	float smoke = cloud(q + cloud(q * 1.3 - TIME * 0.15) * 1.8);
	float thread = pow(smoothstep(0.42, 0.72, smoke), 2.0);
	float edge = smoothstep(1.0, 0.84, away);
	float rim = smoothstep(0.55, 0.95, away) * edge;
	ALBEDO = (deep * (0.8 + smoke) + bright * (thread * 1.5 + rim * 0.55 * smoke)) * edge;
}
