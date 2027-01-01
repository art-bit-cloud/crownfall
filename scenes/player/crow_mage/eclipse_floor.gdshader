shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The shadow of the eclipse on the ground: it turns inwards and holds whoever is there. The phases of the moon go around the edge.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 hot = vec3(1.0, 0.16, 0.10);
uniform vec3 deep = vec3(0.26, 0.05, 0.50);
/// From 0 to 1: how far it has opened.
uniform float open_part = 1.0;
uniform float light = 1.0;
uniform float power = 1.0;

void fragment() {
	vec2 at = (UV * 2.0 - 1.0) / max(open_part, 0.02);
	float far = length(at);
	float turn = atan(at.x, -at.y) / TAU;
	float soft = fwidth(far) * 1.5;
	float inside = 1.0 - smoothstep(0.93, 0.97, far);
	float swirl = texture(noise, vec2(turn * 2.0 + far * 0.9 + TIME * 0.10, far * 0.8 + TIME * 0.22)).r;
	float arms = smoothstep(0.52, 0.80, swirl) * smoothstep(0.05, 0.35, far) * inside;
	float edge = 1.0 - smoothstep(0.006, 0.016 + soft, abs(far - 0.95));
	float second = (1.0 - smoothstep(0.003, 0.009 + soft, abs(far - 0.78))) * 0.6;
	// Twelve moons between the two lines, each one a little more covered.
	float slot = turn * 12.0 + TIME * 0.12;
	vec2 moon = vec2((fract(slot) - 0.5) * TAU * 0.865 / 12.0, far - 0.865);
	float phase = mod(floor(slot), 6.0) / 6.0;
	float disc = 1.0 - smoothstep(0.050, 0.056 + soft, length(moon));
	float bite = 1.0 - smoothstep(0.050, 0.056 + soft, length(moon - vec2(0.11 * phase, 0.0)));
	float moons = max(disc - bite * 0.92, 0.0);
	float line = max(disc - (1.0 - smoothstep(0.042, 0.048 + soft, length(moon))), 0.0);
	ALBEDO = (hot * (edge * 1.15 + second * 0.7 + moons * 0.9 + line * 0.6) + deep * arms * 0.42) * light * power;
	ALPHA = clamp(inside * (0.70 + arms * 0.15) + edge * 0.5, 0.0, 0.88) * light;
}
