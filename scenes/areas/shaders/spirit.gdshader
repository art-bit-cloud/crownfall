shader_type spatial;
render_mode blend_mix, unshaded, cull_back, depth_draw_always, shadows_disabled, fog_disabled;
// The spirit of somebody of the old guard: cold light on the edges, a body that is almost not there and thin smoke that goes up.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.45, 0.78, 1.0);
uniform float strength = 1.0;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 way = vec2(place.x + place.z, place.y);
	float smoke = texture(noise, way * 0.55 - vec2(0.0, TIME * 0.16)).r * 0.6 + texture(noise, way * 1.6 - vec2(0.1, TIME * 0.31)).r * 0.4;
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.7);
	float lit = 0.5 + 0.5 * dot(normalize(NORMAL), normalize(vec3(0.3, 0.8, 0.5)));
	ALBEDO = tint * (0.22 + lit * 0.55 + rim * 1.9 + smoke * 0.35);
	ALPHA = clamp(0.42 + rim * 0.55 + (smoke - 0.5) * 0.5, 0.0, 0.95) * strength;
}
