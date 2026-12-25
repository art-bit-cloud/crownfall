shader_type spatial;
// Things of the map with their own images. Brings all sources to one palette, with moss on top and small differences of tone.
render_mode cull_back;

uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_map : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float saturation = 0.45;
uniform vec3 tint = vec3(0.86, 0.94, 1.06);
uniform float moss = 0.0;
uniform float metal = 0.0;
uniform vec3 moss_color : source_color = vec3(0.17, 0.20, 0.13);
uniform float glow = 0.0;
// Things that stand free open up in front of the lens. Walls do not.
uniform bool opens = true;

varying float tone;
varying vec3 world_up;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	tone = fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453);
	world_up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float dots = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (opens && length(VERTEX) < mix(1.6, 3.4, dots)) {
		discard;
	}
	vec4 image = texture(color_map, UV);
	float grey = dot(image.rgb, vec3(0.30, 0.59, 0.11));
	vec3 albedo = mix(vec3(grey), image.rgb, saturation) * tint * (0.82 + 0.34 * tone);
	vec3 orm = texture(orm_map, UV).rgb;
	float cover = moss * smoothstep(0.45, 0.85, world_up.y + (grey - 0.3) * 0.5);
	albedo = mix(albedo, moss_color * (0.5 + grey), cover);
	ALBEDO = albedo;
	// the glass of a lantern: its warm and bright part
	EMISSION = vec3(1.0, 0.62, 0.28) * glow * 2.2 * smoothstep(0.35, 0.7, grey);
	NORMAL_MAP = texture(normal_map, UV).rgb;
	ROUGHNESS = mix(mix(max(orm.g, 0.88), orm.g, metal), 0.95, cover);
	METALLIC = orm.b * metal * (1.0 - cover);
	AO = orm.r;
	SPECULAR = 0.25;
}
