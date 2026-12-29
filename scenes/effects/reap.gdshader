shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_premul_alpha;
// The cut of the great scythe: a dark crescent that takes the light away, with a burning edge. Drawn on a fan:
// UV.x goes around the arc in the way of the blade, UV.y from the center to the edge.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint = vec3(0.5, 0.18, 1.0);
uniform float power = 1.0;
// Metres around the edge, so that the streaks have the same size in every arc.
uniform float around_length = 6.0;
uniform float full = 0.0;
uniform float turned = 0.0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float around = mix(1.0 - UV.x, UV.x, turned);
	// the point crosses the arc in the first third and the tail follows it
	float head = 1.0 - pow(1.0 - clamp(progress / 0.34, 0.0, 1.0), 2.2);
	float tail = smoothstep(0.22, 1.0, progress) * 0.92;
	float along = mix((around - tail) / max(head - tail, 0.02), fract(around - progress * 0.55), full);
	float inside = step(0.0, along) * step(along, 1.0);
	along = clamp(along, 0.0, 1.0);
	// a crescent: thin behind, broad near the blade and sharp at the point
	float broad = 0.52 * pow(along, 0.75) * smoothstep(0.0, 0.16, 1.0 - along) + 0.015;
	broad = mix(broad, 0.30 * (0.55 + 0.45 * along), full);
	float edge = 0.955 - 0.05 * pow(1.0 - along, 2.0) * (1.0 - full);
	float depth = (edge - UV.y) / broad;
	float body = smoothstep(-0.03, 0.02, depth) * (1.0 - smoothstep(0.55, 1.0, depth)) * inside;
	vec2 flow = vec2(around * around_length * 0.16 - progress * 0.9, UV.y * 2.6);
	float fine = texture(noise, flow * vec2(1.0, 3.2)).r;
	float torn = texture(noise, flow * vec2(0.7, 1.1) + 0.37).r;
	float gone = smoothstep(0.42, 1.0, progress);
	// it breaks from the inside to the edge
	float left = smoothstep(gone * 1.15 - 0.12, gone * 1.15 + 0.10, torn * 0.55 + (1.0 - clamp(depth, 0.0, 1.0)) * 0.5);
	left *= 1.0 - smoothstep(0.86, 1.0, progress);
	// as thin in metres at the broad end as behind
	float rim = smoothstep(0.030, 0.0, abs(edge - 0.012 - UV.y)) * inside * smoothstep(0.0, 0.3, along);
	float halo = smoothstep(0.34, 0.0, depth) * step(0.0, depth) * inside;
	float streak = smoothstep(0.50, 0.95, fine) * smoothstep(0.95, 0.15, depth);
	vec3 hot = mix(tint, vec3(1.0, 0.62, 0.92), 0.55);
	vec3 light = hot * rim * 1.5 + tint * halo * halo * 0.42 + tint * streak * body * 0.75 + tint * body * 0.05 * (1.0 - clamp(depth, 0.0, 1.0));
	ALBEDO = light * left * power * mix(1.0, 0.6, full) * (0.35 + 0.65 * along);
	ALPHA = clamp(body * (0.92 - 0.45 * clamp(depth, 0.0, 1.0)) * left, 0.0, 0.92);
}
