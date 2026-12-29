shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A thread of light: hot in the middle and soft at the sides. UV.y goes across it, and COLOR.a is how much is left.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(0.35, 0.95, 1.0);
uniform float power = 1.0;

void fragment() {
	float x = abs(UV.y * 2.0 - 1.0);
	float torn = texture(noise, vec2(UV.x * 0.8 - TIME * 0.9, UV.y * 0.25)).r;
	float soft = pow(1.0 - x, 2.0) * (0.35 + 0.9 * torn);
	float core = smoothstep(0.30, 0.0, x);
	ALBEDO = mix(tint, vec3(1.0), core * 0.55 * COLOR.a) * (soft * 0.7 + core * 0.8) * COLOR.a * power;
}
