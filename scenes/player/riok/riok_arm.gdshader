shader_type spatial;
// An arm away from the body: near the shoulder it falls apart into embers, so that no stump is seen.

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
/// The dye of the armor that he wears, the same of plain_dye.gdshader. Black: none.
uniform vec3 cloth_dye : source_color = vec3(0.0);
/// Up to the first tone the dye is whole, and from the second on there is none.
uniform vec2 dyed_tones = vec2(0.10, 0.26);
uniform vec3 hot = vec3(1.0, 0.58, 0.20);
/// How far from the shoulder it is whole, in metres of the arm at its own size.
uniform float torn = 0.36;

const vec3 WEIGHTS = vec3(0.2126, 0.7152, 0.0722);

varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	float cloud = texture(noise, place.xy * 2.3 + place.z * 1.7 + vec2(0.0, TIME * 0.12)).r;
	float whole = length(place) / torn - 0.25 - cloud * 0.75;
	if (whole < 0.0) {
		discard;
	}
	vec3 orm = texture(orm_map, UV).rgb;
	vec3 paint = texture(albedo_map, UV).rgb;
	float light = dot(cloth_dye, WEIGHTS);
	if (light > 0.0) {
		float tone = dot(paint, WEIGHTS);
		paint = mix(paint, cloth_dye / max(light, 0.12) * (tone * 1.2 + 0.006), 0.55 * (1.0 - smoothstep(dyed_tones.x, dyed_tones.y, tone)));
	}
	ALBEDO = paint * smoothstep(-0.1, 0.5, whole);
	NORMAL_MAP = texture(normal_map, UV).rgb;
	AO = orm.r;
	ROUGHNESS = orm.g;
	METALLIC = orm.b;
	EMISSION = hot * (1.0 - smoothstep(0.0, 0.09, whole)) * 2.2;
}
