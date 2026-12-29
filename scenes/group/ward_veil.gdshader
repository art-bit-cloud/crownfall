shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A curtain of light that goes up from the ground. UV.y: 0 at the top, 1 at the feet.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0, 0.76, 0.36);
uniform float light = 1.0;
uniform float flash = 0.0;
uniform float power = 1.0;

void fragment() {
	float up = clamp(1.0 - UV.y, 0.0, 1.0);
	float threads = texture(noise, vec2(UV.x * 3.0, UV.y * 0.22 + TIME * 0.28)).r;
	float fine = texture(noise, vec2(UV.x * 9.0, UV.y * 0.35 + TIME * 0.55)).r;
	float rays = smoothstep(0.52, 0.82, threads * 0.65 + fine * 0.45);
	float fade = pow(1.0 - up, 1.8) * smoothstep(0.0, 0.03, up);
	float foot = 1.0 - smoothstep(0.0, 0.05, up);
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float born = smoothstep(up - 0.15, up + 0.05, light * 1.2);
	float seen = (rays * fade * (0.45 + rim) + foot * 0.45 + rim * fade * 0.15) * born * light;
	seen += flash * (0.25 + rays * 0.9 + rim * 0.9) * (1.0 - up * 0.75);
	ALBEDO = tint * seen * power;
}
