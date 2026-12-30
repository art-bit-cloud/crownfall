shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The front of a sound that travels: a bowl of light with rings, brighter at the edge. UV.y: 0 in the middle, 1 at the edge.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0, 0.76, 0.36);
uniform float light = 1.0;
uniform float power = 1.0;

void fragment() {
	float torn = texture(noise, vec2(UV.x * 4.0, UV.y * 0.6 - TIME * 1.4)).r;
	float rings = pow(0.5 + 0.5 * sin(UV.y * 34.0 - TIME * 40.0), 5.0) * UV.y;
	float edge = smoothstep(0.80, 0.95, UV.y) * (1.0 - smoothstep(0.975, 1.0, UV.y));
	float seen = edge * (0.8 + torn * 0.8) + rings * 0.22 * torn + UV.y * UV.y * 0.05;
	ALBEDO = tint * seen * light * power;
}
