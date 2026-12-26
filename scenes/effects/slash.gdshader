shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
// UV.x goes around the arc, UV.y from the center to the edge. The picture is the trail pulled straight: its tip is on the right.

uniform sampler2D trail : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(0.62, 0.88, 1.0, 1.0);
uniform float power = 2.2;
// How white the middle gets.
uniform float heat = 1.0;
// Size of the mesh over the reach of the blow, and how many blades go around.
uniform float margin = 1.08;
uniform float blades = 1.0;
uniform float spread = 1.0;
// Where the trail begins, from the center (0) to the edge (1).
uniform float inner = 0.42;
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float around = blades > 1.0 ? fract(UV.x * blades) : UV.x;
	// The tip crosses the arc in the first 40% of the time; then the trail breaks up from the tail.
	float head = blades > 1.0 ? 1.0 : clamp(progress / 0.4, 0.0, 1.0);
	float along = 1.0 - (head - around) / spread;
	float across = (UV.y * margin - inner) / (margin - inner);
	float light = 0.0;
	if (along >= 0.0 && along <= 1.0 && across > 0.0) {
		light = texture(trail, vec2(along, 1.0 - across)).a;
	}
	float gone = smoothstep(0.4, 1.0, progress);
	light = max(light - gone * mix(1.1, 0.55, along), 0.0);
	// White where it is hot, tinted at the edges.
	ALBEDO = mix(tint.rgb, vec3(1.0), smoothstep(0.55, 1.0, light) * heat) * power;
	ALPHA = light * tint.a;
}
