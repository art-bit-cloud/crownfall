shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// A thin dark ring that a line of old gold fills, from the top around.

uniform float part : hint_range(0.0, 1.0) = 0.0;
const vec3 EMPTY = vec3(0.30, 0.10, 0.07);
const vec3 GOLD = vec3(1.0, 0.66, 0.30);

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at);
	float turn = fract(atan(at.x, -at.y) / TAU + 1.0);
	float soft = fwidth(far) * 1.5;
	float line = smoothstep(0.93 - soft, 0.93, far) * (1.0 - smoothstep(0.975, 0.975 + soft, far));
	float is_full = step(turn, part) * step(0.001, part);
	float floor_light = smoothstep(0.3, 0.95, far) * (1.0 - step(0.95, far)) * 0.10;
	ALBEDO = mix(EMPTY, GOLD, is_full) * (1.0 + is_full * 0.6);
	ALPHA = max(line * mix(0.7, 0.95, is_full), floor_light * (0.4 + is_full));
}
