shader_type spatial;
// A crow far away: a dark shape that beats its wings. The flock is one MultiMesh; the color of each one holds its seed.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 tint = vec3(0.020, 0.026, 0.036);

void vertex() {
	float seed = INSTANCE_CUSTOM.r * 40.0;
	// it beats some times and then glides
	float beats = smoothstep(-0.2, 0.3, sin(TIME * 0.8 + seed));
	float up = sin(TIME * (9.0 + INSTANCE_CUSTOM.r * 2.0) + seed) * mix(0.10, 0.75, beats) + 0.12;
	VERTEX.y += abs(VERTEX.x) * up;
	VERTEX.x *= 1.0 - 0.25 * abs(up);
}

void fragment() {
	ALBEDO = tint;
}
