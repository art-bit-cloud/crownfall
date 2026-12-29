shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The life that enters: a heart of light in the breast, two slow beats, and thin curls that rise from it.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(0.35, 1.0, 0.55);
uniform float power = 1.0;
uniform float t = 0.0;

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.60)) * 2.0;
	float r = length(p);
	float beat = exp(-pow((t - 0.12) / 0.09, 2.0)) + 0.8 * exp(-pow((t - 0.42) / 0.14, 2.0));
	float heart = exp(-r * r / mix(0.004, 0.014, beat)) * beat;
	// The curls go up and bend.
	float up = -p.y;
	float bend = p.x + sin(up * 7.0 - t * 5.0) * 0.07 * up;
	float smoke = textureLod(noise, vec2(bend * 0.55, up * 0.22 - t * 0.35), 2.5).r;
	float thin = 1.0 - abs(smoke * 2.0 - 1.05) * 3.2;
	float curl = pow(clamp(thin, 0.0, 1.0), 2.0) * smoothstep(0.55, 0.10, abs(bend)) * smoothstep(-0.55, 0.15, up) * smoothstep(1.05, 0.35, up);
	curl *= smoothstep(0.05, 0.25, t) * (1.0 - smoothstep(0.55, 1.0, t));
	ALBEDO = mix(tint, vec3(1.0), clamp(heart * 0.5, 0.0, 0.5)) * (heart * 1.1 + curl * 0.65) * power;
}
