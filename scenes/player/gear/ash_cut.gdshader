shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A flying cut made of ash. UV.x goes from one point to the other and UV.y from the tail to the edge that cuts.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float fade = 1.0;
uniform float power = 1.0;

void fragment() {
	float ends = pow(sin(clamp(UV.x, 0.0, 1.0) * PI), 0.6);
	float torn = texture(noise, vec2(UV.x * 1.6, UV.y * 0.5 + TIME * 1.7)).r * 0.6 + texture(noise, vec2(UV.x * 4.0, UV.y * 1.1 + TIME * 2.9)).r * 0.4;
	float body = smoothstep(0.62 - UV.y * 0.75, 0.80 - UV.y * 0.62, torn) * ends;
	float cut = smoothstep(0.80, 0.93, UV.y) * (1.0 - smoothstep(0.97, 1.0, UV.y)) * ends;
	float coal = smoothstep(0.42, 0.95, UV.y) * smoothstep(0.42, 0.68, torn) * ends;
	vec3 ash = mix(vec3(0.03, 0.028, 0.03), vec3(0.20, 0.18, 0.18), torn);
	ALBEDO = ash * 0.8 + (vec3(1.0, 0.24, 0.04) * coal * 1.3 + vec3(1.0, 0.72, 0.40) * cut * 2.4) * power;
	ALPHA = clamp(body * 0.92 + cut, 0.0, 1.0) * fade;
}
