shader_type spatial;
// A pine seen from far: one picture that turns to the camera. INSTANCE_CUSTOM.x: which of the kinds of tree.
render_mode cull_disabled;
#include "field.gdshaderinc"

uniform sampler2D color_map : source_color, filter_linear_mipmap, repeat_disable;
uniform float kinds = 9.0;

varying vec3 tone;
varying vec3 where;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	tone = field_tone(root.xz, 1.0);
	where = root - field_at;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	// for the shadow the camera is the light, and the picture turns to it as well
	vec3 way = INV_VIEW_MATRIX[2].xyz;
	if (PROJECTION_MATRIX[3][3] == 0.0) {
		way = CAMERA_POSITION_WORLD - root;
	}
	way = normalize(vec3(way.x, 0.0, way.z) + vec3(0.0001, 0.0, 0.0));
	vec3 side = cross(vec3(0.0, 1.0, 0.0), way);
	vec3 spot = root + side * VERTEX.x * size.x + vec3(0.0, VERTEX.y * size.y, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(spot, 1.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(spot, 1.0)).xyz;
	NORMAL = normalize(transpose(mat3(MODEL_MATRIX)) * normalize(way * 0.6 + side * VERTEX.x + vec3(0.0, 0.7, 0.0)));
	UV = vec2((UV.x + INSTANCE_CUSTOM.x) / kinds, UV.y);
}

void fragment() {
	vec4 image = texture(color_map, UV);
	if (image.a < 0.35) {
		discard;
	}
	ALBEDO = image.rgb / max(image.a, 0.35) * tone * 0.82 * field_clouds(where.xz) * mix(1.0, 0.72, field_wet);
	BACKLIGHT = ALBEDO * 0.5;
	ROUGHNESS = 0.8;
	SPECULAR = 0.15;
}
