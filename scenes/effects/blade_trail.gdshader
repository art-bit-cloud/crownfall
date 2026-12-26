shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// UV.x: age, from new to gone. UV.y: from the handle side to the point.

uniform vec3 tint = vec3(0.6, 0.85, 1.0);
uniform float power = 1.6;
uniform sampler2D noise : repeat_enable, filter_linear;

void fragment() {
	float left = 1.0 - UV.x;
	float grain = texture(noise, vec2(UV.x * 1.6, UV.y * 0.7)).r;
	float body = smoothstep(0.0, 0.75, UV.y) * smoothstep(0.0, 0.12, 1.0 - UV.y);
	float edge = smoothstep(0.80, 0.94, UV.y) * smoothstep(0.0, 0.05, 1.0 - UV.y);
	float light = (body * mix(0.35, 1.0, grain) * left + edge * 1.4) * left * smoothstep(0.0, 0.35, left + grain * 0.3 - 0.1);
	ALBEDO = mix(tint, vec3(1.0), edge * left * 0.45 * clamp(dot(tint, vec3(0.33)) * 1.5, 0.0, 1.0)) * light * power;
	ALPHA = 1.0;
}
