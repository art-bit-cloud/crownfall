shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The disc of black magic: a blade that eats the light, with hot edges and a cut ring that turns the other way.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 hot = vec3(1.0, 0.16, 0.10);
uniform vec3 deep = vec3(0.26, 0.05, 0.50);
uniform float spin = 13.0;
uniform float there = 1.0;
uniform float power = 1.0;

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at);
	float turn = atan(at.y, at.x) / TAU;
	float saw = fract(turn * 7.0 + TIME * spin * 0.5 - far * 1.1);
	float edge = (0.56 + 0.26 * pow(saw, 2.4)) * mix(0.3, 1.0, there);
	float soft = fwidth(far) * 1.5 + 0.004;
	float solid = 1.0 - smoothstep(edge - soft, edge + soft, far);
	float torn = texture(noise, vec2(turn * 2.0 + TIME * 0.9, far * 0.7 - TIME * 0.6)).r;
	float rim = smoothstep(0.13, 0.0, edge - far) * solid;
	float cut = step(0.30, fract(turn * 9.0 - TIME * 1.7));
	float ring = (1.0 - smoothstep(0.010, 0.026 + soft, abs(far - 0.36))) * cut;
	float eye = (1.0 - smoothstep(0.02, 0.10, far)) * 1.4;
	float smoke = smoothstep(0.45, 0.85, torn) * solid * 0.45;
	float halo = exp(-max(far - edge, 0.0) * 8.0) * (1.0 - solid) * (1.0 - smoothstep(0.75, 1.0, far));
	vec3 light = hot * (rim * 1.7 + ring * 1.1 + eye * 0.8) + deep * (smoke + halo * (0.5 + torn) * 0.8);
	ALBEDO = light * there * power;
	ALPHA = clamp(solid * 0.97 + halo * 0.40, 0.0, 1.0) * there;
}
