shader_type spatial;
// The banner of a house that is gone: torn from below, with holes, moved by the wind.
render_mode cull_disabled;

#include "night.gdshaderinc"

uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float wind = 0.5;
uniform float torn = 0.55;
uniform float seed = 0.0;
uniform vec3 tint = vec3(0.62, 0.56, 0.56);

void vertex() {
	float loose = UV.y * (0.35 + 0.65 * UV.y);
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.7 + seed * 6.0;
	float wave = sin(t - UV.y * 5.0 + UV.x * 1.6) * 0.6 + sin(t * 1.9 - UV.y * 9.0 + at.x) * 0.28;
	VERTEX.z += (wave * 0.36 + 0.55) * loose * wind;
	VERTEX.x += sin(t * 0.7 - UV.y * 3.0) * 0.12 * loose * wind;
	VERTEX.y += loose * loose * 0.30 * wind;
	float slope = cos(t - UV.y * 5.0 + UV.x * 1.6);
	NORMAL = normalize(vec3(-0.25 * slope * loose, 0.5 * slope * loose, 1.0));
}

void fragment() {
	vec2 p = UV * vec2(5.0, 12.0) + seed * 17.0;
	float rough = night_noise(p) * 0.55 + night_noise(p * vec2(4.0, 1.6)) * 0.30 + night_noise(p * 6.0) * 0.15;
	float strips = night_noise(vec2(UV.x * 9.0 + seed * 5.0, seed)) * 0.6 + night_noise(vec2(UV.x * 28.0, seed + 2.0)) * 0.4;
	float low = 1.0 - torn * strips - 0.10 * rough;
	float side = min(UV.x, 1.0 - UV.x) - 0.10 * rough * UV.y;
	float hole = step(0.735, rough) * smoothstep(0.2, 0.5, UV.y);
	if (UV.y > low || side < 0.0 || hole > 0.5) {
		discard;
	}
	vec3 color = texture(color_map, UV * vec2(1.0, 0.98)).rgb * tint;
	float dirt = night_noise(UV * vec2(4.0, 6.0) + seed);
	color *= mix(1.0, 0.35, smoothstep(0.35, 0.9, UV.y * 0.6 + dirt * 0.6));
	ALBEDO = color;
	BACKLIGHT = color * 0.7;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
