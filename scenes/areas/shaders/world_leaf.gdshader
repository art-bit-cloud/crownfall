shader_type spatial;
// Trees, bushes, ferns and reeds of the open world. As field_leaf, with more: each plant has its own tone, the inside of a crown is darker
// (the colour of the mesh says it), and the leaves take a little of the light that goes from one to the other.
render_mode cull_disabled;
#include "field.gdshaderinc"

uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float cut = 0.42;
uniform vec3 tint = vec3(1.0);
uniform float wind = 0.05;
uniform float flutter = 0.0;
// How far the tone of a plant may go from the others.
uniform float vary = 1.0;

varying vec3 where;
varying vec3 tone;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	tone = field_tone(origin.xz, vary) * COLOR.rgb;
	vec3 spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = field_gust(spot.xz - field_at.xz);
	float high = smoothstep(0.0, 6.0, spot.y - origin.y);
	float sway = (gust * 2.2 - 0.4 + 0.35 * sin(TIME * 1.1 + origin.x * 0.3 + VERTEX.y * 0.35)) * wind * high * (1.0 + field_wind * 1.1);
	vec3 push = vec3(FIELD_WAY.x, 0.0, FIELD_WAY.y) * sway;
	// low plants bend by themselves
	push += vec3(sin(TIME * 2.3 + spot.x * 1.7), 0.0, sin(TIME * 1.9 + spot.z * 1.9)) * flutter * (0.3 + gust) * max(spot.y - origin.y, 0.0) * (1.0 + field_wind);
	// bushes and ferns open for who passes, shake while they are touched and come back
	if (distance(origin.xz, hero_place.xz) < 14.0 && abs(origin.y - hero_place.y + 1.0) < 2.5) {
		float tall = max(spot.y - origin.y, 0.0);
		float low = smoothstep(2.6, 1.4, tall) * min(tall, 1.0);
		vec2 off = spot.xz - hero_place.xz;
		float here = smoothstep(1.15, 0.25, length(off));
		vec3 trod = field_trod(spot.xz);
		vec2 lean = normalize(off + 0.001) * here + trod.xy * (1.0 - here) * 0.7;
		float touched = max(here, trod.z * 0.7);
		push.xz += (lean * 0.50 + sin(TIME * vec2(15.0, 18.0) + spot.yx * 7.0) * 0.05 * touched) * low;
		push.y -= touched * 0.24 * low;
	}
	VERTEX += transpose(mat3(MODEL_MATRIX)) * push / dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz);
	where = spot + push - field_at;
}

void fragment() {
	vec4 image = texture(color_map, UV);
	float away = length(VERTEX);
	if (image.a < mix(cut, cut * 0.6, smoothstep(20.0, 160.0, away))) {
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
	vec3 color = image.rgb * tint * tone;
	ALBEDO = color * field_clouds(where.xz) * mix(1.0, 0.70, field_wet);
	BACKLIGHT = color * vec3(0.85, 0.80, 0.45);
	EMISSION = color * 0.05;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	// the normals are those of the crown and not of the card: both of its sides look out
	NORMAL = normalize(mix(NORMAL, abs(NORMAL.z) * vec3(0.0, 0.0, 1.0) + vec3(NORMAL.xy, 0.0), 0.7));
	ROUGHNESS = mix(0.75, 0.62, field_wet);
	SPECULAR = mix(0.2, 0.07, field_wet);
}
