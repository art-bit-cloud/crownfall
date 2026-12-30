shader_type spatial;
// Sheets of mist between one row of islands and the next: they give the distance. They look at the camera and pass slowly.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
#include "marsh.gdshaderinc"
uniform sampler2D depth_map : hint_depth_texture, filter_nearest;
uniform float thick = 0.5;
varying float number;
varying vec3 way;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	number = center.x * 0.37 + center.z * 0.11;
	way = normalize(vec3(center.x - CAMERA_POSITION_WORLD.x, 0.0, center.z - CAMERA_POSITION_WORLD.z) + vec3(0.0001));
	vec3 side = cross(vec3(0.0, 1.0, 0.0), way);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(center + side * VERTEX.x * length(MODEL_MATRIX[0].xyz) + vec3(0.0, VERTEX.y * length(MODEL_MATRIX[1].xyz), 0.0), 1.0);
}

void fragment() {
	float cloud = marsh_cloud(UV * vec2(6.0, 2.0) + vec2(number + TIME * 0.02, number));
	float shape = smoothstep(0.0, 0.35, UV.x) * smoothstep(1.0, 0.65, UV.x) * smoothstep(0.0, 0.60, UV.y) * smoothstep(1.0, 0.80, UV.y);
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_map, SCREEN_UV).r, 1.0);
	vec4 here = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, FRAGCOORD.z, 1.0);
	float gap = here.z / here.w - behind.z / behind.w;
	float glow = pow(max(dot(normalize(way), normalize(vec3(MARSH_SUN.x, 0.0, MARSH_SUN.z))), 0.0), 3.0);
	ALBEDO = mix(MARSH_HAZE * 1.05, MARSH_GLOW * 0.48, glow * 0.65);
	ALPHA = shape * smoothstep(0.25, 0.70, cloud) * thick * clamp(gap / 14.0, 0.0, 1.0) * smoothstep(14.0, 45.0, -here.z / here.w);
}
