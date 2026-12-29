shader_type spatial;
// One tongue of a great fire: a standing card that always faces the lens. Several of them at different depths make the volume.
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform, fog_disabled;

#include "fire.gdshaderinc"

uniform float power = 1.0;
uniform sampler2D depth_texture : hint_depth_texture, filter_linear;

varying float seed;

void vertex() {
	vec3 heart = MODEL_MATRIX[3].xyz;
	seed = fract(sin(dot(heart.xz, vec2(12.9898, 78.233))) * 43758.5453) * 40.0;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD - heart));
	vec3 at = heart + side * VERTEX.x * length(MODEL_MATRIX[0].xyz) + vec3(0.0, VERTEX.y * 1.4 * length(MODEL_MATRIX[1].xyz), 0.0);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	// the empty sky has no depth at all, and would cut the flame
	float depth = max(textureLod(depth_texture, SCREEN_UV, 0.0).r, 0.00005);
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float soft = clamp((VERTEX.z - behind.z / behind.w) / 1.6, 0.0, 1.0) * smoothstep(0.6, 3.0, -VERTEX.z);
	// a great fire moves slower than a small one
	vec4 fire = burn(vec2(fract(seed * 1.7) > 0.5 ? UV.x : 1.0 - UV.x, UV.y), TIME * (15.0 + 4.0 * fract(seed)) + seed * 9.0);
	ALBEDO = fire.rgb * soft * power;
	ALPHA = fire.a * soft * 0.68;
}
