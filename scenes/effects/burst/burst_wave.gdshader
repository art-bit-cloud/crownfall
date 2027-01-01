shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back, shadows_disabled, fog_disabled, blend_mix;
// A shell of pushed air: it bends what is behind its rim and leaves the middle clean.

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform float strength = 1.0;
uniform vec3 rim : source_color = vec3(0.55, 0.72, 1.0);

void fragment() {
	float face = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float ring = smoothstep(0.0, 0.22, face) * smoothstep(0.72, 0.22, face);
	vec2 push = normalize(NORMAL.xy + vec2(0.0001)) * vec2(1.0, -1.0) * ring * 0.055 * strength;
	vec2 to = clamp(SCREEN_UV - push, vec2(0.002), vec2(0.998));
	// What stands in front of the shell is not bent into it.
	vec4 behind = INV_PROJECTION_MATRIX * vec4(to * 2.0 - 1.0, texture(depth_texture, to).r, 1.0);
	to = behind.z / behind.w > VERTEX.z ? SCREEN_UV : to;
	vec2 split = push * 0.10;
	vec3 seen = vec3(textureLod(screen, to + split, 0.0).r, textureLod(screen, to, 0.0).g, textureLod(screen, to - split, 0.0).b);
	ALBEDO = seen + rim * pow(ring, 3.0) * 0.16 * strength;
	ALPHA = smoothstep(0.0, 0.15, ring) * smoothstep(0.0, 0.12, strength);
}
