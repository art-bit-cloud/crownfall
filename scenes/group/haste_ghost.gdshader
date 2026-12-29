shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// The short image that a fast runner leaves: only his edge, blown by the wind.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(0.30, 0.92, 1.0);
uniform float power = 1.0;
uniform float progress = 0.0;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float edge = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 2.2);
	float torn = textureLod(noise, vec2(place.x + place.z, place.y * 2.2) * 0.35, 1.0).r;
	float left = smoothstep(progress - 0.2, progress + 0.15, torn + 0.15) * (1.0 - progress);
	ALBEDO = tint * (edge * 0.75 + 0.03) * left * power;
}
