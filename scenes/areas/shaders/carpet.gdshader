shader_type spatial;
render_mode cull_disabled;
// An old carpet on uneven stone (art/carpet.py, tools/build_sketches.gd). The mesh is four thin sheets, one over the other: together they are its
// thickness, seen wherever it is torn. COLOR: r how far the cut is (0.5 is the cut, 1.0 is a metre inside), g burnt, b end with a fringe, a sheet (1 is the top).

#include "night.gdshaderinc"

uniform sampler2D map_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D map_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wide = 3.0;

varying vec3 place;

float layers(vec2 p) {
	return night_noise(p) * 0.55 + night_noise(p * 2.7 + 5.0) * 0.30 + night_noise(p * 7.1 + 9.0) * 0.15;
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// On the steps the cloth goes down as well: its own length, not the place, moves the noise.
	vec2 p = vec2(UV.x * wide, UV.y * 4.5);
	float cut = (COLOR.r - 0.5) * 2.0;
	float sheet = COLOR.a;
	float side = min(UV.x, 1.0 - UV.x) * wide;
	float burnt = COLOR.g;
	float under = (1.0 - sheet) * 0.012;

	// What is gone.
	float strand = night_hash(vec2(floor(p.x / 0.011), 3.0));
	float inside;
	if (COLOR.b > 0.5) {
		float knot = abs(fract(p.x / 0.011) - 0.5) * 2.0;
		inside = cut - mix(0.03, 0.17, strand);
		if (cut < 0.17 && (inside < 0.0 || knot > 0.62)) {
			discard;
		}
		inside = 1.0;
	} else {
		float rag = (night_noise(p * 3.1) - 0.5) * 0.30 + (night_noise(p * 11.0) - 0.5) * 0.09 + (night_noise(p * vec2(90.0, 9.0)) - 0.5) * 0.05 * (1.0 - burnt);
		inside = cut + rag;
	}
	float worn_side = 0.045 * smoothstep(0.52, 0.85, night_noise(vec2(p.y * 2.3, step(0.5, UV.x) * 7.0))) + 0.010 * night_noise(vec2(p.y * 60.0, 2.0));
	inside = min(inside, side - worn_side);
	float hole = layers(p * 1.15 + 40.0) + 0.05 * night_noise(p * 40.0);
	inside = min(inside, (0.735 - hole) * 1.2);
	if (inside < -under) {
		discard;
	}

	vec4 a = texture(map_a, UV);
	vec4 b = texture(map_b, UV);
	float grey = dot(a.rgb, vec3(0.30, 0.59, 0.11));
	vec3 albedo = a.rgb;
	// Where everybody walks it lost the color, and the gold on it.
	float path = smoothstep(0.95, 0.15, abs(p.x - wide * 0.5) + (layers(p * 0.7) - 0.5) * 0.9);
	float fade = path * (0.45 + 0.5 * layers(p * 2.3 + 3.0));
	albedo = mix(albedo, vec3(grey) * vec3(1.25, 1.10, 0.98) + 0.008, fade * 0.62);
	// Thin places show the ground threads.
	float thin = smoothstep(0.075, 0.0, inside) * (1.0 - burnt);
	albedo = mix(albedo, vec3(0.085, 0.070, 0.055) * (0.5 + b.a), thin * 0.75);
	// Old water, dirt and ash.
	float stain = smoothstep(0.53, 0.66, layers(p * 0.55 + 17.0));
	float ring = smoothstep(0.03, 0.0, abs(layers(p * 0.55 + 17.0) - 0.545));
	albedo *= 1.0 - 0.48 * stain - 0.20 * ring;
	albedo = mix(albedo, vec3(0.040, 0.036, 0.032), 0.55 * smoothstep(0.42, 0.75, layers(p * 1.6 + 71.0)));
	float ash = smoothstep(0.50, 0.72, night_noise(p * 5.3) * 0.5 + night_noise(p * 23.0) * 0.5) * (0.18 + 0.6 * smoothstep(0.0, 0.7, burnt));
	albedo = mix(albedo, vec3(0.155, 0.150, 0.145), ash * 0.55);
	// Burnt: brown first, then coal, and at the rim what still glows.
	float scorch = burnt * (0.75 + 0.6 * layers(p * 2.0));
	albedo = mix(albedo, albedo * vec3(0.42, 0.30, 0.24), smoothstep(0.10, 0.45, scorch));
	float coal = smoothstep(0.42, 0.16, inside) * step(0.3, burnt);
	albedo = mix(albedo, vec3(0.010, 0.009, 0.009) * (0.6 + b.a), max(coal, smoothstep(0.65, 1.1, scorch)));
	float alive = smoothstep(0.50, 0.85, night_noise(p * 3.3 + TIME * 0.04)) * (0.65 + 0.35 * sin(TIME * 1.3 + p.y * 5.0)) * smoothstep(0.35, 0.75, night_noise(p * 34.0));
	float glow = smoothstep(0.022, 0.0, inside) * smoothstep(0.60, 0.9, burnt) * alive;
	EMISSION = vec3(1.0, 0.16, 0.02) * glow * 0.75;

	if (sheet < 0.99) {
		albedo = mix(vec3(0.050, 0.030, 0.028), vec3(0.008), coal) * (0.5 + 0.9 * night_noise(p * vec2(140.0, 140.0)));
	} else if (!FRONT_FACING) {
		// The back has no drawing, only the ground threads.
		albedo = mix(vec3(0.090, 0.068, 0.050) * (0.45 + b.a), vec3(0.012), max(coal, smoothstep(0.4, 1.0, scorch) * 0.8));
	}
	ALBEDO = albedo;
	NORMAL_MAP = vec3(b.xy, 1.0);
	NORMAL_MAP_DEPTH = mix(0.9, 0.4, coal);
	ROUGHNESS = mix(b.b, 0.97, max(fade, coal));
	SPECULAR = 0.12;
	AO = mix(0.55, 1.0, b.a);
	AO_LIGHT_AFFECT = 0.35;
}
