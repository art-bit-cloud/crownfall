shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The light of the candles on the ground: warm in the middle, with a drawn edge and a pulse that goes out with each healing.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0, 0.70, 0.32);
/// How many of the candles are lit, from 0 to 1, around the circle.
uniform float lit = 1.0;
/// From 0 to 1: the pulse goes from the middle to the edge.
uniform float pulse = 1.0;
uniform float light = 1.0;
uniform float power = 1.0;

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at);
	float around = fract(atan(at.x, -at.y) / TAU + 1.0);
	float there = smoothstep(around - 0.02, around + 0.04, lit * 1.06);
	float torn = texture(noise, at * 0.9 + TIME * 0.02).r;
	float soft = fwidth(far) * 1.5;
	float edge = 1.0 - smoothstep(0.004, 0.012 + soft, abs(far - 0.955));
	float inner = (1.0 - smoothstep(0.002, 0.006 + soft, abs(far - 0.86))) * 0.5;
	// Small flames between the two lines, as the ones cut in her bell.
	vec2 mark = vec2(fract(around * 60.0) * 2.0 - 1.0, clamp((far - 0.872) / 0.07, 0.0, 1.0));
	float marks = step(0.872, far) * step(far, 0.942) * (1.0 - smoothstep(0.08, 0.26, abs(abs(mark.x) - sin(pow(mark.y, 1.6) * PI) * 0.55))) * 0.4;
	float glow = (1.0 - smoothstep(0.1, 1.0, far)) * 0.13 * (0.6 + torn * 0.8) * lit;
	float wave = (1.0 - smoothstep(0.0, 0.07, abs(far - pulse))) * (1.0 - pulse) * step(far, 0.96);
	ALBEDO = tint * ((edge + inner + marks) * there * (0.65 + torn * 0.6) + glow + wave * 0.32 * (0.4 + torn)) * light * power;
}
