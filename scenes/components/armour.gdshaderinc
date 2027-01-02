// What people wear. The paint of the model says only the color, so this reads from it what each part is made of: blackened
// steel, worn gold, heavy cloth, skin, or the rest (feather, leather). Each one takes the light in its own way.

#include "wear.gdshaderinc"

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Roughness in green and metal in blue.
uniform sampler2D orm_map : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
// Fine marks that repeat: scratches of metal and threads of cloth.
uniform sampler2D scratch_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D thread_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scratch_scale = 9.0;
uniform float thread_scale = 26.0;

uniform vec3 steel : source_color = vec3(0.52, 0.54, 0.58);
uniform vec3 gold : source_color = vec3(0.93, 0.66, 0.30);
uniform vec3 cloth : source_color = vec3(0.33, 0.045, 0.055);
uniform float blackened : hint_range(0.0, 1.0) = 0.80;

// How much of the grey parts is steel, and how much the image of the metal decides it (0 takes all the grey).
uniform float steel_share = 1.0;
uniform float asks_metal = 0.0;
uniform float gold_share = 1.0;
// The raised borders of the plates.
uniform float gilded = 0.75;
// 1 keeps the color that each cloth has in the image, only deeper.
uniform float own_cloth = 0.0;
uniform float skin = 0.0;
// Tone of what is not steel, gold nor cloth.
uniform vec3 shade = vec3(1.0);
// A little light of its own, for dark metal in dark places.
uniform float lift = 0.0;
// A dye over the colors of the model: cloth and leather take one, metal the other. The skin never does.
uniform float dye_share : hint_range(0.0, 1.0) = 0.0;
uniform vec3 cloth_dye : source_color = vec3(1.0);
uniform vec3 metal_dye : source_color = vec3(1.0);
// 1 keeps the gold of the trims out of the dye.
uniform float keeps_gold : hint_range(0.0, 1.0) = 0.0;
// 1 takes the dull grey parts as cloth, for who has coat and plates of the same grey.
uniform float dull_cloth : hint_range(0.0, 1.0) = 0.0;
// 1 takes the place of the stains from the second map, for a paint cut in so many pieces that the stains would end at each cut.
uniform float wear_apart : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D glow_map : source_color, filter_linear_mipmap, repeat_enable, hint_default_black;
uniform float glow = 0.0;

const vec3 WEIGHTS = vec3(0.2126, 0.7152, 0.0722);

