shader_type spatial;
// One tongue of a great fire: a standing card that always faces the lens. Several of them at different depths make the volume.
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform, fog_disabled;

#include "night.gdshaderinc"

uniform float power = 1.0;
uniform sampler2D depth_texture : hint_depth_texture, filter_linear;

varying float seed;

void vertex() {
	vec3 heart = MODEL_MATRIX[3].xyz;
	seed = fract(sin(dot(heart.xz, vec2(12.9898, 78.233))) * 43758.5453) * 40.0;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD - heart));
	vec3 at = heart + side * VERTEX.x * length(MODEL_MATRIX[0].xyz) + vec3(0.0, VERTEX.y * length(MODEL_MATRIX[1].xyz), 0.0);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

float fbm(vec2 p) {
	return night_noise(p) * 0.55 + night_noise(p * 2.1 + 7.0) * 0.29 + night_noise(p * 4.3 + 19.0) * 0.16;
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float y = 1.0 - UV.y;
	float t = TIME * (0.85 + 0.25 * fract(seed));
	// the whole tongue sways, and the more the higher
	x += (fbm(vec2(seed, y * 1.3 - t * 0.75)) - 0.5) * 0.85 * y;
	float grain = fbm(vec2(x * 2.6 + seed, y * 2.3 - t * 1.5));
	float fine = fbm(vec2(x * 6.5 - seed, y * 4.6 - t * 2.4));
	float wide = mix(0.62, 0.10, pow(y, 0.75)) * smoothstep(-0.05, 0.12, y);
	float body = 1.0 - abs(x) / wide;
	float heat = body * 0.75 + (grain - 0.5) * 2.1 + (fine - 0.5) * 0.9 - y * 0.55 + 0.12;
	// nothing reaches the edges of the card, whatever the wind does
	float rim = abs(UV.x * 2.0 - 1.0);
	heat -= 1.6 * pow(smoothstep(0.45, 1.0, rim), 1.5) + 1.5 * pow(smoothstep(0.55, 1.0, y), 1.5);
	heat *= smoothstep(1.0, 0.85, rim) * smoothstep(1.0, 0.85, y);
	heat = clamp(heat, 0.0, 1.4);
	// the empty sky has no depth at all, and would cut the flame
	float depth = max(textureLod(depth_texture, SCREEN_UV, 0.0).r, 0.00005);
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float soft = clamp((VERTEX.z - behind.z / behind.w) / 1.6, 0.0, 1.0) * smoothstep(0.6, 3.0, -VERTEX.z);
	vec3 color = mix(vec3(0.55, 0.045, 0.004), vec3(1.0, 0.24, 0.025), smoothstep(0.05, 0.45, heat));
	color = mix(color, vec3(1.0, 0.42, 0.09), smoothstep(0.6, 1.3, heat));
	float cover = smoothstep(0.02, 0.42, heat) * soft;
	ALBEDO = color * cover * power * (0.55 + heat * 0.55);
	ALPHA = cover * 0.72;
}
