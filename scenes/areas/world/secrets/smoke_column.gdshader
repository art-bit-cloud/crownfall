shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A column of smoke on one standing sheet that turns to the camera: thin at the foot, wide and torn over the trees, leaning with the wind.

global uniform float field_wind;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 dark : source_color = vec3(0.075, 0.068, 0.072);
uniform vec3 pale : source_color = vec3(0.30, 0.27, 0.26);
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;

void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 away = CAMERA_POSITION_WORLD - middle;
	away.y = 0.0;
	away = normalize(away + vec3(0.0001, 0.0, 0.0));
	vec3 side = cross(vec3(0.0, 1.0, 0.0), away);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(away, 0.0), vec4(middle, 1.0));
}

void fragment() {
	float high = 1.0 - UV.y;
	float at = TIME * 0.055 + seed;
	// it leans more the higher it is, and sways
	float bend = high * high * 0.20 * (1.0 + clamp(field_wind, -0.5, 1.0) * 0.6) + sin(high * 5.0 - TIME * 0.35 + seed) * 0.030 * high;
	float across = (UV.x - 0.36 - bend) * 2.0;
	float big = texture(noise, vec2(across * 0.32 + seed, high * 0.95 - at)).r;
	float small = texture(noise, vec2(across * 0.85 - seed, high * 2.3 - at * 1.9)).r;
	float torn = big * 0.62 + small * 0.38;
	float wide = mix(0.045, 0.50, pow(high, 0.75));
	float edge = abs(across + (big - 0.5) * 0.42 * high) / wide;
	float body = 1.0 - smoothstep(0.35, 1.0, edge + (0.5 - torn) * 0.9);
	float ends = smoothstep(0.0, 0.03, high) * (1.0 - smoothstep(0.45, 0.97, high));
	ALBEDO = mix(dark, pale, clamp(high * 0.65 + (torn - 0.5) * 0.9, 0.0, 1.0));
	// the sheet is never seen from very near
	float near = smoothstep(4.0, 14.0, length(VERTEX));
	ALPHA = clamp(body * ends * strength * near * 0.88, 0.0, 1.0);
}
