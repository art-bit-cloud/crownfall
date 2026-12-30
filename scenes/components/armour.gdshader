shader_type spatial;
// What the heroes wear. The paint of the model says only the color, so this reads from it what each part is made of: blackened
// steel, worn gold, heavy cloth, or the rest (feather, leather, skin). Each one takes the light in its own way.
render_mode diffuse_burley, specular_schlick_ggx;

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

const vec3 WEIGHTS = vec3(0.2126, 0.7152, 0.0722);

void fragment() {
	vec3 paint = texture(albedo_map, UV).rgb;
	vec2 orm = texture(orm_map, UV).gb;
	float light = dot(paint, WEIGHTS);
	// Against the paint around it, what is darker is a gap and what is lighter is an edge.
	float around = dot(textureLod(albedo_map, UV, 5.0).rgb, WEIGHTS);
	float relief = clamp(light / max(around, 0.004), 0.0, 3.0);
	float gap = 1.0 - smoothstep(0.15, 0.85, relief);
	float edge = smoothstep(1.35, 2.4, relief);

	float high = max(paint.r, max(paint.g, paint.b));
	float warm = (paint.r - paint.b) / max(high, 0.001);
	float green = paint.g / max(paint.r, 0.001);
	float is_cloth = smoothstep(0.55, 0.35, green) * smoothstep(0.35, 0.60, warm) * smoothstep(0.008, 0.025, high);
	float is_gold = smoothstep(0.48, 0.66, warm) * smoothstep(0.42, 0.55, green) * smoothstep(0.05, 0.14, high) * (1.0 - is_cloth);
	float is_pale = smoothstep(0.26, 0.42, light) * smoothstep(0.62, 0.80, orm.x) * (1.0 - smoothstep(0.35, 0.6, warm));
	float is_steel = (1.0 - is_cloth) * (1.0 - is_gold) * (1.0 - is_pale) * (1.0 - smoothstep(0.35, 0.60, warm));

	vec3 color = paint;
	float metal = orm.y * 0.4;
	float rough = clamp(orm.x, 0.55, 1.0);

	// Steel: nearly black where it was burnt, bare on the edges, with uneven polish.
	float bare = clamp(edge + smoothstep(0.10, 0.34, light) * 0.55, 0.0, 1.0);
	color = mix(color, mix(steel, steel * 0.30 + paint * 0.35, blackened * (1.0 - bare)), is_steel);
	metal = mix(metal, 0.96, is_steel);
	rough = mix(rough, mix(0.56, 0.36, bare) + (orm.x - 0.5) * 0.30, is_steel);

	// The raised borders of the plates were gilded, and the gold is half gone.
	float gilt = is_steel * smoothstep(1.25, 1.9, relief) * smoothstep(0.02, 0.10, light);
	is_gold = max(is_gold, gilt * 0.75);
	color = mix(color, gold * mix(0.40, 1.05, smoothstep(0.05, 0.42, light)), is_gold);
	metal = mix(metal, 1.0, is_gold);
	rough = mix(rough, 0.34, is_gold);

	color = mix(color, cloth * clamp(light / 0.06, 0.30, 1.35), is_cloth);
	metal = mix(metal, 0.0, is_cloth);
	rough = mix(rough, 0.88, is_cloth);

	float metals = clamp(is_steel + is_gold, 0.0, 1.0);
	vec3 fine = mix(texture(thread_map, UV * thread_scale).rgb, texture(scratch_map, UV * scratch_scale).rgb, metals);
	vec3 big = texture(normal_map, UV).rgb;
	NORMAL_MAP = vec3(big.xy + (fine.xy - 0.5) * mix(0.55, 0.65, metals), big.z);
	NORMAL_MAP_DEPTH = 1.35;

	ALBEDO = color * mix(1.0, 0.35, gap);
	METALLIC = metal;
	SPECULAR = 0.5;
	ROUGHNESS = clamp(rough + gap * 0.25, 0.16, 1.0);
	AO = 1.0 - gap * 0.75;
	AO_LIGHT_AFFECT = 0.45;
	// The down of heavy cloth, that catches light on the turn of the fold.
	RIM = is_cloth * 0.18;
	RIM_TINT = 0.9;
}
