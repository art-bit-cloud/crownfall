shader_type spatial;
// Props with their own complete images: iron is iron and wood is wood, as the images say. What the red of the vertices marks glows like coal.
render_mode cull_back;

#include "night.gdshaderinc"

uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_map : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float saturation = 1.0;
// Rust and dust are not metal: how much of the metal of the image is kept.
uniform float metal = 0.85;
uniform float rough_from = 0.35;
uniform float relief = 1.0;
uniform float moss = 0.0;
// Fine grain that is seen from near, for stone and old wood, and how much the damp of the place shines on it.
uniform float grain = 0.0;
uniform float damp_share = 1.0;
uniform float ember = 0.0;
// The same for wax and glass with a flame behind: an even warm light.
uniform float glass = 0.0;
// Things that stand free open up in front of the lens. Walls do not.
uniform bool opens = true;

varying vec3 place;
varying vec3 side;
varying float tone;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tone = night_hash(floor(MODEL_MATRIX[3].xz * 7.0));
}

void fragment() {
	float dots = screen_dots(FRAGCOORD.xy);
	if (opens && !IN_SHADOW_PASS && (length(VERTEX) < mix(1.0, 2.2, dots) || covers_hero(place, CAMERA_POSITION_WORLD, dots, 0.7, 0.8))) {
		discard;
	}
	vec3 image = texture(color_map, UV).rgb;
	vec3 orm = texture(orm_map, UV).rgb;
	float grey = dot(image, vec3(0.30, 0.59, 0.11));
	vec3 albedo = mix(vec3(grey), image, saturation) * tint * (0.88 + 0.24 * tone);
	vec3 facing = abs(side);
	vec2 flat_ = facing.y > max(facing.x, facing.z) ? place.xz : (facing.x > facing.z ? place.zy : place.xy);
	float speck = night_noise(flat_ * 38.0) * 0.55 + night_noise(flat_ * 91.0) * 0.45;
	float stain = night_noise(flat_ * vec2(5.0, 1.3) + 3.0);
	albedo *= mix(1.0, (0.62 + 0.76 * speck) * (0.72 + 0.5 * stain), grain);
	float cover = moss * smoothstep(0.55, 0.95, side.y + (night_noise(place.xz * 3.1 + place.y) - 0.5) * 0.7);
	albedo = mix(albedo, vec3(0.055, 0.066, 0.036) * (0.5 + grey * 2.0), cover);
	float wet = damp_share * soaked(place) * mix(0.4, 1.0, clamp(side.y, 0.0, 1.0));
	float iron = orm.b * metal * (1.0 - cover);
	float coal = COLOR.r * ember;
	ALBEDO = albedo * mix(1.0, 0.7, wet * (1.0 - iron)) * mix(1.0, 0.35, coal);
	NORMAL_MAP = texture(normal_map, UV).rgb;
	NORMAL_MAP_DEPTH = relief;
	METALLIC = iron * (1.0 - coal);
	ROUGHNESS = mix(mix(min(max(orm.g, rough_from) + (speck - 0.5) * 0.25 * grain, 1.0), 0.95, cover), 0.38, wet * 0.6);
	AO = max(orm.r, 0.35);
	SPECULAR = mix(0.4, 0.16, grain);
	if (coal > 0.01) {
		// the fire lives in the gaps between the coals and breathes slowly
		vec3 at = place * 9.0;
		float breath = night_noise(at.xz + vec2(TIME * 0.16, at.y)) * 0.6 + night_noise(at.xz * 2.7 - vec2(at.y, TIME * 0.35)) * 0.4;
		float gap = 1.0 - smoothstep(0.02, 0.16, grey);
		float heat = coal * smoothstep(0.42, 0.86, breath + gap * 0.26);
		EMISSION = mix(vec3(0.55, 0.035, 0.0), vec3(1.0, 0.30, 0.04), heat) * heat * 1.5;
	}
	EMISSION += vec3(1.0, 0.40, 0.10) * COLOR.r * glass * (0.25 + grey) * 1.3;
}
