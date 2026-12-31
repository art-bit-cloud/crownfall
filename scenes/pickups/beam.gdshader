shader_type spatial;
// Column of light: a thin bright thread, soft veils that climb and no hard side. It always turns to the camera, only around the vertical.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 color = vec3(1.0);
uniform float power = 1.0;
uniform float height = 2.0;
uniform float width = 1.0;
// 0 is closed, 1 is complete.
uniform float open = 1.0;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;

varying float depth_here;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec3 look = CAMERA_POSITION_WORLD - foot;
	vec3 side = normalize(vec3(look.z, 0.0, -look.x) + vec3(0.0001, 0.0, 0.0));
	vec3 place = foot + side * VERTEX.x * width + vec3(0.0, (VERTEX.y + 0.5) * height * open, 0.0);
	// Behind the item, never over it.
	place -= normalize(vec3(look.x, 0.0, look.z)) * 0.4;
	vec4 seen = VIEW_MATRIX * vec4(place, 1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = place;
	depth_here = -seen.z;
}

void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float up = 1.0 - UV.y;
	float metres = up * height;
	// The veils sway a little, more the higher they are.
	float sway = (sin(metres * 1.3 - TIME * 1.1) * 0.6 + sin(metres * 2.9 - TIME * 1.9) * 0.4) * 0.07 * min(metres, 1.0);
	float veil = textureLod(noise, vec2((x + sway) * 0.16, metres * 0.045 - TIME * 0.16), 2.5).r;
	float threads = textureLod(noise, vec2((x + sway) * 0.42 + 0.4, metres * 0.022 - TIME * 0.10), 2.0).r;
	float body = exp(-x * x * 7.0) * smoothstep(1.0, 0.6, abs(x));
	float core = exp(-x * x * 260.0) * (0.75 + 0.25 * veil);
	float light = body * (0.10 + 0.55 * smoothstep(0.30, 0.85, veil) * smoothstep(0.25, 0.75, threads)) + core * 0.42;
	// at the very top the difference may be a hair below zero, and that burned white
	float fade = pow(max(1.0 - up, 0.0), 1.7) * smoothstep(0.0, 0.7, metres);
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depth_texture, SCREEN_UV, 0.0).r, 1.0);
	float near = clamp((-behind.z / behind.w - depth_here) / 0.4 + 0.5, 0.0, 1.0);
	ALBEDO = (color + vec3(0.12) * core) * light * power;
	ALPHA = fade * near * open;
}
