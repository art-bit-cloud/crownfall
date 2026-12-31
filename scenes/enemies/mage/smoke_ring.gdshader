shader_type spatial;
// A ring of smoke that rolls around itself, as the ones blown from a pipe. Soft at the edges and never the same twice.
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never;

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(0.62, 0.62, 0.66);
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float ember : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 rolled = vec2(UV.x * 4.0 + TIME * 0.10, UV.y * 1.4 - TIME * 0.9);
	// blurred on purpose: smoke has no grain
	float thick = textureLod(noise, rolled * 0.45, 2.5).r * 0.65 + textureLod(noise, rolled * vec2(1.0, 0.8) + vec2(TIME * 0.2, 0.3), 2.0).r * 0.35;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float body = smoothstep(0.10, 0.95, facing);
	ALBEDO = color * (0.35 + thick * 0.95) + vec3(2.2, 0.55, 0.10) * ember * smoothstep(0.62, 0.80, thick);
	ALPHA = clamp(smoothstep(0.26, 0.66, thick) * body, 0.0, 0.8) * strength;
}
