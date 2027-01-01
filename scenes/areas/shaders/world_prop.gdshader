shader_type spatial;
// The pieces of the open world with a picture of their own: the fallen trunk, the stump, the broken trunk and the boulder.
// No two have quite the same tone, moss gathers a little more on what looks up, and between the lens and the hero they open as the trees do.
#include "field.gdshaderinc"

uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float saturation = 0.9;
uniform float moss = 0.3;
uniform float opens = 1.0;

varying vec3 place;
varying vec3 up;
varying float tone;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - field_at;
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tone = mix(0.80, 1.15, field_hash(MODEL_MATRIX[3].xz * 1.7));
}

void fragment() {
	if (!IN_SHADOW_PASS && opens > 0.0) {
		vec3 here = place + field_at;
		vec3 to_hero = hero_place - CAMERA_POSITION_WORLD;
		float share = clamp(dot(here - CAMERA_POSITION_WORLD, to_hero) / max(dot(to_hero, to_hero), 0.01), 0.0, 1.0);
		if (share < 0.95 && length(to_hero) < 14.0 && smoothstep(0.5, 1.1, distance(here, CAMERA_POSITION_WORLD + to_hero * share)) < field_hash(floor(FRAGCOORD.xy))) {
			discard;
		}
	}
	vec3 image = texture(color_map, UV).rgb;
	float grey = dot(image, vec3(0.30, 0.59, 0.11));
	vec3 color = mix(vec3(grey), image, saturation) * tint * tone;
	float patchy = field_noise(place.xz * 2.3 + place.y) * 0.6 + field_noise(place.xz * 8.0) * 0.4;
	float cover = moss * smoothstep(0.45, 0.90, up.y + (patchy - 0.5) * 0.9);
	color = mix(color, mix(vec3(0.050, 0.072, 0.020), vec3(0.105, 0.120, 0.036), patchy) * (0.5 + 2.5 * grey), cover);
	ALBEDO = color * field_clouds(place.xz) * mix(1.0, 0.58, field_wet);
	NORMAL_MAP = texture(normal_map, UV).rgb;
	ROUGHNESS = mix(0.88, 0.55, field_wet * smoothstep(-0.2, 0.6, up.y));
	SPECULAR = 0.25;
	AO = clamp(0.55 + grey * 3.0, 0.55, 1.0);
	AO_LIGHT_AFFECT = 0.25;
}
