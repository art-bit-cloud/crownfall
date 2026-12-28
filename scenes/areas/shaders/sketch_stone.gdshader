shader_type spatial;
// Provisional shapes of the new square: stone laid from the three sides of the world, each block with a tone of its own (COLOR).

#include "night.gdshaderinc"

uniform sampler2D map_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D map_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scale = 0.30;
uniform float saturation = 0.45;
uniform vec3 tint = vec3(0.60, 0.61, 0.64);
uniform float moss = 0.35;
uniform float relief = 0.8;

varying vec3 place;
varying vec3 side;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(side);
	vec3 q = abs(n);
	vec2 uv = q.y > max(q.x, q.z) ? place.xz : (q.x > q.z ? place.zy : place.xy);
	uv = vec2(uv.x, -uv.y) * scale;
	vec4 a = texture(map_a, uv);
	vec4 b = texture(map_b, uv);
	float grey = dot(a.rgb, vec3(0.30, 0.59, 0.11));
	float large = night_noise(place.xz * 0.23 + place.y * 0.31);
	vec3 albedo = mix(vec3(grey), a.rgb, saturation) * tint * COLOR.rgb * (0.65 + 0.6 * large);
	float cover = moss * smoothstep(0.55, 0.95, n.y + (a.a - 0.5) * 0.4) * large;
	albedo = mix(albedo, vec3(0.10, 0.115, 0.085) * (0.4 + grey * 1.4), cover);
	float wet = soaked(place) * mix(0.55, 1.0, clamp(n.y, 0.0, 1.0));
	ALBEDO = albedo * mix(1.0, 0.62, wet);
	vec2 slope = (b.xy * 2.0 - 1.0) * relief;
	vec3 bent = q.y > max(q.x, q.z) ? vec3(slope.x, 0.0, slope.y) : (q.x > q.z ? vec3(0.0, slope.y, slope.x) : vec3(slope.x, slope.y, 0.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + bent), 0.0)).xyz);
	ROUGHNESS = mix(max(b.z, 0.65), 0.38, wet * 0.85);
	AO = b.w;
	SPECULAR = mix(0.30, 0.5, wet);
}
