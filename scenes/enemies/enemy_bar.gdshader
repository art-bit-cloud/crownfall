shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;

uniform float amount : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 edge = min(UV, 1.0 - UV) * vec2(1.5, 0.16);
	float frame = step(min(edge.x, edge.y), 0.022);
	vec3 fill = mix(vec3(0.55, 0.42, 0.14), vec3(1.0, 0.8, 0.35), 1.0 - UV.y);
	vec3 color = UV.x < amount ? fill : vec3(0.04, 0.04, 0.06);
	ALBEDO = mix(color, vec3(0.01), frame);
	ALPHA = 0.92;
}
