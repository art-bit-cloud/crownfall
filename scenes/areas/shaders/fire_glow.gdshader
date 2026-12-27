shader_type spatial;
// The halo of a fire that is far: first a dim stain in the dark, that grows and closes on the flame as the hero comes near.
// Close by it is gone, because there the light and the mist are real.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform, fog_disabled;

#include "night.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0, 0.74, 0.50);
uniform float power = 0.085;
uniform vec2 comes = vec2(9.0, 24.0);
uniform vec2 goes = vec2(34.0, 66.0);
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;

varying float shown;
varying float size;

void vertex() {
	vec3 heart = MODEL_MATRIX[3].xyz;
	size = length(MODEL_MATRIX[0].xyz);
	float away = distance(heart, hero_place);
	float beat = 0.92 + 0.08 * sin(TIME * 7.0 + heart.x * 3.0) * sin(TIME * 4.3 + heart.z);
	shown = smoothstep(comes.x, comes.y, away) * (1.0 - smoothstep(goes.x, goes.y, away)) * beat;
	vec4 middle = VIEW_MATRIX * vec4(heart, 1.0);
	VERTEX = middle.xyz + vec3(VERTEX.xy * size, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float far = length(UV * 2.0 - 1.0);
	float soft = max(1.0 - far, 0.0);
	float depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	// no straight cut where it meets a wall or the ground
	float touch = clamp((VERTEX.z - behind.z / behind.w + size * 0.5) / (size * 0.9), 0.0, 1.0);
	ALBEDO = color * power * shown * touch * (pow(soft, 2.5) * 0.45 + pow(soft, 7.0) * 1.6);
}
