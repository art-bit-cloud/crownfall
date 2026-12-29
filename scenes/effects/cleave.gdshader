shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled, blend_premul_alpha;
// The line that a big blade opens in a body: thin, sharp at both ends and dark around.

uniform vec3 tint = vec3(0.5, 0.18, 1.0);
uniform float power = 1.0;
uniform float progress = 0.0;

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float shape = pow(max(1.0 - x, 0.0), 0.7) * (1.0 - smoothstep(0.25, 1.0, progress));
	float y = abs(UV.y - 0.5 + 0.05 * (1.0 - x * x)) * 2.0;
	float core = 1.0 - smoothstep(shape * 0.04, shape * 0.10 + 0.004, y);
	float dark = 1.0 - smoothstep(shape * 0.15, shape * 0.62 + 0.004, y);
	float reach = step(x, smoothstep(0.0, 0.22, progress) + 0.02);
	ALBEDO = (vec3(1.0, 0.90, 0.98) * core * 1.6 + tint * dark * dark * 1.4) * power * reach;
	ALPHA = dark * 0.55 * reach;
}
