shader_type spatial;
// Reeds and grass of the marsh. UV.y goes from the root to the tip; COLOR.r is 1 in the brown heads. The colour of the instance is its tint.
render_mode cull_disabled;
#include "marsh.gdshaderinc"
global uniform vec3 hero_place;
varying vec3 tint;
varying float chance;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	chance = marsh_hash(root.xz * 7.3);
	tint = INSTANCE_CUSTOM.rgb;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float tall = UV.y * UV.y;
	float gust = smoothstep(0.25, 0.80, marsh_noise(root.xz * 0.12 - TIME * vec2(0.55, 0.22)));
	float bend = (0.04 + gust * 0.22 + sin(TIME * (1.7 + chance) + chance * 40.0) * 0.035) * tall;
	at.xz += vec2(0.93, 0.37) * bend * max(at.y - root.y, 0.0);
	vec2 off = root.xz - hero_place.xz;
	float push = smoothstep(0.9, 0.2, length(off)) * step(abs(root.y - hero_place.y + 1.0), 2.0);
	at.xz += normalize(off + 0.001) * push * 0.35 * UV.y;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	// lit as the ground is, so that it does not flicker
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.7));
}

void fragment() {
	vec3 blade = tint * mix(0.16, 1.15, pow(UV.y, 0.9));
	blade = mix(blade, vec3(0.20, 0.135, 0.050), smoothstep(0.75, 1.0, UV.y) * step(0.55, chance) * 0.7);
	ALBEDO = mix(blade, vec3(0.050, 0.026, 0.013), COLOR.r);
	BACKLIGHT = tint * 1.0 * UV.y * (1.0 - COLOR.r);
	ROUGHNESS = 0.75;
	SPECULAR = 0.2;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	AO = mix(0.35, 1.0, smoothstep(0.0, 0.5, UV.y));
	AO_LIGHT_AFFECT = 0.5;
}
