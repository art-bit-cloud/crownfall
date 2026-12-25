shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
// UV.x goes around the arc, UV.y from the center to the edge.

uniform vec4 tint : source_color = vec4(0.75, 0.9, 1.0, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float head = progress * 1.5;
	float sweep = smoothstep(head - 0.75, head, UV.x) * step(UV.x, head);
	float edge = smoothstep(0.35, 0.92, UV.y) * (1.0 - smoothstep(0.97, 1.0, UV.y));
	ALBEDO = tint.rgb * 1.6;
	ALPHA = sweep * edge * tint.a * (1.0 - smoothstep(0.55, 1.0, progress));
}
