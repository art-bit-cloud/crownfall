shader_type spatial;
// Mist seen from afar, lying in the low places of the valley and between its walls: soft sheets that look at the camera and end softly on what they touch.
// Near the hero they are gone. Where the card paints the mist of the air in volume, that one takes their place.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, skip_vertex_transform;
#include "field.gdshaderinc"

uniform sampler2D depth_map : hint_depth_texture, filter_nearest;
uniform vec3 color = vec3(0.4);
uniform float thick = 0.0;
uniform float nearest = 40.0;

varying float number;
varying vec3 seen;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	number = fract(center.x * 0.137 + center.z * 0.071) * 40.0;
	vec3 to_eye = normalize(vec3(CAMERA_POSITION_WORLD.x - center.x, 0.0, CAMERA_POSITION_WORLD.z - center.z) + vec3(0.0001));
	vec3 side = cross(vec3(0.0, 1.0, 0.0), to_eye);
	vec3 at = center + side * VERTEX.x * length(MODEL_MATRIX[0].xyz) + vec3(0.0, VERTEX.y * length(MODEL_MATRIX[1].xyz), 0.0);
	float away = distance(CAMERA_POSITION_WORLD.xz, center.xz);
	// folded when nobody would see it
	at = mix(center, at, step(nearest * 0.7, away) * step(0.004, thick));
	seen = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(seen, 1.0);
}

void fragment() {
	vec2 at = UV * vec2(3.4, 1.3) + vec2(number + TIME * 0.010, number * 0.7);
	float cloud = field_noise(at) * 0.6 + field_noise(at * 2.6 + vec2(5.0 - TIME * 0.016, 5.0)) * 0.4;
	float shape = smoothstep(0.0, 0.34, UV.x) * smoothstep(1.0, 0.66, UV.x) * smoothstep(0.0, 0.62, UV.y) * smoothstep(1.0, 0.70, UV.y);
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_map, SCREEN_UV).r, 1.0);
	float gap = seen.z - behind.z / behind.w;
	ALBEDO = color;
	ALPHA = shape * smoothstep(0.24, 0.70, cloud) * thick * clamp(gap / 14.0, 0.0, 1.0) * smoothstep(nearest, nearest * 2.0, -seen.z);
}
