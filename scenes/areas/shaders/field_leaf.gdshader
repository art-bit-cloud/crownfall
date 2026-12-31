shader_type spatial;
// Pines, bushes and ferns of the open field: images with holes, light through the leaves and wind.
render_mode cull_disabled;
#include "field.gdshaderinc"

uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float cut = 0.42;
uniform vec3 tint = vec3(1.0);
uniform float wind = 0.05;
// Crowns made of twigs: how much each twig trembles by itself.
uniform float flutter = 0.0;

varying vec3 where;
varying float tone;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	tone = field_hash(origin.xz);
	vec3 spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// the same waves that bend the grass, a little later up there
	float gust = field_gust(spot.xz - field_at.xz);
	float high = smoothstep(0.0, 6.0, VERTEX.y);
	float sway = (gust * 2.2 - 0.4 + 0.35 * sin(TIME * 1.1 + origin.x * 0.3 + VERTEX.y * 0.35)) * wind * high * (1.0 + field_wind * 1.1);
	vec3 push = vec3(FIELD_WAY.x, 0.0, FIELD_WAY.y) * sway;
	float loose = flutter * (0.35 + gust) * (1.0 - UV.y) * high;
	push += vec3(sin(TIME * 5.3 + spot.x * 3.1 + spot.y * 2.0), sin(TIME * 6.1 + spot.z * 3.7) * 0.8, sin(TIME * 4.7 + spot.y * 3.3)) * loose;
	VERTEX += transpose(mat3(MODEL_MATRIX)) * push / dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz);
	where = spot + push - field_at;
	NORMAL = normalize(NORMAL + vec3(0.0, 0.6, 0.0));
}

void fragment() {
	vec4 image = texture(color_map, UV);
	float away = length(VERTEX);
	if (image.a < mix(cut, cut * 0.45, smoothstep(20.0, 160.0, away))) {
		discard;
	}
	// what stands between the lens and the hero opens
	if (!IN_SHADOW_PASS) {
		vec3 here = where + field_at;
		vec3 to_hero = hero_place - CAMERA_POSITION_WORLD;
		float share = clamp(dot(here - CAMERA_POSITION_WORLD, to_hero) / max(dot(to_hero, to_hero), 0.01), 0.0, 1.0);
		float aside = distance(here, CAMERA_POSITION_WORLD + to_hero * share);
		if (share < 0.95 && length(to_hero) < 14.0 && smoothstep(0.7, 1.5, aside) < field_hash(floor(FRAGCOORD.xy))) {
			discard;
		}
	}
	ALBEDO = image.rgb * tint * mix(0.75, 1.25, tone) * field_clouds(where.xz);
	BACKLIGHT = image.rgb * tint * 0.6;
	// the light that goes from leaf to leaf inside a crown, which the shadows do not know
	EMISSION = ALBEDO * 0.16 * step(0.001, flutter);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO *= mix(1.0, 0.70, field_wet);
	ROUGHNESS = mix(0.75, 0.62, field_wet);
	SPECULAR = 0.2;
}
