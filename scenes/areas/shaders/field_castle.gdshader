shader_type spatial;
// The stone of the castle. UV in metres for the laid wall; the cut stones bring their own place in the image.
// COLOR: r how light the stone is, g how high in its wall (0 foot, 1 top), b 1 on cut stone.
#include "field.gdshaderinc"

uniform sampler2D wall_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cut_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cut_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rain_map : filter_linear_mipmap, repeat_enable;
uniform float tile = 2.9;
uniform float relief = 0.055;
uniform vec3 wall_tint = vec3(3.55, 3.60, 3.65);
uniform vec3 cut_tint = vec3(2.0, 2.08, 2.30);

varying vec3 place;
varying vec3 up;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - field_at;
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 color;
	vec4 b;
	vec2 metres = UV;
	bool is_cut = COLOR.b > 0.5;
	if (is_cut) {
		color = texture(cut_a, UV).rgb;
		b = texture(cut_b, UV);
		color = mix(vec3(dot(color, vec3(0.33))), color, 0.42) * cut_tint;
	} else {
		vec2 uv = UV / tile;
		vec2 dx = dFdx(uv);
		vec2 dy = dFdy(uv);
		float far = length(VERTEX);
		// stones that stand out of the mortar, only where one is near enough to see it
		if (far < 26.0) {
			vec3 look = normalize(vec3(dot(-VIEW, TANGENT), dot(-VIEW, BINORMAL), dot(-VIEW, NORMAL)));
			vec2 slide = vec2(look.x, -look.y) / max(-look.z, 0.25) * relief / tile * (1.0 - smoothstep(16.0, 26.0, far));
			float deep = 0.0;
			for (int i = 0; i < 14; i++) {
				if (deep >= 1.0 - textureGrad(wall_a, uv + slide * deep, dx, dy).a) {
					break;
				}
				deep += 1.0 / 14.0;
			}
			uv += slide * deep;
		}
		vec4 a = textureGrad(wall_a, uv, dx, dy);
		b = textureGrad(wall_b, uv, dx, dy);
		color = mix(vec3(dot(a.rgb, vec3(0.33))), a.rgb, 0.42) * wall_tint;
		color *= mix(0.45, 1.0, smoothstep(0.25, 0.75, a.a));
		// the image does not repeat to the eye
		color *= 0.78 + 0.44 * field_noise(metres * 0.37 + 9.0);
		color *= mix(1.0, texture(rain_map, vec2(metres.x * 0.105, 1.0 - COLOR.g)).r * 2.0, 0.75);
	}
	color *= COLOR.r;
	// damp at the foot, and green where the rain stays
	float foot = 1.0 - smoothstep(0.0, 0.16, COLOR.g + (field_noise(place.xz * 1.7 + place.y) - 0.5) * 0.12);
	color *= mix(vec3(1.0), vec3(0.62, 0.66, 0.52), foot);
	float cover = smoothstep(0.55, 0.9, up.y) * smoothstep(0.45, 0.7, field_noise(place.xz * 1.9) * 0.6 + field_noise(place.zx * 6.0) * 0.4);
	color = mix(color, vec3(0.085, 0.095, 0.040), cover * 0.75);
	// the rain runs down the stone in uneven stains
	float soaked = field_wet * mix(0.55, 1.0, field_noise(vec2((place.x + place.z) * 1.1, place.y * 0.16)));
	ALBEDO = color * field_clouds(place.xz) * mix(1.0, 0.42, soaked);
	NORMAL_MAP = vec3(b.r, b.g, 1.0);
	NORMAL_MAP_DEPTH = is_cut ? 1.0 : 1.5;
	ROUGHNESS = clamp(b.b, 0.65, 1.0) * mix(1.0, 0.74, soaked);
	SPECULAR = 0.35;
	AO = b.a;
	AO_LIGHT_AFFECT = 0.35;
}
