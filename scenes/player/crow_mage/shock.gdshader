shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A ring that runs over the ground, dark ahead and burning behind. With is_orbit it is only the way of a planet.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 hot = vec3(1.0, 0.16, 0.10);
uniform vec3 deep = vec3(0.26, 0.05, 0.50);
uniform float progress = 0.0;
uniform float is_orbit = 0.0;
uniform float there = 1.0;
uniform float power = 1.0;

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at);
	float turn = atan(at.y, at.x) / TAU;
	float soft = fwidth(far);
	float torn = texture(noise, vec2(turn * 5.0, far * 0.6 - progress * 0.6)).r;
	float front = 1.0 - pow(1.0 - progress, 2.6);
	float behind = front * 0.96 - far;
	float wave = smoothstep(-0.02, 0.0, behind) * exp(-max(behind, 0.0) * mix(6.0, 22.0, torn));
	float dark = smoothstep(-0.02, 0.0, behind) * exp(-max(behind, 0.0) * 3.0) * smoothstep(0.3, 0.6, torn + 0.15);
	float life = 1.0 - progress;
	float way = (1.0 - smoothstep(0.002 + soft, 0.006 + soft * 2.0, abs(far - 0.97))) * (0.35 + 0.65 * fract(turn - TIME * 0.35));
	ALBEDO = mix((hot * wave * 1.35 + deep * dark * 0.4) * life, hot * way * 0.8, is_orbit) * there * power;
	ALPHA = mix(clamp(dark * 0.75, 0.0, 1.0) * life, 0.0, is_orbit) * there;
}
