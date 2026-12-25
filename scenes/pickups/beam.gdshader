shader_type spatial;
// Pillar of light: bright in the middle, fading at the sides and at the top.
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0);

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	// The side of a CylinderMesh uses the upper half of the UV.
	float up = 1.0 - clamp(UV.y * 2.0, 0.0, 1.0);
	float flow = 0.85 + 0.15 * sin(up * 30.0 - TIME * 6.0);
	ALBEDO = mix(color.rgb, vec3(1.0), pow(facing, 8.0) * 0.5) * 1.6;
	ALPHA = pow(facing, 2.5) * pow(1.0 - up, 1.3) * flow * color.a;
}
