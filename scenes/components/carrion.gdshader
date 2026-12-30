shader_type spatial;
// The dead that walk. carrion_end is the same body going away.

#include "carrion.gdshaderinc"

void fragment() {
	vec3 bend;
	float open;
	carrion(UV, ALBEDO, METALLIC, ROUGHNESS, bend, open);
	NORMAL_MAP = bend;
	NORMAL_MAP_DEPTH = 1.4;
	AO = open;
	AO_LIGHT_AFFECT = 0.45;
}
