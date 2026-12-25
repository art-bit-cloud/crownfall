shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
// UV.x goes around the arc, UV.y from the center to the edge.

uniform vec4 tint : source_color = vec4(0.75, 0.9, 1.0, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float head = progress * 1.5;
	float sweep = smoothstep(head - 0.75, head, UV.x) * step(UV.x, head);
	// a thin crescent: wide next to the blade, a thread at the tail, with streaks along the cut
	float inner = mix(0.95, 0.66, sweep);
	float edge = smoothstep(inner, 0.96, UV.y) * (1.0 - smoothstep(0.97, 1.0, UV.y));
	float streak = 0.6 + 0.4 * sin(UV.y * 95.0 + sin(UV.y * 37.0) * 3.0);
	float rim = smoothstep(0.9, 0.96, UV.y);
	ALBEDO = tint.rgb * mix(0.8, 1.5, rim);
	ALPHA = sweep * edge * mix(streak * 0.55, 1.0, rim) * tint.a * (1.0 - smoothstep(0.55, 1.0, progress));
}
