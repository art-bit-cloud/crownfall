shader_type spatial;
// The body goes away in flakes, with a cold ember on the edges. The paint is the one of the model.

uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_map : hint_default_white, filter_linear_mipmap;
uniform sampler2D metal_map : hint_default_white, filter_linear_mipmap;
uniform vec4 rough_channel = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 metal_channel = vec4(0.0, 0.0, 1.0, 0.0);
uniform bool has_normal = false;
uniform bool uses_vertex_color = false;
uniform float roughness = 0.8;
uniform float metallic = 0.0;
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
	float flake = noise(at * 9.0) * 0.6 + noise(at * 27.0) * 0.4;
	float left = flake - mix(-0.05, 1.0, dissolve);
	if (left < 0.0) {
		discard;
	}
	vec4 paint = texture(albedo_map, UV) * tint;
	ALBEDO = paint.rgb * (uses_vertex_color ? COLOR.rgb : vec3(1.0));
	ROUGHNESS = roughness * dot(texture(rough_map, UV), rough_channel);
	METALLIC = metallic * dot(texture(metal_map, UV), metal_channel);
	if (has_normal) {
		NORMAL_MAP = texture(normal_map, UV).rgb;
	}
	EMISSION = edge_color * smoothstep(0.07, 0.0, left) * step(0.001, dissolve) * 1.6;
}
