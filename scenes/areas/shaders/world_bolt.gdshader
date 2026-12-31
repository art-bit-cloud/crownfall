shader_type spatial;
// A bolt far away. It shines through the mist.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float power = 0.0;

void fragment() {
	ALBEDO = vec3(0.80, 0.87, 1.0) * 3.2;
	ALPHA = power;
}
