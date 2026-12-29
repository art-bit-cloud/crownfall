shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// The mirror that stands in front of her: a round glass with a bright rim, facets and a light that runs across. It flares when it is struck.

uniform float open : hint_range(0.0, 1.0) = 0.0;
uniform float flare = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at) / max(open, 0.01);
	float turn = atan(at.y, at.x);
	float petal = 1.0 - 0.07 * abs(sin(turn * 9.0));
	float inside = 1.0 - smoothstep(petal - 0.02, petal, far);
	float rim = smoothstep(petal - 0.10, petal - 0.03, far) * inside;
	float ribs = smoothstep(0.05, 0.0, abs(fract(turn / TAU * 18.0) - 0.5) * far) * smoothstep(0.25, 0.6, far) * 0.45;
	float sweep = smoothstep(0.16, 0.0, abs(at.x + at.y * 0.45 - mix(-1.6, 1.6, fract(TIME * 0.55))));
	float facet = hash(floor(vec2(turn / TAU * 18.0, far * 4.0))) * 0.22;
	vec3 ice = vec3(0.62, 0.80, 1.0);
	ALBEDO = ice * (0.35 + facet + rim * 2.4 + ribs + sweep * 0.9 + flare * 2.2);
	ALPHA = inside * clamp(0.20 + facet * 0.6 + rim + ribs + sweep * 0.35 + flare * 0.6, 0.0, 1.0) * smoothstep(0.0, 0.3, open);
}
