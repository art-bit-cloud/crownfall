shader_type spatial;
// Needles, ferns, bushes and cloth: images with holes, light from both sides, wind, and no leaf in front of the hero.
render_mode cull_disabled;

#include "night.gdshaderinc"

uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float cut = 0.42;
uniform float saturation = 0.6;
uniform vec3 tint = vec3(0.86, 0.96, 1.05);
uniform float wind = 0.06;
// Cloth hangs from the top of the image; plants hold by the bottom.
uniform bool hangs = false;
uniform float glow_through = 0.35;

varying float tone;
varying vec3 place;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	place = at;
	tone = night_hash(origin.xz * 7.0);
	float loose = hangs ? UV.y * UV.y : clamp(VERTEX.y * 0.25, 0.0, 1.5);
	float gust = sin(TIME * 1.1 + at.x * 0.35 + at.z * 0.28) + 0.5 * sin(TIME * 2.3 + at.x * 0.9 + at.y * 1.3);
	VERTEX += vec3(gust * 0.7, 0.0, gust) * wind * loose;
	if (!hangs) {
		// A crown of leaves takes the light as one round thing, not as a thousand flat cards.
		vec3 round = normalize(vec3(VERTEX.x, length(VERTEX.xz) * 0.6 + 0.4, VERTEX.z));
		NORMAL = normalize(mix(NORMAL, round, 0.55));
	}
}

void fragment() {
	vec4 image = texture(color_map, UV);
	if (image.a < cut) {
		discard;
	}
	if (!IN_SHADOW_PASS) {
		float dots = screen_dots(FRAGCOORD.xy);
		if (length(VERTEX) < (hangs ? mix(0.8, 2.6, dots) : mix(2.2, 5.0, dots)) || covers_hero(place, CAMERA_POSITION_WORLD, dots, 1.9, -0.6)) {
			discard;
		}
	}
	float grey = dot(image.rgb, vec3(0.30, 0.59, 0.11));
	vec3 albedo = mix(vec3(grey), image.rgb, hangs ? saturation : min(saturation, 0.6) * 0.72) * tint;
	if (!hangs) {
		// Each plant has its own green: from cold pine to old moss.
		vec3 green = mix(vec3(0.80, 0.98, 0.86), vec3(1.08, 1.02, 0.74), tone * 0.7 + 0.3 * night_noise(place.xz * 0.6 + place.y));
		albedo = (min(albedo * 1.7, vec3(0.13, 0.15, 0.13)) + vec3(0.012, 0.018, 0.013)) * green;
	}
	ALBEDO = albedo * (0.80 + 0.4 * tone);
	BACKLIGHT = ALBEDO * (hangs ? glow_through : glow_through * 1.4);
	ROUGHNESS = hangs ? 0.9 : 0.62;
	SPECULAR = 0.25;
}
