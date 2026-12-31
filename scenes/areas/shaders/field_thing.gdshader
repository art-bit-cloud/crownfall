shader_type spatial;
// Rocks, walls and the castle by day: their own images, the light of the clouds that pass and a little moss from above.
#include "field.gdshaderinc"

uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_map : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float saturation = 0.8;
uniform float moss = 0.0;
uniform float metal = 0.0;
// Worked stone laid from the three sides over what is much bigger than its image. 0 turns it off.
uniform float stone_scale = 0.0;
uniform sampler2D stone_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_b : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 place;
varying vec3 up;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - field_at;
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 image = texture(color_map, UV).rgb;
	vec3 orm = texture(orm_map, UV).rgb;
	float grey = dot(image, vec3(0.30, 0.59, 0.11));
	vec3 color = mix(vec3(grey), image, saturation) * tint;
	vec3 bump = texture(normal_map, UV).rgb;
	if (stone_scale > 0.0) {
		vec3 q = abs(normalize(up));
		vec2 uv = q.y > max(q.x, q.z) ? place.xz : (q.x > q.z ? place.zy : place.xy);
		vec4 stone = texture(stone_a, vec2(uv.x, -uv.y) * stone_scale);
		color *= mix(1.0, clamp(dot(stone.rgb, vec3(0.33)) * 3.4, 0.45, 1.7), 0.8);
		bump = vec3(clamp(bump.rg + (texture(stone_b, vec2(uv.x, -uv.y) * stone_scale).xy - 0.5) * 0.7, 0.0, 1.0), 1.0);
	}
	float cover = moss * smoothstep(0.40, 0.85, up.y + (grey - 0.3) * 0.6 + (field_noise(place.xz * 3.0) - 0.5) * 0.5);
	color = mix(color, field_grass(place.xz) * (0.6 + grey), cover);
	ALBEDO = color * field_clouds(place.xz) * mix(1.0, 0.62, field_wet);
	NORMAL_MAP = bump;
	ROUGHNESS = mix(max(orm.g, 0.55), max(orm.g, 0.25), metal) * mix(1.0, 0.55, field_wet * smoothstep(-0.2, 0.6, up.y));
	METALLIC = orm.b * metal;
	AO = max(orm.r, 0.4);
	AO_LIGHT_AFFECT = 0.3;
}
