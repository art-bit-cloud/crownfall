shader_type spatial;
// The stream: clear at its sides, dark in the middle, with small waves that go down with it. UV.x: from side to side, UV.y: metres along it.
render_mode blend_mix, depth_draw_never, cull_disabled;
#include "field.gdshaderinc"

global uniform float field_rain;

uniform sampler2D depth_map : hint_depth_texture, filter_nearest;
uniform vec3 deep_color : source_color = vec3(0.045, 0.075, 0.070);
uniform float speed = 0.9;

varying vec3 place;

float waves(vec2 q) {
	return field_noise(q * vec2(1.6, 0.8) - vec2(0.0, TIME * speed)) * 0.55
		+ field_noise(q * vec2(3.7, 2.1) - vec2(TIME * 0.2, TIME * speed * 1.7)) * 0.30
		+ field_noise(q * vec2(8.0, 5.0) - vec2(0.0, TIME * speed * 2.6)) * 0.15;
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - field_at;
}

void fragment() {
	vec2 q = vec2((UV.x - 0.5) * 9.0, UV.y);
	float here = waves(q);
	float reach = 0.12;
	vec2 slope = vec2(waves(q + vec2(reach, 0.0)) - here, waves(q + vec2(0.0, reach)) - here) / reach;
	float calm = 1.0 - smoothstep(15.0, 70.0, length(VERTEX)) * 0.7;
	slope *= 1.0 + field_wind * 0.9;
	if (field_rain > 0.02 && length(VERTEX) < 22.0) {
		slope += field_rings(place.xz, field_rain) * 1.5 * smoothstep(22.0, 10.0, length(VERTEX));
	}
	NORMAL = normalize(mat3(VIEW_MATRIX) * normalize(vec3(-slope.x * 0.16 * calm, 1.0, -slope.y * 0.16 * calm)));

	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_map, SCREEN_UV).r, 1.0);
	float thick = max(VERTEX.z - behind.z / behind.w, 0.0);
	float shore = smoothstep(0.0, 0.16, thick);
	float foam = smoothstep(0.62, 0.80, here + (1.0 - smoothstep(0.02, 0.30, thick)) * 0.24) * shore;
	ALBEDO = mix(deep_color, vec3(0.40, 0.43, 0.42) * mix(1.0, 0.6, field_cover), foam * 0.5) * field_clouds(place.xz);
	ALPHA = clamp(mix(0.30, 0.90, smoothstep(0.05, 1.5, thick)) * shore + foam * 0.3, 0.0, 1.0);
	ROUGHNESS = mix(0.07, 0.7, foam);
	SPECULAR = 0.6;
}
