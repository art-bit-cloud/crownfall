shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled, fog_disabled;
// What stays of somebody who left: a body of smoke with a burning edge, that is torn from the feet up and blown back.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.5, 0.18, 1.0);
uniform vec3 blown = vec3(0.0);
uniform float power = 1.0;
uniform float strength = 1.0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float ground_y = 0.0;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 way = vec2(place.x + place.z, place.y);
	float torn = texture(noise, way * 0.42 - vec2(0.0, progress * 0.35)).r * 0.65 + texture(noise, way * 1.3 + vec2(0.3, -progress * 0.6)).r * 0.35;
	float high = clamp((place.y - ground_y) / 2.6, 0.0, 1.0);
	float left = torn + high * 0.30 - progress * 1.15 + 0.12;
	if (left < 0.30) {
		discard;
	}
	float burn = 1.0 - smoothstep(0.30, 0.42, left);
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.4);
	ALBEDO = vec3(0.010, 0.005, 0.020) + tint * (rim * 0.5 + burn * 1.8) * power;
	ALPHA = clamp(0.80 + rim * 0.2 + burn, 0.0, 1.0) * strength * (1.0 - smoothstep(0.75, 1.0, progress));
}
