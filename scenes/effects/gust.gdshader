shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_add;
// The wind that the dash leaves: lines that run back along a tube. UV.x goes around it, UV.y from the start to the body.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint = vec3(0.75, 0.92, 1.0);
uniform float power = 1.0;
// Metres already done, so that the lines are not stretched while the tube grows.
uniform float reach = 1.0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float along = UV.y;
	// fine across and long along the way
	float lines = texture(noise, vec2(UV.x * 5.0, along * reach * 0.030 + progress * 0.10)).r;
	float broad = texture(noise, vec2(UV.x * 2.0 + 0.4, along * reach * 0.09 + progress * 0.35)).r;
	float gone = smoothstep(0.25, 1.0, progress);
	float strand = smoothstep(0.68 + gone * 0.2, 0.92 + gone * 0.2, lines * 0.7 + broad * 0.4);
	float ends = smoothstep(0.0, 0.35, along - gone * 0.8) * smoothstep(1.0, 0.86, along);
	// the side that looks at the camera is empty: the wind is seen at the edges
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float edge = 0.35 + 0.65 * pow(1.0 - facing, 1.4);
	ALBEDO = mix(tint, vec3(1.0), 0.35 * strand) * (strand * 1.1 + 0.03) * ends * edge * (1.0 - gone) * power;
}
