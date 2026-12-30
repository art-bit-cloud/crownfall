shader_type spatial;
// Strands of light and their round heads. UV.x crosses the strand, UV.y goes from the head to the tail. UV2.x is 1 in a head.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

void fragment() {
	float across = abs(UV.x * 2.0 - 1.0);
	float strand = pow(max(1.0 - across, 0.0), 2.2) * pow(max(1.0 - UV.y, 0.0), 1.5);
	float strand_core = smoothstep(0.35, 0.0, across) * pow(max(1.0 - UV.y, 0.0), 3.0);
	float far = length(UV * 2.0 - 1.0);
	float head = pow(max(1.0 - far, 0.0), 2.4);
	float head_core = smoothstep(0.34, 0.08, far);
	float soft = mix(strand, head, UV2.x);
	float core = mix(strand_core, head_core, UV2.x);
	ALBEDO = COLOR.rgb * (soft * 1.6 + core * 1.8) + vec3(core * 0.22);
	ALPHA = COLOR.a;
}
