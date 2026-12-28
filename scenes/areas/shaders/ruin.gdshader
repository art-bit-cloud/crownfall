shader_type spatial;
// Walls of the court cut from one big model: its own image gives the shapes, the stone of the other walls of the court gives the grain that is seen from near.

#include "night.gdshaderinc"

uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_map : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D stone_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scale = 0.34;
uniform vec3 tint = vec3(0.62, 0.64, 0.70);
uniform float moss = 0.35;
// How much is left of the relief of the model, and how strong the grain is.
uniform float own_relief = 0.45;
uniform float relief = 0.9;

varying vec3 place;
varying vec3 side;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(side);
	// Three sides that melt into each other: these stones are round.
	vec3 share = pow(abs(n), vec3(5.0));
	share /= share.x + share.y + share.z;
	vec4 a = texture(stone_a, place.zy * scale * vec2(1.0, -1.0)) * share.x + texture(stone_a, place.xz * scale) * share.y + texture(stone_a, place.xy * scale * vec2(1.0, -1.0)) * share.z;
	vec2 bx = texture(stone_b, place.zy * scale * vec2(1.0, -1.0)).xy * 2.0 - 1.0;
	vec2 by = texture(stone_b, place.xz * scale).xy * 2.0 - 1.0;
	vec2 bz = texture(stone_b, place.xy * scale * vec2(1.0, -1.0)).xy * 2.0 - 1.0;
	vec3 bent = vec3(0.0, bx.y, bx.x) * share.x + vec3(by.x, 0.0, by.y) * share.y + vec3(bz.x, bz.y, 0.0) * share.z;
	float own = dot(texture(color_map, UV).rgb, vec3(0.30, 0.59, 0.11));
	vec3 orm = texture(orm_map, UV).rgb;
	float grey = dot(a.rgb, vec3(0.30, 0.59, 0.11));
	float large = night_noise(place.xz * 0.23 + place.y * 0.31);
	vec3 albedo = mix(vec3(grey), a.rgb, 0.3) * tint * (0.65 + 0.6 * large);
	albedo *= clamp(0.45 + own * 2.1, 0.45, 1.35);
	// rain ran down from the top, and the foot is damp
	albedo *= mix(0.62, 1.0, smoothstep(0.30, 0.62, night_noise(vec2(place.x + place.z, place.y * 0.10) * 1.7)));
	float cover = moss * smoothstep(0.45, 0.9, n.y + (a.a - 0.5) * 0.4) * large;
	ALBEDO = mix(albedo, vec3(0.10, 0.115, 0.085) * (0.4 + grey * 1.4), cover);
	vec3 ts = texture(normal_map, UV).xyz * 2.0 - 1.0;
	vec3 lean = (TANGENT * ts.x + BINORMAL * ts.y) * own_relief;
	NORMAL = normalize(NORMAL + lean + (VIEW_MATRIX * vec4(bent * relief, 0.0)).xyz);
	ROUGHNESS = mix(0.96, 0.80, soaked(place));
	AO = max(orm.r, 0.4);
	SPECULAR = 0.14;
}
