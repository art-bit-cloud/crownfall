shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled, cull_disabled, fog_disabled;
// Four arcs and a dot that face the camera and keep the same size on screen.

void vertex() {
	vec4 center = VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	center.xy += VERTEX.xy * -center.z * 0.085;
	POSITION = PROJECTION_MATRIX * center;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = abs(fract(atan(p.y, p.x) / TAU * 4.0 + TIME * 0.25) - 0.5);
	float ring = smoothstep(0.10, 0.05, abs(r - 0.78)) * smoothstep(0.34, 0.29, a);
	float dot_ = smoothstep(0.17, 0.11, r);
	float dark = smoothstep(0.19, 0.12, abs(r - 0.78)) * smoothstep(0.38, 0.32, a) + smoothstep(0.28, 0.18, r);
	float light = max(ring, dot_);
	ALBEDO = mix(vec3(0.01, 0.03, 0.05), vec3(0.75, 1.0, 1.1), light);
	ALPHA = max(light, clamp(dark, 0.0, 1.0) * 0.6);
}
