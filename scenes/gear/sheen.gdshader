shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// The rarity on the edges of an equipment, without hiding its paint.

uniform vec3 color : source_color = vec3(1.0);
uniform float power = 0.35;

void fragment() {
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = color * pow(edge, 3.0) * power;
}
