shader_type spatial;
// Who wears armour going away in flakes, with a cold ember on the edges, as in death_dissolve.

// Both sides, as the models ask: a cape is seen from inside too.
render_mode cull_disabled;

#include "armour.gdshaderinc"
#include "rim.gdshaderinc"

uniform vec3 edge_color : source_color = vec3(0.25, 0.95, 0.75);
instance uniform float dissolve : hint_range(0.0, 1.0) = 0.0;

varying vec3 at;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float left = noise(at * 9.0) * 0.6 + noise(at * 27.0) * 0.4 - mix(-0.05, 1.0, dissolve);
	if (left < 0.0) {
		discard;
	}
	vec3 bend;
	float open;
	float down;
	vec3 shine;
	armour(UV, UV2, ALBEDO, METALLIC, ROUGHNESS, bend, open, down, shine);
	NORMAL_MAP = bend;
	NORMAL_MAP_DEPTH = 1.6;
	AO = open;
	AO_LIGHT_AFFECT = 0.6;
	RIM = down;
	RIM_TINT = 0.9;
	EMISSION = shine + rim(NORMAL, TANGENT, BINORMAL, VIEW, bend, -VERTEX.z, ALBEDO, METALLIC, ROUGHNESS, open) + edge_color * smoothstep(0.07, 0.0, left) * step(0.001, dissolve) * 1.6;
}
