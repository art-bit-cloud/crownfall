shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_add;
// The cut of a katana: one line as thin as the steel, that crosses in a blink, and the air it tore behind it.
// Drawn on a fan: UV.x around, UV.y from the center to the edge.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint = vec3(1.0, 0.05, 0.12);
uniform float power = 1.0;
uniform float turned = 0.0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float around = mix(1.0 - UV.x, UV.x, turned);
	float head = 1.0 - pow(1.0 - clamp(progress / 0.30, 0.0, 1.0), 2.0);
	float tail = smoothstep(0.18, 0.95, progress);
	float along = (around - tail) / max(head - tail, 0.02);
	float inside = step(0.0, along) * step(along, 1.0);
	along = clamp(along, 0.0, 1.0);
	// thick in the middle and needles at both ends
	float shape = pow(sin(along * 3.14159), 0.7);
	float line = smoothstep(0.022 * shape + 0.001, 0.0, abs(0.955 - UV.y));
	float depth = (0.955 - UV.y) / (0.26 * shape + 0.004);
	float air = step(0.0, depth) * pow(max(1.0 - depth, 0.0), 2.2);
	float torn = texture(noise, vec2(around * 0.7 - progress * 0.4, UV.y * 5.0)).r;
	air *= smoothstep(0.35 + progress * 0.4, 0.75 + progress * 0.4, torn + 0.25);
	float gone = 1.0 - smoothstep(0.55, 1.0, progress);
	ALBEDO = (mix(tint, vec3(1.0, 0.86, 0.84), 0.75) * line * 2.6 + tint * air * 1.1) * inside * gone * power;
}
