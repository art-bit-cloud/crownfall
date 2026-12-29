shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The spectral eagle. The wings bend from the middle to the point.

uniform sampler2D eagle : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(0.74, 0.86, 1.0);
uniform float shadow = 0.0;
/// Radians that the wings go up. Negative closes them ahead.
uniform float bend = 0.0;
uniform float seen = 1.0;
/// From 0 to 1: torn from the points to the breast.
uniform float torn = 0.0;
uniform float power = 1.0;

void vertex() {
	float out_way = abs(VERTEX.x);
	float a = bend * (0.35 + out_way * 0.65);
	VERTEX = vec3(sign(VERTEX.x) * out_way * cos(a), VERTEX.y, VERTEX.z + out_way * sin(a));
}

void fragment() {
	vec4 bird = texture(eagle, UV);
	float body = bird.a * bird.r;
	float line = bird.a * (1.0 - bird.r);
	float around = textureLod(eagle, UV, 4.5).a * (1.0 - bird.a);
	float eaten = texture(noise, UV * vec2(1.6, 0.9)).r * 0.6 + (1.0 - abs(UV.x - 0.5) * 2.0) * 0.6 - torn * 1.3;
	float left = smoothstep(0.0, 0.06, eaten + 0.02) * seen;
	float burn = left * (1.0 - smoothstep(0.04, 0.16, eaten)) * step(0.001, torn);
	float shade_of = 0.55 + 0.45 * (1.0 - UV.y);
	vec3 light = tint * (body * 0.85 * shade_of + around * 0.30 + burn * body * 1.2) * power;
	vec3 smoke = vec3(0.005, 0.005, 0.009) + vec3(0.62, 0.64, 0.74) * (line * 0.36 + around * 0.06 + burn * body * 0.6) * power;
	ALBEDO = mix(light, smoke, shadow) * left;
	ALPHA = mix(clamp(line * 0.35 + body * 0.30, 0.0, 1.0), clamp(bird.a * 0.93 + around * 0.45, 0.0, 1.0), shadow) * left;
}
