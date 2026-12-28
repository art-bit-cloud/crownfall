shader_type spatial;
// The crater of the crown: burnt earth, with fire breathing in the cracks and stronger near the middle.

#include "night.gdshaderinc"

uniform float radius = 9.0;

uniform sampler2D earth_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_b : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec2 flat_place;

void vertex() {
	flat_place = VERTEX.xz;
}

void fragment() {
	float away = length(flat_place) / radius;
	vec2 p = flat_place * 0.9;
	vec2 bend = vec2(night_noise(p * 0.8), night_noise(p * 0.8 + 31.0)) * 1.6;
	float crack = 1.0 - smoothstep(0.0, 0.11, abs(night_noise(p + bend) - 0.5));
	float fine = 1.0 - smoothstep(0.0, 0.07, abs(night_noise(p * 2.3 + bend + 11.0) - 0.5));
	float breath = 0.7 + 0.3 * sin(TIME * 0.9 + night_noise(p * 0.4) * 9.0);
	float heat = clamp(crack + fine * 0.5, 0.0, 1.0) * smoothstep(1.02, 0.45, away) * breath;
	// burnt earth and gravel, almost black
	float grain = dot(texture(earth_a, flat_place * 0.45).rgb, vec3(0.33));
	ALBEDO = vec3(0.085, 0.072, 0.066) * grain * (0.5 + night_noise(p * 3.0));
	vec2 slope = (texture(earth_b, flat_place * 0.45).xy * 2.0 - 1.0) * 1.3;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz);
	EMISSION = mix(vec3(0.9, 0.10, 0.01), vec3(1.0, 0.42, 0.08), heat) * heat * heat * 3.2;
	ROUGHNESS = 0.95;
	SPECULAR = 0.06;
}
