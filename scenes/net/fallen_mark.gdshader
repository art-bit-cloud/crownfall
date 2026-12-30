shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// A thin dark ring that a line of old gold fills, from the top around.

uniform float part : hint_range(0.0, 1.0) = 0.0;
const vec3 EMPTY = vec3(0.10, 0.075, 0.06);
const vec3 GOLD = vec3(0.62, 0.40, 0.17);

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at);
	float turn = fract(atan(at.x, -at.y) / TAU + 1.0);
	float soft = fwidth(far) * 1.5;
	float line = smoothstep(0.958 - soft, 0.958, far) * (1.0 - smoothstep(0.978, 0.978 + soft, far));
	float is_full = step(turn, part) * step(0.001, part);
	ALBEDO = mix(EMPTY, GOLD, is_full);
	ALPHA = line * mix(0.6, 0.95, is_full);
}
