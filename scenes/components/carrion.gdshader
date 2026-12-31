shader_type spatial;
// The dead that walk. carrion_end is the same body going away.

// Both sides, as the models ask: a cape is seen from inside too.
render_mode cull_disabled;

#include "carrion.gdshaderinc"
#include "rim.gdshaderinc"

void fragment() {
	vec3 bend;
	float open;
	vec3 shine;
	carrion(UV, ALBEDO, METALLIC, ROUGHNESS, bend, open, shine);
	NORMAL_MAP = bend;
	NORMAL_MAP_DEPTH = 1.6;
	AO = open;
	AO_LIGHT_AFFECT = 0.6;
	EMISSION = shine + rim(NORMAL, TANGENT, BINORMAL, VIEW, bend, -VERTEX.z, ALBEDO, METALLIC, ROUGHNESS, open);
}
