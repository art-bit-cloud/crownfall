shader_type spatial;
render_mode cull_disabled;
// Broken mirror: takes the light of the place, with a cold rim that never goes dark.

uniform vec3 tint : source_color = vec3(0.74, 0.84, 0.95);
uniform float glow = 1.1;

void fragment() {
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	ALBEDO = tint;
	METALLIC = 1.0;
	ROUGHNESS = 0.06;
	EMISSION = tint * (rim * 0.9 + 0.12) * glow;
}
