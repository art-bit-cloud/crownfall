shader_type spatial;
// Mud of the circus: a rutted way with puddles, trodden earth and thin grass at the sides, and hills far off.
#include "res://scenes/areas/shaders/night.gdshaderinc"

uniform sampler2D mud_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaf_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaf_b : filter_linear_mipmap_anisotropic, repeat_enable;
// The middle of the flat land, and the round place of the carousel (x, z, radius).
uniform vec2 middle = vec2(4.0, -95.0);
uniform vec3 plaza = vec3(-3.0, -50.0, 11.0);

// Where the land stands in the world.
uniform vec3 origin = vec3(0.0);

varying vec3 place;

// The same as CircusKingdom.lane_x.
float lane_x(float z) {
	float a = max(-z, 0.0);
	return 14.0 * smoothstep(20.0, 150.0, a) + 5.0 * sin(a * 0.06) * smoothstep(0.0, 20.0, a);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origin;
	float far = length(place.xz - middle);
	float hill = night_noise(place.xz * 0.012) * 0.65 + night_noise(place.xz * 0.034) * 0.35;
	VERTEX.y += smoothstep(150.0, 340.0, far) * (8.0 + 46.0 * hill);
	place.y = VERTEX.y;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, -1.0);
}

float way(vec2 p) {
	float off = abs(p.x - lane_x(p.y)) + (night_noise(p * 0.5) - 0.5) * 1.6;
	float lane = 1.0 - smoothstep(2.6, 5.4, off);
	float round_place = 1.0 - smoothstep(plaza.z - 4.0, plaza.z + 1.0, length(p - plaza.xy) + (night_noise(p * 0.4) - 0.5) * 4.0);
	return max(lane, round_place);
}

// Height of the ruts, only for the light and the water.
float rut(vec2 p) {
	float x = p.x - lane_x(p.y) + (night_noise(vec2(p.y * 0.16, 3.0)) - 0.5) * 1.1;
	float a = exp(-pow((abs(x) - 0.95) / 0.20, 2.0));
	float x2 = x + 1.3 * (night_noise(vec2(p.y * 0.07, 11.0)) - 0.5) + 0.7;
	float b = exp(-pow((abs(x2) - 0.95) / 0.16, 2.0)) * 0.6;
	float cut = 0.55 + 0.45 * night_noise(p * vec2(0.8, 0.3));
	return -max(a, b) * cut + 0.35 * night_noise(p * 1.4) + 0.12 * night_noise(p * 5.0);
}

void fragment() {
	vec2 p = place.xz;
	float far = length(CAMERA_POSITION_WORLD - place);
	float path = way(p);
	vec4 a = mix(texture(dirt_a, p * 0.30), texture(mud_a, p * 0.27), smoothstep(0.35, 0.65, night_noise(p * 0.33)));
	vec4 b = mix(texture(dirt_b, p * 0.30), texture(mud_b, p * 0.27), smoothstep(0.35, 0.65, night_noise(p * 0.33)));
	vec3 earth = a.rgb * vec3(1.00, 0.86, 0.70) * 1.45;
	float tuft = night_noise(p * 2.7) * 0.5 + night_noise(p * 7.0) * 0.3 + a.a * 0.3;
	vec4 leaf = texture(leaf_a, p * 0.42);
	vec4 leaf_more = texture(leaf_b, p * 0.42);
	vec3 grass = mix(leaf.rgb * vec3(0.62, 0.60, 0.50), mix(vec3(0.050, 0.052, 0.028), vec3(0.150, 0.136, 0.070), tuft), 0.42);
	float green = (1.0 - path) * smoothstep(0.30, 0.62, tuft + (night_noise(p * 0.21) - 0.45) * 0.7);
	vec3 color = mix(earth * mix(0.80, 1.0, path), grass, green * 0.85);
	float is_near = 1.0 - smoothstep(40.0, 75.0, far);
	float h = rut(p);
	float e = 0.06;
	vec2 lean = vec2(rut(p + vec2(e, 0.0)) - h, rut(p + vec2(0.0, e)) - h) / e * path * is_near;
	float level = path * (0.34 - h - a.a * 0.25 + (night_noise(p * 0.23 + 5.0) - 0.52) * 0.9);
	float wet = smoothstep(-0.10, 0.42, level);
	float pool = smoothstep(0.38, 0.47, level) * is_near;
	color *= mix(1.0, 0.55, wet);
	color = mix(color, vec3(0.012, 0.014, 0.018), pool * 0.9);
	b = mix(b, leaf_more, green);
	vec2 slope = (b.xy * 2.0 - 1.0) + vec2(-lean.x, lean.y) * 0.10 * (1.0 - wet * 0.6);
	vec2 ripple = (vec2(night_noise(p * 4.0 + TIME * 0.3), night_noise(p * 4.0 + 17.0 - TIME * 0.25)) - 0.5) * 0.04;
	slope = mix(slope, ripple, pool);
	NORMAL_MAP = vec3(clamp(slope, -0.95, 0.95) * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.3;
	ALBEDO = color;
	ROUGHNESS = mix(mix(0.94, 0.62, wet * path), 0.15, pool);
	SPECULAR = mix(mix(0.18, 0.26, wet), 0.5, pool);
	AO = mix(b.w, 1.0, pool);
	AO_LIGHT_AFFECT = 0.4;
}
