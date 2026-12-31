shader_type spatial;
// Ground of the open world. The same as the field where they meet; deeper in, the floor of the wood, bare rock on the steep sides
// and wet gravel along the stream, joined by the height of each image and not by a soft line.
#include "field.gdshaderinc"

uniform sampler2D soil_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_b : filter_linear_mipmap_anisotropic, repeat_enable;
// r: damp, g: under the trees, b: gravel of the stream, a: how green
uniform sampler2D life_map : filter_linear, repeat_disable;
uniform vec4 life_rect = vec4(-256.0, 512.0, 512.0, 512.0);

varying vec3 place;
varying vec3 up;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - field_at;
	up = NORMAL;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, -1.0);
}

// The one that stands higher wins, with a short edge.
float over(float share, float high) {
	return smoothstep(0.35, 0.65, share + (high - 0.5) * 0.55 * (1.0 - abs(share * 2.0 - 1.0)));
}

void fragment() {
	vec2 p = place.xz;
	float away = length(VERTEX);
	vec4 mask = texture(mask_map, field_uv(p));
	vec4 life = mix(vec4(0.0, 0.0, 0.0, 0.5), texture(life_map, (p - life_rect.xy) / life_rect.zw), smoothstep(514.0, 530.0, p.y));

	vec4 soil = texture(soil_a, p * 0.42);
	vec4 soil_more = texture(soil_b, p * 0.42);
	vec4 road = mix(texture(road_a, p * 0.34), texture(road_a, p * 0.093 + 0.4), 0.35);
	vec4 road_more = texture(road_b, p * 0.34);

	vec3 grass = field_lush(field_grass(p), life.a, p);
	vec3 under = mix(soil.rgb * 0.55, grass, 0.45);
	float tuft = field_noise(p * 1.7) * 0.5 + field_noise(p * 0.55) * 0.5;
	vec3 covered = grass * mix(0.82, 1.22, tuft);
	vec3 color = mix(under, covered, smoothstep(14.0, 60.0, away));
	vec4 more = soil_more;
	more.z = max(more.z, 0.8);

	// the floor of the wood: needles and roots, with moss in patches
	vec4 wood = mix(texture(wood_a, p * 0.30), texture(wood_a, p * 0.071 + 0.3), 0.3);
	float shade = over(life.g * mix(0.75, 1.2, tuft), wood.a);
	vec3 floor_color = wood.rgb * vec3(0.62, 0.56, 0.48);
	float moss = smoothstep(0.50, 0.72, field_noise(p * 0.21 + 60.0) * 0.6 + field_noise(p * 0.9) * 0.4);
	floor_color = mix(floor_color, vec3(0.040, 0.058, 0.018) * (0.6 + wood.a), moss * 0.7);
	color = mix(color, floor_color, shade);
	// cushions of moss, in the wood and where the water stays
	float cushion = smoothstep(0.60, 0.72, field_noise(p * 1.1 + 13.0) * 0.55 + field_noise(p * 0.27 + 80.0) * 0.45) * smoothstep(0.55, 0.85, life.a);
	color = mix(color, mix(vec3(0.038, 0.060, 0.014), vec3(0.090, 0.112, 0.028), field_noise(p * 6.0)), cushion * 0.85);
	more = mix(more, texture(wood_b, p * 0.30), shade);

	// gravel, and what the water wets
	vec4 gravel = texture(gravel_a, p * 0.38);
	float stones = over(life.b, gravel.a);
	color = mix(color, gravel.rgb * vec3(0.72, 0.74, 0.74), stones);
	more = mix(more, texture(gravel_b, p * 0.38), stones);

	vec3 earth = road.rgb * mix(vec3(1.02, 0.94, 0.84), vec3(0.74, 0.68, 0.62), life.g);
	float worn = smoothstep(0.22, 0.62, mask.r + (road.a - 0.5) * 0.30 + (field_noise(p * 1.3) - 0.5) * 0.30) * (1.0 - stones);
	color = mix(color, earth, worn);
	more = mix(more, vec4(road_more.xy, max(road_more.z, 0.72), road_more.w), worn);

	// rock from the side that sees it: no stretched image on the cliffs
	vec3 q = pow(abs(up), vec3(6.0));
	q /= q.x + q.y + q.z;
	float steep = smoothstep(0.84, 0.70, up.y + (tuft - 0.5) * 0.10);
	if (steep > 0.01) {
		vec4 rock = texture(rock_a, place.zy * vec2(0.16, -0.16)) * q.x + texture(rock_a, p * 0.16) * q.y + texture(rock_a, place.xy * vec2(0.16, -0.16)) * q.z;
		vec4 rock_more = texture(rock_b, place.zy * vec2(0.16, -0.16)) * q.x + texture(rock_b, p * 0.16) * q.y + texture(rock_b, place.xy * vec2(0.16, -0.16)) * q.z;
		// layers of the old stone, and moss where the rain stays
		// broad stains, so that the image is not seen to repeat
		float stain = texture(rock_a, vec2(place.x + place.z, place.y * 1.6) * 0.021).a;
		vec3 cliff = rock.rgb * mix(0.72, 1.30, stain) * mix(0.62, 1.05, field_noise(vec2(place.y * 0.55 + tuft * 0.8, 3.0))) * vec3(0.80, 0.84, 0.88);
		cliff = mix(cliff, vec3(0.045, 0.060, 0.022), smoothstep(0.62, 0.86, up.y + (rock.a - 0.5) * 0.35) * 0.8);
		float bare = over(steep, rock.a);
		color = mix(color, cliff, bare);
		more = mix(more, rock_more, bare);
	}

	// the rain soaks everything, and stays in the low places of the road
	float puddle = field_wet * worn * smoothstep(0.50, 0.68, field_noise(p * 0.55 + 9.0) * 0.7 + field_noise(p * 1.9) * 0.3) * smoothstep(0.93, 0.985, up.y);
	float shore = life.r * (0.75 + 0.25 * tuft);
	float damp = max(shore, field_wet * 0.62);
	// under the grass it only gets darker: a shine there would look like frost
	float sheen = max(shore, field_wet * mix(0.04, 0.42, worn));
	color *= mix(1.0, 0.42, damp);

	ALBEDO = color * field_clouds(p);
	NORMAL_MAP = vec3((more.xy * 2.0 - 1.0) * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = mix(1.3, 0.4, smoothstep(12.0, 80.0, away)) * (1.0 - puddle * 0.95);
	ROUGHNESS = mix(mix(more.z, more.z * 0.38, sheen), 0.06, puddle);
	SPECULAR = mix(mix(0.22, 0.45, sheen) * (1.0 - field_wet * 0.7 * (1.0 - worn)), 0.6, puddle);
	AO = mix(1.0, more.w, 0.8);
	AO_LIGHT_AFFECT = 0.3;
}
