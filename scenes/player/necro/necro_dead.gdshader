shader_type spatial;
// The dead of the Necromante: the paint of the model with green fire on the edges. They come apart in flakes, and burst in pieces.

uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool has_normal = false;
uniform bool uses_vertex_color = false;
uniform float roughness = 0.8;
uniform vec3 fire = vec3(0.10, 1.0, 0.42);
uniform float rim = 1.0;
// Metres of a flake.
uniform float grain = 0.11;
instance uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
instance uniform float burst = 0.0;
instance uniform float heat = 0.0;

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
	at = VERTEX;
	if (burst > 0.0) {
		vec3 piece = floor(VERTEX / (grain * 1.4));
		vec3 way = vec3(hash(piece), hash(piece + 7.3), hash(piece + 3.1)) * 2.0 - 1.0;
		vec3 out_way = vec3(VERTEX.x, 0.0, VERTEX.z);
		VERTEX += (way * 0.6 + out_way * 1.6 + vec3(0.0, 0.5, 0.0)) * burst * (0.5 + hash(piece + 1.7)) * grain * 9.0;
		VERTEX.y -= burst * burst * grain * 7.0;
	}
}

void fragment() {
	float flake = noise(at / grain) * 0.6 + noise(at * 3.0 / grain) * 0.4;
	float left = flake - mix(-0.05, 1.0, dissolve);
	if (left < 0.0) {
		discard;
	}
	vec4 paint = texture(albedo_map, UV) * tint;
	ALBEDO = paint.rgb * (uses_vertex_color ? COLOR.rgb : vec3(1.0)) * (0.72 + 0.4 * noise(at * 2.2 / grain));
	ROUGHNESS = roughness;
	if (has_normal) {
		NORMAL_MAP = texture(normal_map, UV).rgb;
	}
	float side = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	// thin cracks of fire, only in patches
	float veins = smoothstep(0.035, 0.0, abs(noise(at * 0.7 / grain) - 0.5)) * smoothstep(0.42, 0.62, noise(at * 0.35 / grain + 9.0)) * heat;
	EMISSION = fire * (side * rim * 0.9 + veins * 2.6 + smoothstep(0.09, 0.0, left) * step(0.001, dissolve) * 2.4);
}
