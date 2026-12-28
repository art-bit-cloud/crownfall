shader_type spatial;
render_mode cull_disabled;
// The mace: the wood is stiff, the ends of the chain arrive late.

#include "res://scenes/enemies/vharog/vharog_chain.gdshaderinc"

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_map : filter_linear_mipmap;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;

void vertex() {
	VERTEX = chain_turned(VERTEX, UV2);
}

void fragment() {
	vec3 surface = texture(rough_map, UV).rgb;
	ALBEDO = texture(albedo_map, UV).rgb;
	ROUGHNESS = surface.g;
	METALLIC = surface.b;
	NORMAL_MAP = texture(normal_map, UV).rgb;
}
