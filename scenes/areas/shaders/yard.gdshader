shader_type spatial;
// Flags of the court: the stone of the place with a tone for each slab (COLOR), and at chosen spots a pool, moss, dead leaves or cracks.

#include "night.gdshaderinc"

uniform sampler2D map_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D map_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaves_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scale = 0.30;
uniform float saturation = 0.45;
uniform vec3 tint = vec3(0.60, 0.61, 0.64);
uniform float moss = 0.35;
uniform float relief = 0.8;
// x, z, radius, and what is there: 0 a pool, 1 moss, 2 leaves, 3 cracks.
uniform vec4 spots[28];
uniform int spot_count = 0;

varying vec3 place;
varying vec3 own;
varying vec3 side;

void vertex() {
	own = VERTEX;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// Distance to the nearest edge between irregular cells.
float cracks(vec2 p) {
	p += (vec2(night_noise(p * 2.3), night_noise(p * 2.3 + 9.0)) - 0.5) * 0.7;
	vec2 cell = floor(p);
	float first = 9.0;
	float second = 9.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = cell + vec2(float(i), float(j));
			float d = distance(p, c + vec2(night_hash(c + 3.0), night_hash(c + 17.0)));
			if (d < first) {
				second = first;
				first = d;
			} else {
				second = min(second, d);
			}
		}
	}
	return second - first;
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
	vec4 there = vec4(0.0);
	float ragged = night_noise(own.xz * 1.3) * 0.55 + night_noise(own.xz * 4.1) * 0.30 + night_noise(own.xz * 11.0) * 0.15;
	if (n.y > 0.8) {
		for (int i = 0; i < spot_count; i++) {
			float near = 1.0 - distance(own.xz, spots[i].xy) / spots[i].z;
			float amount = smoothstep(0.0, 0.16, near + (ragged - 0.5) * 0.9);
			there[int(spots[i].w)] = max(there[int(spots[i].w)], amount);
		}
	}
	float cover = max(moss * smoothstep(0.55, 0.95, n.y + (a.a - 0.5) * 0.4) * large, there.y * smoothstep(0.30, 0.62, a.a * 0.45 + ragged * 0.75) * 0.9);
	albedo = mix(albedo, vec3(0.055, 0.064, 0.040) * (0.25 + grey * 2.6), cover * 0.85);
	float split = 0.0;
	if (there.w > 0.0) {
		split = there.w * (1.0 - smoothstep(0.012, 0.045, cracks(own.xz * 1.15)));
		albedo *= 1.0 - 0.85 * split;
	}
	vec3 leaf = texture(leaves_a, own.xz * 0.42).rgb;
	float leaves = there.z * smoothstep(0.42, 0.50, ragged * 0.8 + dot(leaf, vec3(0.33)) * 0.7);
	albedo = mix(albedo, leaf * vec3(0.52, 0.44, 0.38), leaves);
	// water stays in the low places of the stone
	float pool = there.x * smoothstep(0.64, 0.34, a.a * 0.35 + ragged * 0.45) * (1.0 - leaves);
	float wet = soaked(place) * mix(0.55, 1.0, clamp(n.y, 0.0, 1.0));
	wet = max(wet, there.x * 0.8);
	ALBEDO = albedo * mix(1.0, 0.62, wet) * mix(1.0, 0.45, pool);
	vec2 slope = (b.xy * 2.0 - 1.0) * relief * (1.0 - pool);
	vec3 bent = q.y > max(q.x, q.z) ? vec3(slope.x, 0.0, slope.y) : (q.x > q.z ? vec3(0.0, slope.y, slope.x) : vec3(slope.x, slope.y, 0.0));
	vec3 flat_n = mix(n, vec3(0.0, 1.0, 0.0), pool);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(flat_n + bent), 0.0)).xyz);
	ROUGHNESS = mix(mix(max(b.z, 0.65), 0.38, wet * 0.85), 0.05, pool);
	AO = mix(b.w, 1.0, pool);
	SPECULAR = mix(mix(0.30, 0.5, wet), 0.26, pool);
}
