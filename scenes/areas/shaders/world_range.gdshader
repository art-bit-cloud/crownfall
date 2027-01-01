shader_type spatial;
// The ranges at the end of the sight. The haze between them comes from the air of the moment (OpenWorld tells it), but grows slowly with the
// distance, so that each range is a little paler than the one before it, until the mist or the storm hides them all.
#define OPENS_TO_THE_CROWN
#include "world_mountain.gdshaderinc"

uniform vec3 haze = vec3(0.30, 0.36, 0.42);
// What each metre hides, and the least that is hidden.
uniform float thick = 0.0009;
uniform float least = 0.2;
// The side of the sun is warm and bright, as the mist of the valley is.
// The mist that lies between the ranges, thick at their feet.
uniform float bank = 0.0;
uniform vec3 to_sun = vec3(0.0, 1.0, 0.0);
uniform vec3 glow = vec3(0.0);

void fragment() {
	float bare;
	vec4 more;
	float away = length(VERTEX);
	ALBEDO = mountain(away, bare, more) * field_clouds(place.xz);
	NORMAL_MAP = vec3(more.xy, 1.0);
	NORMAL_MAP_DEPTH = 1.2 * bare;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	// thicker in the low places
	float low = mix(1.35, 0.85, smoothstep(0.0, 420.0, place.y));
	float drift = field_noise(vec2(place.x + place.z, 0.0) * 0.0035 + TIME * 0.006) * 0.6 + field_noise(vec2(place.x - place.z, place.y * 2.0) * 0.011 - TIME * 0.009) * 0.4;
	float lying = bank * smoothstep(mix(60.0, 230.0, drift), 0.0, place.y) * smoothstep(0.15, 0.55, drift + bank * 0.25);
	float sunny = max(dot(normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), to_sun), 0.0);
	// torn mist: paler where it is thick, and the stone seen through its holes
	float torn = (drift - 0.5) * bank;
	FOG = vec4(haze * (1.0 + torn * 0.45 + lying * 0.22) + glow * (pow(sunny, 3.0) * 0.45 + pow(sunny, 14.0) * 0.45), 1.0 - (1.0 - least) * exp(-thick * away * low) * (1.0 - lying * 0.80) * (1.0 - torn * 0.9));
}
