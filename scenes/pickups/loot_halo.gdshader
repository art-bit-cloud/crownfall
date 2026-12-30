shader_type spatial;
// Soft light behind the item, with slow rays for the best ones. It stays behind, so the item is never washed out.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 color = vec3(1.0);
uniform float power = 1.0;
uniform float rays = 0.0;
uniform float size = 1.0;
uniform float open = 1.0;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;

varying float depth_here;

void vertex() {
	vec4 middle = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	vec4 place = middle + vec4(VERTEX.xy * size, 0.0, 0.0);
	place.xyz *= 1.0 + 0.45 / max(length(middle.xyz), 0.5);
	depth_here = -place.z;
	MODELVIEW_MATRIX = mat4(1.0);
	VERTEX = place.xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float far = length(p);
	float angle = atan(p.y, p.x) / TAU;
	float a = textureLod(noise, vec2(angle * 2.0 + TIME * 0.012, 0.21), 2.5).r;
	float b = textureLod(noise, vec2(angle * 3.0 - TIME * 0.017, 0.67), 2.5).r;
	float ray = smoothstep(0.22, 0.6, a * b) * pow(max(1.0 - far, 0.0), 1.4) * rays;
	float soft = pow(max(1.0 - far, 0.0), 2.6);
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depth_texture, SCREEN_UV, 0.0).r, 1.0);
	float near = clamp((-behind.z / behind.w - depth_here) / 0.5 + 0.6, 0.0, 1.0);
	ALBEDO = color * (soft * (0.9 + 0.1 * sin(TIME * 2.4)) + ray) * power;
	ALPHA = near * open;
}
