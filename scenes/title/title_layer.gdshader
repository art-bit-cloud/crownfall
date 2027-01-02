shader_type spatial;
// A picture of the kingdom far away (art/title). Its colors are already right; the kings that fell make it darker and colder.
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never;

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// Another one, that takes its place as the match changes.
uniform vec3 gain = vec3(1.0);
uniform float gloom = 0.0;
// The windows tremble a little.
uniform float fires = 0.0;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec4 seen = texture(picture, UV);
	float grey = dot(seen.rgb, vec3(0.30, 0.59, 0.11));
	float warm = smoothstep(0.04, 0.22, seen.r - seen.b);
	// more depth in the dark, and the blue of the evening
	vec3 deep = seen.rgb * mix(0.50, 1.0, smoothstep(0.02, 0.30, grey)) * vec3(0.70, 0.93, 1.22);
	vec3 color = mix(deep, vec3(grey) * vec3(0.92, 0.96, 1.05), gloom * 0.5) * mix(1.0, 0.52, gloom);
	float beat = texture(noise, UV * 9.0 + TIME * 0.05).r;
	color = mix(color * gain, seen.rgb * vec3(1.5, 0.95, 0.50) * (1.0 + fires * (beat - 0.35)), warm);
	ALBEDO = color;
	ALPHA = seen.a;
}
