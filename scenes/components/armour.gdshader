shader_type spatial;
// Steel, gold, skin and cloth of heroes and bosses. armour_end is the same body going away.

// Both sides, as the models ask: a cape is seen from inside too.
render_mode cull_disabled;

#include "armour.gdshaderinc"
#include "rim.gdshaderinc"

void fragment() {
	vec3 bend;
	float open;
	float down;
	vec3 shine;
	armour(UV, UV2, ALBEDO, METALLIC, ROUGHNESS, bend, open, down, shine);
	NORMAL_MAP = bend;
	NORMAL_MAP_DEPTH = 1.6;
	AO = open;
	AO_LIGHT_AFFECT = 0.6;
	RIM = down;
	RIM_TINT = 0.9;
	EMISSION = shine + rim(NORMAL, TANGENT, BINORMAL, VIEW, bend, -VERTEX.z, ALBEDO, METALLIC, ROUGHNESS, open);
}
