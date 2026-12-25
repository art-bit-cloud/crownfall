shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Ground mark that always means "get out". It fills up until the blow.

uniform vec4 tint : source_color = vec4(1.0, 0.3, 0.08, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float rim = smoothstep(0.93, 0.96, UV.y);
	float fill = step(UV.y, progress);
	ALBEDO = tint.rgb;
	ALPHA = tint.a * max(rim * 0.9, mix(0.14, 0.5, fill));
}
