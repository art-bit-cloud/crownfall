shader_type spatial;
// The plain material of a model with a dye, for who has no paint of his own (character_paint.gd), as the Ceifador.
// Only the dark parts take it: the pale skin stays as it is, and the light of the cracks changes with the dye.

render_mode cull_disabled;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_map : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D glow_map : source_color, filter_linear_mipmap, repeat_enable, hint_default_black;
uniform float glow = 0.0;
uniform vec3 cloth_dye : source_color = vec3(1.0);
/// Up to the first tone the dye is whole, and from the second on there is none.
uniform vec2 dyed_tones = vec2(0.10, 0.26);

const vec3 WEIGHTS = vec3(0.2126, 0.7152, 0.0722);

void fragment() {
	vec3 paint = texture(albedo_map, UV).rgb;
	vec2 orm = texture(orm_map, UV).gb;
	vec3 light = texture(glow_map, UV).rgb;
	float tone = dot(paint, WEIGHTS);
	vec3 dye = cloth_dye / max(dot(cloth_dye, WEIGHTS), 0.12);
	ALBEDO = mix(paint, dye * (tone * 1.2 + 0.006), 0.55 * (1.0 - smoothstep(dyed_tones.x, dyed_tones.y, tone)));
	METALLIC = orm.y;
	ROUGHNESS = orm.x;
	NORMAL_MAP = texture(normal_map, UV).rgb;
	EMISSION = cloth_dye * max(light.r, max(light.g, light.b)) * glow * 1.4;
}