void armour(vec2 uv, vec2 body_uv, out vec3 albedo, out float metal, out float rough, out vec3 bend, out float open, out float down, out vec3 shine) {
	vec3 paint = texture(albedo_map, uv).rgb;
	vec2 orm = texture(orm_map, uv).gb;
	float light = dot(paint, WEIGHTS);
	// Against the paint around it, what is darker is a gap and what is lighter is an edge.
	float around = dot(textureLod(albedo_map, uv, 5.0).rgb, WEIGHTS);
	float relief = clamp(light / max(around, 0.004), 0.0, 3.0);
	float gap = 1.0 - smoothstep(0.15, 0.85, relief);
	float edge = smoothstep(1.35, 2.4, relief);

	float high = max(paint.r, max(paint.g, paint.b));
	float warm = (paint.r - paint.b) / max(high, 0.001);
	float green = paint.g / max(paint.r, 0.001);
	float is_cloth = smoothstep(0.55, 0.35, green) * smoothstep(0.35, 0.60, warm) * smoothstep(0.008, 0.025, high);
	float low = min(paint.r, paint.b);
	is_cloth = max(is_cloth, own_cloth * smoothstep(0.75, 0.50, paint.g / max(low, 0.001)) * smoothstep(0.30, 0.50, (high - paint.g) / max(high, 0.001)) * smoothstep(0.008, 0.025, high));
	float is_skin = skin * smoothstep(0.10, 0.20, light) * smoothstep(0.15, 0.30, warm) * smoothstep(0.38, 0.48, green);
	is_cloth *= 1.0 - is_skin;
	float is_gold = gold_share * (1.0 - is_skin) * smoothstep(0.48, 0.66, warm) * smoothstep(0.42, 0.55, green) * smoothstep(0.05, 0.14, high) * (1.0 - is_cloth);
	float is_pale = smoothstep(0.26, 0.42, light) * smoothstep(0.62, 0.80, orm.x) * (1.0 - smoothstep(0.35, 0.6, warm));
	float is_steel = (1.0 - is_cloth) * (1.0 - is_gold) * (1.0 - is_pale) * (1.0 - is_skin) * (1.0 - smoothstep(0.35, 0.60, warm));
	// A clear blue is dyed cloth, not steel.
	is_steel *= 1.0 - own_cloth * smoothstep(0.38, 0.58, (paint.b - paint.r) / max(high, 0.001));
	is_steel *= steel_share * mix(1.0, clamp(smoothstep(0.12, 0.40, orm.y) + edge * 0.6, 0.0, 1.0), asks_metal);

	is_steel *= 1.0 - dull_cloth * smoothstep(0.66, 0.80, orm.x);

	// White hair and pale skin burn out under the moon: the clear tones come down, the dark ones stay.
	vec3 calm = paint / (1.0 + own_cloth * light * 1.6);
	vec2 worn = wear(mix(uv, body_uv, wear_apart));
	// Leather: greasy where it is rubbed, dry and dusty in the rest.
	vec3 color = calm * shade * mix(0.62, 1.12, worn.x * 0.6 + worn.y * 0.4);
	metal = orm.y * 0.4;
	rough = clamp(mix(0.92, 0.44, worn.x * 0.6 + edge * 0.5) + (orm.x - 0.7) * 0.4, 0.38, 1.0);
	// Skin is alive: red and deeper in the folds, damp in some places and with dirt of the road in others.
	// The image has lights painted on the muscles: they come down, or the skin looks molded.
	vec3 flesh = calm / (1.0 + light * 2.2) * 1.25;
	color = mix(color, flesh * mix(vec3(0.62, 0.42, 0.33), vec3(0.88, 0.70, 0.59), smoothstep(0.45, 1.05, relief)) * mix(0.58, 1.08, worn.x * 0.6 + worn.y * 0.4), is_skin);
	metal *= 1.0 - is_skin;
	rough = mix(rough, mix(0.66, 0.36, worn.y * 0.5 + worn.x * 0.5), is_skin);

	// Steel: nearly black where it was burnt, bare on the edges, with uneven polish.
	float bare = clamp(edge + smoothstep(0.10, 0.34, light) * 0.55, 0.0, 1.0);
	color = mix(color, mix(steel, steel * 0.30 + paint * 0.35, blackened * (1.0 - bare)), is_steel);
	metal = mix(metal, 0.96, is_steel);
	color *= mix(1.0, mix(0.66, 1.10, worn.x * 0.55 + worn.y * 0.45), is_steel);
	rough = mix(rough, mix(0.62, 0.27, bare) + (orm.x - 0.5) * 0.30 + (0.5 - worn.x) * 0.26 + (0.5 - worn.y) * 0.14, is_steel);

	// The raised borders of the plates were gilded, and the gold is half gone.
	float gilt = is_steel * smoothstep(1.25, 1.9, relief) * smoothstep(0.02, 0.10, light);
	is_gold = max(is_gold, gilt * gilded);
	color = mix(color, gold * mix(0.40, 1.05, smoothstep(0.05, 0.42, light)), is_gold);
	metal = mix(metal, 1.0, is_gold);
	color *= mix(1.0, mix(0.58, 1.08, worn.x), is_gold);
	rough = mix(rough, mix(0.52, 0.24, worn.x * 0.6 + edge * 0.4), is_gold);

	// Soot and old grease over the metal: there it does not shine at all.
	float soot = (is_steel + is_gold * 0.7) * smoothstep(0.62, 0.20, worn.x * 0.6 + worn.y * 0.4 + edge * 0.35);
	color = mix(color, vec3(0.052, 0.044, 0.038), soot * 0.72);
	metal *= 1.0 - soot * 0.75;
	rough = mix(rough, 0.88, soot);

	// Red loses the blue that the cold light gives back.
	vec3 dyed = pow(paint, vec3(1.3)) * vec3(1.35, 1.2, mix(1.35, 0.75, smoothstep(0.1, 0.5, warm)));
	color = mix(color, mix(cloth * clamp(light / 0.06, 0.30, 1.35), dyed, own_cloth) * mix(0.62, 1.12, worn.x * 0.65 + worn.y * 0.35), is_cloth);
	metal = mix(metal, 0.0, is_cloth);
	rough = mix(rough, 0.88, is_cloth);

	float metals = clamp(is_steel + is_gold, 0.0, 1.0);
	vec3 dye = mix(cloth_dye, metal_dye, metals);
	color = mix(color, dye / max(dot(dye, WEIGHTS), 0.12) * dot(color, WEIGHTS) * mix(0.78, 1.0, metals), dye_share * (1.0 - is_skin) * (1.0 - keeps_gold * is_gold));
	vec3 fine = mix(texture(thread_map, uv * thread_scale).rgb, texture(scratch_map, uv * scratch_scale).rgb, metals);
	vec3 big = texture(normal_map, uv).rgb;
	bend = vec3(big.xy + (fine.xy - 0.5) * mix(0.95, 0.80, metals) * (1.0 - is_skin * 0.45), big.z);
	albedo = color * mix(1.0, 0.35, gap * (1.0 - is_skin * 0.5));
	rough = clamp(rough + gap * 0.25, 0.16, 1.0);
	open = 1.0 - gap * 0.75;
	// The down of heavy cloth, that catches light on the turn of the fold.
	down = is_cloth * 0.18;
	shine = paint * mix(shade, vec3(0.6), metals) * (1.0 - gap * 0.6) * lift + texture(glow_map, uv).rgb * glow;
}
