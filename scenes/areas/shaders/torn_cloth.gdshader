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
	// The threads of thick wool, that fade out before they are smaller than a pixel, and the creases of a cloth that was rained on.
	vec2 threads = UV * vec2(190.0, 460.0);
	float seen = clamp(1.0 - max(fwidth(threads.x), fwidth(threads.y)) * 0.9, 0.0, 1.0);
	float over = step(0.5, fract(floor(threads.x) * 0.5 + floor(threads.y) * 0.5));
	vec2 bend = cos(threads * 3.14159) * vec2(over, 1.0 - over) * 0.55 * seen;
	float height = abs(sin(threads.x * 3.14159)) * over + abs(sin(threads.y * 3.14159)) * (1.0 - over);
	vec2 c = UV * vec2(7.0, 5.0) + seed * 3.0;
	vec2 crease = vec2(night_noise(c + vec2(0.06, 0.0)) - night_noise(c - vec2(0.06, 0.0)), night_noise(c * 1.6 + vec2(0.0, 0.06)) - night_noise(c * 1.6 - vec2(0.0, 0.06))) * 2.6;
	float soiled = smoothstep(0.35, 0.9, UV.y * 0.6 + dirt * 0.6);
	NORMAL_MAP = vec3(clamp(vec2(0.5) + (bend + crease) * 0.35, 0.0, 1.0), 1.0);
	ALBEDO = color * mix(1.0, 0.55 + 0.75 * height, seen);
	BACKLIGHT = color * 0.55;
	AO = mix(1.0, 0.55 + 0.45 * height, seen) * mix(1.0, 0.75, rough);
	ROUGHNESS = mix(0.86, 0.68, soiled) + 0.14 * dirt;
	SPECULAR = 0.2;
}
