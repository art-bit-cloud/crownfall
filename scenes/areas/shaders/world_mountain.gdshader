shader_type spatial;
// The walls of the valley, beyond the last step of the hero.
#include "world_mountain.gdshaderinc"

void fragment() {
	float bare;
	vec4 more;
	ALBEDO = mountain(length(VERTEX), bare, more) * field_clouds(place.xz);
	NORMAL_MAP = vec3(more.xy, 1.0);
	NORMAL_MAP_DEPTH = 1.6 * bare;
	ROUGHNESS = mix(0.95, max(more.z, 0.6), bare);
	SPECULAR = 0.2;
}
