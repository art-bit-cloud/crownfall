shader_type spatial;
// Morning mist that stays in the valley: soft sheets that look at the camera and pass slowly.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
#include "field.gdshaderinc"

uniform sampler2D depth_map : hint_depth_texture, filter_linear;
uniform vec3 color : source_color = vec3(0.66, 0.74, 0.83);
uniform float thick = 0.5;

varying float number;

void vertex() {
	number = MODEL_MATRIX[3].x * 0.013;
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 way = normalize(vec3(CAMERA_POSITION_WORLD.x - center.x, 0.0, CAMERA_POSITION_WORLD.z - center.z) + vec3(0.0001));
	vec3 side = cross(vec3(0.0, 1.0, 0.0), way);
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(center + side * VERTEX.x * size.x + vec3(0.0, VERTEX.y * size.y, 0.0), 1.0);
}

void fragment() {
	vec2 at = UV * vec2(5.0, 1.6) + vec2(number + TIME * 0.012, number);
	float cloud = field_noise(at) * 0.55 + field_noise(at * 2.3 + 5.0) * 0.30 + field_noise(at * 5.0 - TIME * 0.02) * 0.15;
	float shape = smoothstep(0.0, 0.30, UV.x) * smoothstep(1.0, 0.70, UV.x) * smoothstep(0.0, 0.55, UV.y) * smoothstep(1.0, 0.62, UV.y);
	// it ends softly on the ground and on the pines
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_map, SCREEN_UV).r, 1.0);
	vec4 here = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, FRAGCOORD.z, 1.0);
	float gap = here.z / here.w - behind.z / behind.w;
	float near = smoothstep(25.0, 130.0, -here.z / here.w);
	ALBEDO = color;
	ALPHA = shape * smoothstep(0.22, 0.75, cloud) * thick * clamp(gap / 45.0, 0.0, 1.0) * near;
}
