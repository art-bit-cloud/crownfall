shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled, fog_disabled;
// A scythe of the dead made of pale light: dark inside, white at the rims, torn away by the noise.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 violet : source_color = vec3(0.50, 0.18, 0.95);
uniform vec3 pale : source_color = vec3(0.95, 0.86, 1.0);
uniform float power = 1.0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 way = vec2(place.x + place.z, place.y);
	float torn = texture(noise, way * 0.42).r * 0.6 + texture(noise, way * 1.3 + 0.3).r * 0.4;
	float left = torn - progress * 1.1 + 0.25;
	if (left < 0.22) {
		discard;
	}
	float burn = (1.0 - smoothstep(0.22, 0.34, left)) * smoothstep(0.0, 0.15, progress);
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.8);
	ALBEDO = violet * 0.22 + (mix(violet, pale, rim) * rim * 1.9 + pale * burn * 2.4) * power;
	ALPHA = clamp(0.55 + rim * 0.45 + burn, 0.0, 1.0) * (1.0 - smoothstep(0.7, 1.0, progress));
}
