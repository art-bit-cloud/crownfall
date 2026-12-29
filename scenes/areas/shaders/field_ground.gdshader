shader_type spatial;
// Ground of the open field: earth and dry leaves close to the lens, and from afar the colour of the grass that covers it.
#include "field.gdshaderinc"

uniform sampler2D soil_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_b : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 place;
varying vec3 up;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - field_at;
	up = NORMAL;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, -1.0);
}

void fragment() {
	vec2 p = place.xz;
	float away = length(VERTEX);
	vec4 mask = texture(mask_map, field_uv(p));
	float outside = step(FIELD_SIZE * 0.5 - 2.0, max(abs(p.x), abs(p.y)));
	mask = mix(mask, vec4(0.0, 0.0, 0.6, 0.0), outside);

	vec4 soil = texture(soil_a, p * 0.42);
	vec4 soil_more = texture(soil_b, p * 0.42);
	vec4 road = mix(texture(road_a, p * 0.34), texture(road_a, p * 0.093 + 0.4), 0.35);
	vec4 road_more = texture(road_b, p * 0.34);

	vec3 grass = field_grass(p);
	// under the blades: earth in the shade, with grass that died
	vec3 under = mix(soil.rgb * 0.55, grass, 0.45);
	// from afar, the tips; and the ground shows the lay of the tufts
	float tuft = field_noise(p * 1.7) * 0.5 + field_noise(p * 0.55) * 0.5;
	vec3 covered = grass * mix(0.82, 1.22, tuft);
	vec3 lawn = mix(under, covered, smoothstep(14.0, 60.0, away));

	vec3 earth = road.rgb * vec3(1.02, 0.94, 0.84);
	float worn = smoothstep(0.22, 0.62, mask.r + (road.a - 0.5) * 0.30 + (field_noise(p * 1.3) - 0.5) * 0.30);
	vec3 color = mix(lawn, earth, worn);
	vec2 slope = mix(soil_more.xy, road_more.xy, worn) * 2.0 - 1.0;
	float rough = mix(max(soil_more.z, 0.8), max(road_more.z, 0.72), worn);
	float occlusion = mix(soil_more.w, road_more.w, worn);

	// steep ground is bare earth
	vec2 wall = abs(up.x) > abs(up.z) ? place.zy : place.xy;
	float steep = smoothstep(0.80, 0.66, up.y) * (1.0 - smoothstep(300.0, 700.0, away));
	color = mix(color, texture(road_a, wall * 0.3).rgb * vec3(1.2, 1.1, 0.95), steep);
	// woods on the hills far away
	float wood = smoothstep(0.56, 0.66, field_noise(p * 0.0062 + 31.0) * 0.7 + field_noise(p * 0.031) * 0.3) * smoothstep(420.0, 620.0, length(p)) * (1.0 - steep);
	color = mix(color, vec3(0.018, 0.030, 0.014) * (0.7 + 0.6 * tuft), wood * 0.85);

	ALBEDO = color * field_clouds(p);
	NORMAL_MAP = vec3(slope * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = mix(1.2, 0.35, smoothstep(10.0, 60.0, away)) ;
	ROUGHNESS = rough;
	SPECULAR = 0.22;
	AO = mix(1.0, occlusion, 0.8);
	AO_LIGHT_AFFECT = 0.3;
}
