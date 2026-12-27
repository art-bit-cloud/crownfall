shader_type spatial;
// A shaft of moonlight between the trees: a soft strip that lies along the light and turns to the camera.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform, fog_disabled;

#include "night.gdshaderinc"

uniform vec3 color : source_color = vec3(0.55, 0.70, 1.0);
uniform float power = 0.10;
uniform vec3 toward_moon = vec3(-0.5, 0.6, -0.6);
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;

varying float seed;
varying float near;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	seed = night_hash(foot.xz * 3.0);
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 along = normalize(toward_moon);
	vec3 middle = foot + along * UV.y * 12.0;
	vec3 side = normalize(cross(along, middle - CAMERA_POSITION_WORLD));
	vec3 at = middle + side * (UV.x - 0.5) * size * (1.0 + 0.25 * (1.0 - UV.y));
	near = smoothstep(6.5, 13.0, distance(at, CAMERA_POSITION_WORLD)) * (1.0 - smoothstep(34.0, 48.0, distance(foot, CAMERA_POSITION_WORLD)));
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	// thinner shafts inside, that breathe as the branches move
	float threads = 0.45 + 0.55 * night_noise(vec2(UV.x * 7.0 + seed * 40.0, TIME * 0.10 + seed * 9.0));
	float smoke = 0.6 + 0.4 * night_noise(vec2(UV.x * 3.0 + TIME * 0.05, UV.y * 6.0 - TIME * 0.08 + seed * 20.0));
	float depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float touch = clamp((VERTEX.z - behind.z / behind.w) / 1.5, 0.0, 1.0);
	ALBEDO = color * power * across * across * threads * smoke * smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.45, UV.y) * touch * near * (0.5 + seed);
}
