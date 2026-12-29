shader_type spatial;
// Cut stones of art/masonry.py. Each block shows a piece of a scanned rock at its real size (art/pack_field.py): cracked in some, worn by rain in others.
// Vertex color: r = tone of the block, g = soot, b = mortar.
#include "night.gdshaderinc"

uniform sampler2D cracked_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cracked_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D worn_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D worn_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float saturation = 0.72;
uniform vec3 tint = vec3(1.32, 1.36, 1.28);
uniform float relief = 1.5;
uniform vec3 moss_color : source_color = vec3(0.17, 0.20, 0.11);

// Where the furnace is: near it the stones stay dry and bare. The field is 1000 m from the kingdom when it is in the game.
uniform vec3 fire_place = vec3(-1.9, 1.5, -26.5);

varying vec3 place;
varying vec3 side;
varying float foot;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = normalize(mat3(MODEL_MATRIX) * NORMAL);
	foot = place.y - MODEL_MATRIX[3].y;
}

void fragment() {
	// every block has its own place in the photo and its own share of the two rocks
	vec2 own = UV + vec2(COLOR.r * 3.7, COLOR.r * 9.1);
	vec4 cracked = texture(cracked_a, own * 0.95);
	vec4 weathered = texture(worn_a, own * 1.55);
	float kind = clamp((fract(COLOR.r * 13.0) - 0.45) * 4.0 + (cracked.a - weathered.a) * 1.5, 0.0, 1.0);
	vec4 extra = mix(texture(worn_b, own * 1.55), texture(cracked_b, own * 0.95), kind);
	vec3 image = mix(weathered.rgb, cracked.rgb, kind);
	float high = mix(weathered.a, cracked.a, kind);
	float grain = dot(texture(worn_a, UV * 5.3 + 0.21).rgb, vec3(0.33)) / 0.105;
	float large = night_noise(place.xz * 0.8 + place.y * 1.1);
	float small = night_noise(place.xy * 6.0 + place.z * 5.0);
	vec3 albedo = mix(vec3(dot(image, vec3(0.30, 0.59, 0.11))), image, saturation) * tint;
	// one stone is not of the same color as the next
	albedo *= mix(0.48, 1.42, COLOR.r) * mix(vec3(1.12, 1.0, 0.84), vec3(0.92, 1.0, 1.06), fract(COLOR.r * 7.3));
	albedo *= mix(0.85, 1.18, large) * mix(1.0, clamp(grain, 0.5, 1.6), 0.28);
	float rough = clamp(extra.z * 0.45 + 0.50 + (small - 0.5) * 0.12, 0.45, 1.0);

	// water runs down from the joints and leaves dark lines
	float run = smoothstep(0.55, 0.85, night_noise(vec2((place.x + place.z) * 5.0, place.y * 0.35))) * (1.0 - abs(side.y));
	albedo *= 1.0 - 0.38 * run;
	// dirt stays in the cracks
	albedo *= mix(0.55, 1.08, smoothstep(0.05, 0.55, high));
	albedo = mix(albedo, albedo * vec3(0.52, 0.47, 0.42), COLOR.b);

	float cover = smoothstep(0.35, 0.9, side.y * 0.8 + (large - 0.5) * 1.3 + (small - 0.5) * 0.7) * (1.0 - COLOR.g) * 0.85;
	float dry = 1.0 - smoothstep(2.0, 5.5, length(vec3(place.x, place.y, mod(place.z + 500.0, 1000.0) - 500.0) - fire_place));
	cover *= 1.0 - dry;
	albedo = mix(albedo, moss_color * (0.35 + 0.5 * grain * 0.6), cover);
	float splash = smoothstep(0.50, 0.0, foot + (small - 0.5) * 0.45);
	albedo = mix(albedo, vec3(0.050, 0.041, 0.032), splash * 0.7);
	// smoke and years: darker to the ground and in large stains
	albedo *= mix(0.50, 1.0, smoothstep(0.0, 1.5, foot + (large - 0.5) * 1.2)) * mix(0.62, 1.12, smoothstep(0.25, 0.65, night_noise(place.xy * 1.3 + place.z * 1.7 + 9.0)));
	float soot = clamp(COLOR.g * (0.75 + 0.6 * small), 0.0, 1.0);
	albedo = mix(albedo, vec3(0.009, 0.008, 0.0075) * (0.5 + 0.7 * grain), soot * 0.97);

	float wet = soaked(place) * (1.0 - dry) * mix(0.30, 1.0, clamp(side.y, 0.0, 1.0)) * (1.0 - soot) * (1.0 - cover);
	ALBEDO = albedo * mix(1.0, 0.70, wet);
	NORMAL_MAP = vec3(extra.xy, 1.0);
	NORMAL_MAP_DEPTH = relief;
	ROUGHNESS = mix(mix(rough, 0.95, max(cover, soot)), rough * 0.55, wet * 0.7);
	METALLIC = 0.0;
	SPECULAR = 0.4;
	AO = extra.w;
	AO_LIGHT_AFFECT = 0.35;
}
