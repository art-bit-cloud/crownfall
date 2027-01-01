shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

// A fan of long feathers of light behind a pair of wings that awoke (WingPlumes). UV.x goes across a feather and UV.y from the root to the point.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0, 0.4, 0.1);
/// From 0 to 1: they grow out of the back.
uniform float opened = 0.0;
/// Less than 1 in the middle of a blow: who is ahead of the hero has to be seen through them.
uniform float strength = 1.0;

void fragment() {
	// the smoothing of the edges asks for points a little outside: a root of less than zero would burn white
	float across = clamp(abs(UV.x * 2.0 - 1.0), 0.0, 1.0);
	float along = clamp(UV.y, 0.0, 1.0);
	float cloud = texture(noise, vec2(UV.x * 0.35 + UV2.x * 0.37, along * 0.8 - TIME * 0.35)).r;
	// the hairs of the feather leave the quill up and out
	float hairs = 0.62 + 0.38 * sin((along * 9.0 - across * 1.1) * 26.0 + cloud * 5.0);
	float body = smoothstep(1.0, 0.45, across) * (0.20 + 0.34 * hairs * (0.4 + 0.6 * across));
	float quill = exp(-across * across * 220.0) * 0.28;
	float ends = smoothstep(0.0, 0.22, along) * pow(1.0 - along, 0.8);
	float grown = 1.0 - smoothstep(opened * 1.25 - 0.25, opened * 1.25, along);
	float light = (body * mix(0.45, 1.25, cloud) + quill) * ends * grown;
	ALBEDO = mix(tint, vec3(1.0), quill * (1.0 - along)) * light * 0.8 * strength;
}
