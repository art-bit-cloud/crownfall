shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// One wisp of the living shadow. It is born thick and is eaten by the noise while it rises.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform float strength = 0.72;

varying float age;
varying vec2 own;
varying float depth_here;

void vertex() {
	age = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
	own = vec2(float(INSTANCE_ID) * 0.371, float(INSTANCE_ID) * 0.617);
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 up = normalize(INV_VIEW_MATRIX[1].xyz);
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	mat4 turned = mat4(vec4(right * size, 0.0), vec4(up * size * 1.5, 0.0), vec4(normalize(INV_VIEW_MATRIX[2].xyz) * size, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * turned;
	depth_here = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	vec2 from = (UV - 0.5) * 2.0;
	float round_edge = 1.0 - smoothstep(0.15, 1.0, length(from));
	float grain = texture(noise, UV * 0.34 + own + vec2(0.0, age * 0.22)).r * 0.65 + texture(noise, UV * 0.9 - own + vec2(0.0, age * 0.4)).r * 0.35;
	float body = smoothstep(0.22 + age * 0.30, 0.62 + age * 0.25, grain * (0.45 + round_edge * 0.9));
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_texture, SCREEN_UV).r, 1.0);
	float near = clamp((-behind.z / behind.w - depth_here) / 0.25, 0.0, 1.0);
	// Very close to the lens it would cover the whole picture.
	float far = smoothstep(0.5, 1.4, depth_here);
	ALBEDO = vec3(0.005, 0.005, 0.008);
	ALPHA = body * round_edge * smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.45, 1.0, age)) * strength * near * far;
}
