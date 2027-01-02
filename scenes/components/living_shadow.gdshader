shader_type spatial;
// A body made of shadow: what was steel and cloth is only a dark shape that flows, torn into smoke near the ground. Only the eyes burn.

// Both sides, as the models ask: the coat is seen from inside too.
render_mode cull_disabled;

#include "rim.gdshaderinc"

uniform sampler2D normal_map : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D glow_map : source_color, hint_default_black, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 eyes : source_color = vec3(0.78, 0.90, 1.0);
uniform float glow = 9.0;
// The ash that runs inside of it.
uniform vec3 ash : source_color = vec3(0.34, 0.36, 0.44);
uniform float ash_power = 0.10;
// Up to this height, in metres from the feet, the body is torn.
uniform float torn_height = 0.95;
instance uniform float dissolve : hint_range(0.0, 1.0) = 0.0;

varying vec3 place;

float smoke(vec3 at, float scale) {
	return texture(noise, vec2(at.x + at.z * 0.7, at.y) * scale + vec2(0.0, -TIME * 0.16)).r * 0.62
			+ texture(noise, vec2(at.z - at.x * 0.6, at.y) * scale * 2.3 + vec2(0.37, -TIME * 0.31)).r * 0.38;
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - NODE_POSITION_WORLD;
}

void fragment() {
	float flow = smoke(place, 0.55);
	float low = 1.0 - smoothstep(0.0, torn_height, place.y);
	float left = flow - low * low * 0.52 - dissolve * 1.1;
	if (left < 0.0) {
		discard;
	}
	vec3 bend = texture(normal_map, UV).rgb;
	// Thin veins where the smoke folds over itself.
	float vein = 1.0 - smoothstep(0.0, 0.035, abs(smoke(place + 3.1, 0.9) - 0.5));
	float torn = (1.0 - smoothstep(0.0, 0.07, left)) * step(0.001, low + dissolve);
	ALBEDO = vec3(0.006, 0.006, 0.009);
	METALLIC = 0.0;
	SPECULAR = 0.12;
	ROUGHNESS = 0.68;
	NORMAL_MAP = bend;
	NORMAL_MAP_DEPTH = 1.3;
	EMISSION = texture(glow_map, UV).rgb * eyes * glow
			+ ash * ash_power * (vein * 0.45 + torn * 0.25)
			+ rim(NORMAL, TANGENT, BINORMAL, VIEW, bend, -VERTEX.z, vec3(0.02, 0.02, 0.03), 0.0, 0.6, 1.0) * (FRONT_FACING ? 0.55 : 0.0);
}
