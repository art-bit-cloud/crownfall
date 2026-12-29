shader_type spatial;
// Pines, bushes and ferns of the open field: images with holes, light through the leaves and wind.
render_mode cull_disabled;
#include "field.gdshaderinc"

uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float cut = 0.42;
uniform vec3 tint = vec3(1.0);
uniform float wind = 0.05;

varying vec3 where;
varying float tone;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	tone = field_hash(origin.xz);
	float sway = sin(TIME * 1.1 + origin.x * 0.3 + VERTEX.y * 0.35) + 0.4 * sin(TIME * 2.7 + VERTEX.x * 2.0 + VERTEX.z);
	VERTEX.xz += vec2(1.0, 0.35) * sway * wind * smoothstep(0.0, 6.0, VERTEX.y);
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - field_at;
	NORMAL = normalize(NORMAL + vec3(0.0, 0.6, 0.0));
}

void fragment() {
	vec4 image = texture(color_map, UV);
	float away = length(VERTEX);
	if (image.a < mix(cut, cut * 0.45, smoothstep(20.0, 160.0, away))) {
		discard;
	}
	ALBEDO = image.rgb * tint * mix(0.75, 1.25, tone) * field_clouds(where.xz);
	BACKLIGHT = image.rgb * tint * 0.6;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ROUGHNESS = 0.75;
	SPECULAR = 0.2;
}
