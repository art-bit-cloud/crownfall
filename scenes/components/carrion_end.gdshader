shader_type spatial;
// The dead going away in flakes, with a cold ember on the edges, as in death_dissolve.

// Both sides, as the models ask: a cape is seen from inside too.
render_mode cull_disabled;

#include "carrion.gdshaderinc"
#include "rim.gdshaderinc"

uniform vec3 edge_color : source_color = vec3(0.25, 0.95, 0.75);
instance uniform float dissolve : hint_range(0.0, 1.0) = 0.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float left = noise(at * 9.0) * 0.6 + noise(at * 27.0) * 0.4 - mix(-0.05, 1.0, dissolve);
	if (left < 0.0) {
		discard;
	}
	vec3 bend;
	float open;
	vec3 shine;
	carrion(UV, ALBEDO, METALLIC, ROUGHNESS, bend, open, shine);
	NORMAL_MAP = bend;
	NORMAL_MAP_DEPTH = 1.6;
	AO = open;
	AO_LIGHT_AFFECT = 0.6;
	EMISSION = shine + rim(NORMAL, TANGENT, BINORMAL, VIEW, bend, -VERTEX.z, ALBEDO, METALLIC, ROUGHNESS, open) + edge_color * smoothstep(0.07, 0.0, left) * step(0.001, dissolve) * 1.6;
}
