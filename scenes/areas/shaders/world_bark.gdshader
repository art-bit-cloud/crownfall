shader_type spatial;
// Trunks, roots and fallen wood of the open world. The colour of the mesh gives the kind of wood, and its alpha how much moss it carries:
// moss grows at the foot, on the side without sun and on what lies on the ground.
#include "field.gdshaderinc"

uniform sampler2D bark_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_b : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 place;
varying vec3 up;
varying float over_ground;
varying vec3 tone;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	place = spot - field_at;
	over_ground = spot.y - origin.y;
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tone = COLOR.rgb * mix(0.8, 1.2, field_hash(origin.xz * 1.7));
}

void fragment() {
	vec4 bark = texture(bark_a, UV);
	vec4 more = texture(bark_b, UV);
	float grain = clamp(dot(bark.rgb, vec3(0.33)) * 3.2, 0.25, 1.6);
	vec3 color = tone * 0.42 * grain;
	// between the lens and the hero the wood opens as the leaves do
	if (!IN_SHADOW_PASS) {
		vec3 here = place + field_at;
		vec3 to_hero = hero_place - CAMERA_POSITION_WORLD;
		float share = clamp(dot(here - CAMERA_POSITION_WORLD, to_hero) / max(dot(to_hero, to_hero), 0.01), 0.0, 1.0);
		if (share < 0.95 && length(to_hero) < 14.0 && smoothstep(0.5, 1.1, distance(here, CAMERA_POSITION_WORLD + to_hero * share)) < field_hash(floor(FRAGCOORD.xy))) {
			discard;
		}
	}
	float patchy = field_noise(vec2(place.x + place.z, place.y) * 2.6) * 0.6 + field_noise(place.xz * 7.0) * 0.4;
	float wants = up.y * 0.75 + smoothstep(1.6, 0.1, over_ground) * 0.55 + dot(up.xz, vec2(-0.4, 0.5)) * 0.35;
	float moss = COLOR.a * smoothstep(0.30, 0.75, wants + (patchy - 0.5) * 0.9 + (1.0 - grain) * 0.15);
	color = mix(color, mix(vec3(0.050, 0.072, 0.020), vec3(0.105, 0.120, 0.036), patchy) * (0.6 + 0.5 * grain), moss);
	ALBEDO = color * field_clouds(place.xz) * mix(1.0, 0.58, field_wet);
	NORMAL_MAP = vec3(more.xy, 1.0);
	NORMAL_MAP_DEPTH = mix(1.4, 0.5, moss);
	ROUGHNESS = mix(0.88, 0.6, field_wet);
	SPECULAR = 0.25;
	AO = mix(0.55, 1.0, smoothstep(0.0, 0.5, over_ground)) * mix(0.6, 1.0, clamp(grain, 0.0, 1.0));
	AO_LIGHT_AFFECT = 0.3;
}
