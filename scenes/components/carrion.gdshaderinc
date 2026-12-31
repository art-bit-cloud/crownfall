// What the dead are made of, read from the colors of their paint: old bone, rusted iron, rotten cloth and wet flesh.

#include "wear.gdshaderinc"

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Roughness in green and metal in blue.
uniform sampler2D orm_map : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scratch_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D thread_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// How much of the grey parts is iron. The rest is cloth.
uniform float iron_share = 1.0;
uniform vec3 bone : source_color = vec3(0.72, 0.62, 0.44);
uniform vec3 iron : source_color = vec3(0.66, 0.66, 0.68);
uniform vec3 rust : source_color = vec3(0.40, 0.205, 0.105);
// Fire inside of the body: what is orange in the image burns.
uniform float embers = 0.0;
uniform float lift = 0.0;
uniform sampler2D glow_map : source_color, filter_linear_mipmap, repeat_enable, hint_default_black;
uniform float glow = 0.0;

const vec3 WEIGHTS = vec3(0.2126, 0.7152, 0.0722);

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

void carrion(vec2 uv, out vec3 color, out float metal, out float rough, out vec3 bend, out float open, out vec3 shine) {
	vec3 paint = texture(albedo_map, uv).rgb;
	vec2 orm = texture(orm_map, uv).gb;
	float light = dot(paint, WEIGHTS);
	// Against the paint around it, what is darker is a gap and what is lighter is an edge.
	float relief = clamp(light / max(dot(textureLod(albedo_map, uv, 5.0).rgb, WEIGHTS), 0.004), 0.0, 3.0);
	float gap = 1.0 - smoothstep(0.15, 0.90, relief);
	float edge = smoothstep(1.30, 2.3, relief);
	float high = max(paint.r, max(paint.g, paint.b));
	float warm = (paint.r - paint.b) / max(high, 0.001);
	float green = paint.g / max(paint.r, 0.001);
	float stain = noise(vec3(uv * 34.0, 1.0)) * 0.6 + noise(vec3(uv * 110.0, 5.0)) * 0.4;

	float is_flesh = smoothstep(0.42, 0.26, green) * smoothstep(0.50, 0.70, warm) * smoothstep(0.006, 0.02, high);
	float is_bone = smoothstep(0.13, 0.26, light) * smoothstep(0.62, 0.72, green) * smoothstep(0.12, 0.28, warm);
	float burns = embers * smoothstep(0.80, 0.93, warm) * smoothstep(0.30, 0.60, high);
	is_flesh *= 1.0 - burns;
	is_bone *= 1.0 - burns;
	float grey = 1.0 - smoothstep(0.22, 0.42, warm);
	float is_iron = grey * (1.0 - is_bone) * (1.0 - is_flesh) * iron_share * clamp(smoothstep(0.01, 0.06, orm.y) + edge, 0.0, 1.0);

	// Cloth, leather and hide: dirt in the folds, no shine.
	color = mix(paint, vec3(light) * vec3(1.0, 0.95, 0.84), 0.25) * mix(0.45, 0.90, stain);
	vec2 worn = wear(uv);
	metal = 0.0;
	rough = mix(0.96, 0.62, worn.x * 0.7 * worn.y + edge * 0.3);

	// Damp earth climbed the bone in large stains, and stayed in every crack.
	float earth = smoothstep(0.44, 0.66, noise(vec3(uv * 17.0, 9.0)) * 0.7 + stain * 0.3) * (1.0 - edge * 0.6);
	color = mix(color, bone * mix(vec3(1.0), vec3(0.50, 0.33, 0.18), earth * 0.85) * clamp(light / 0.30, 0.12, 1.25) * mix(vec3(0.42, 0.29, 0.17), vec3(1.0), smoothstep(0.25, 0.65, stain + edge * 0.4)), is_bone);
	rough = mix(rough, mix(0.74, 0.40, smoothstep(0.7, 1.3, relief) * (1.0 - earth)), is_bone);

	float eaten = smoothstep(0.44, 0.62, stain + gap * 0.35 - edge * 0.45);
	color = mix(color, mix(iron * mix(0.45, 1.25, edge), rust * mix(0.45, 1.2, stain), eaten), is_iron);
	metal = mix(metal, mix(0.95, 0.10, eaten), is_iron);
	rough = mix(rough, mix(0.42, 0.95, eaten), is_iron);

	color = mix(color, vec3(0.15, 0.012, 0.010) * clamp(light / 0.05, 0.4, 1.6), is_flesh * 0.8);
	rough = mix(rough, 0.28, is_flesh);

	color *= mix(1.0, 0.30, gap) * mix(0.48, 1.14, worn.x * 0.5 + worn.y * 0.5);
	rough += (0.5 - worn.y) * 0.18;
	rough = clamp(rough + gap * 0.2, 0.2, 1.0);
	vec3 big = texture(normal_map, uv).rgb;
	float hard = clamp(is_iron + is_bone, 0.0, 1.0);
	vec2 fine = mix(texture(thread_map, uv * 22.0).xy, texture(scratch_map, uv * 9.0).xy, hard) - 0.5;
	bend = vec3(big.xy + fine * mix(1.0, 0.8, hard) + vec2(stain - 0.5, 0.5 - stain) * 0.22 * is_iron * eaten, big.z);
	open = 1.0 - gap * 0.75;
	shine = color * lift + texture(glow_map, uv).rgb * glow + paint * burns * 2.4;
}
