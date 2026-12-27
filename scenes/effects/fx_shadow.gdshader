shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A sheet of 4 x 4 pictures of smoke. Red covers with black, green adds the pale ash of its edge.

uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform float share = 0.0;
uniform float power = 1.6;
uniform float roll = 0.0;
uniform bool faces = true;

varying float depth_here;

vec4 cell(vec2 uv, float index) {
	vec2 corner = vec2(mod(index, 4.0), floor(index / 4.0));
	return textureLod(sheet, (corner + clamp(uv, 0.015, 0.985)) * 0.25, 0.0);
}

void vertex() {
	if (faces) {
		mat4 turned = INV_VIEW_MATRIX;
		float s = sin(roll);
		float c = cos(roll);
		vec3 right = turned[0].xyz * c + turned[1].xyz * s;
		vec3 up = turned[1].xyz * c - turned[0].xyz * s;
		float size = length(MODEL_MATRIX[0].xyz);
		mat4 place = mat4(vec4(right * size, 0.0), vec4(up * size, 0.0), vec4(turned[2].xyz * size, 0.0), MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = VIEW_MATRIX * place;
	}
	depth_here = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	float frame = clamp(share, 0.0, 0.999) * 16.0;
	float index = floor(frame);
	vec2 smoke = mix(cell(UV, index), cell(UV, min(index + 1.0, 15.0)), fract(frame)).rg;
	vec2 edge = abs(UV - 0.5) * 2.0;
	float inside = 1.0 - smoothstep(0.86, 1.0, max(edge.x, edge.y));
	float near = 1.0;
	if (faces) {
		vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_texture, SCREEN_UV).r, 1.0);
		near = clamp((-behind.z / behind.w - depth_here) / 0.35 + 1.0, 0.0, 1.0);
	}
	float seen = inside * near;
	float dark = clamp(smoke.r * 0.94, 0.0, 1.0) * seen;
	ALBEDO = (tint * smoke.g * power * 0.15 + vec3(0.004, 0.004, 0.007) * dark) * seen;
	ALPHA = max(dark, smoke.g * 0.55 * seen);
}
