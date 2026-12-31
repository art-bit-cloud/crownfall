shader_type spatial;
// Gold over a place of the square that is under the pointer.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.68, 0.22);

void fragment() {
	float edge = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float beat = 0.85 + 0.15 * sin(TIME * 5.0);
	ALBEDO = color * (0.05 + pow(edge, 2.5) * 0.45) * beat;
}
