shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A bell of bronze around a body: it falls from above, its engraved bands stay lit, each blow makes the metal wave, and it cracks.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0, 0.72, 0.32);
/// From 0 to 1: it falls and lands.
uniform float birth = 1.0;
/// How much is seen while nothing happens.
uniform float calm = 0.0;
/// The light of a blow, and where it came from (radians).
uniform float flash = 0.0;
uniform float struck = 0.0;
/// Share that is gone.
uniform float broken = 0.0;
/// From 0 to 1: the time is over and it goes up as light.
uniform float undone = 0.0;
uniform float power = 1.0;

varying float ahead;
varying float near_blow;

void vertex() {
	float around = UV.x * TAU;
	near_blow = max(cos(around - struck), 0.0);
	near_blow *= near_blow;
	// The lip waves as the one of a struck bell: four bellies that change place.
	float landed = birth < 1.0 ? smoothstep(0.55, 0.62, birth) * (1.0 - birth) * 2.2 : 0.0;
	float wave = (flash + landed) * cos((around - struck) * 4.0) * sin(TIME * 62.0) * 0.055 * UV.y;
	VERTEX += normalize(vec3(NORMAL.x, 0.0001, NORMAL.z)) * (wave - flash * near_blow * 0.07);
	float fall = clamp(birth / 0.58, 0.0, 1.0);
	VERTEX.y += (1.0 - fall * fall) * 2.6;
	float squash = landed * 0.10;
	VERTEX.y *= 1.0 - squash;
	VERTEX.xz *= 1.0 + squash * 0.5 + undone * 0.12;
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	ahead = smoothstep(-0.1, 0.8, dot(normalize(vec2(sin(around), cos(around))), normalize(eye.xz)));
}

float cell_line(vec2 p) {
	vec2 base = floor(p);
	vec2 f = fract(p);
	float one = 8.0;
	float two = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 h = base + g;
			vec2 o = fract(sin(vec2(dot(h, vec2(127.1, 311.7)), dot(h, vec2(269.5, 183.3)))) * 43758.5453);
			float d = length(g + o - f);
			if (d < one) { two = one; one = d; } else if (d < two) { two = d; }
		}
	}
	return two - one;
}

float band(float y, float where, float half_wide, float soft) {
	return 1.0 - smoothstep(half_wide, half_wide + soft, abs(y - where));
}

void fragment() {
	float y = UV.y;
	float soft = max(fwidth(y) * 1.4, 0.002);
	float bands = band(y, 0.175, 0.005, soft) + band(y, 0.200, 0.003, soft) + band(y, 0.700, 0.004, soft) + band(y, 0.860, 0.006, soft) + band(y, 0.890, 0.003, soft);
	// Between two bands goes a row of flames of candles, cut in the metal.
	vec2 mark = vec2(fract(UV.x * 18.0) * 2.0 - 1.0, clamp((y - 0.715) / 0.13, 0.0, 1.0));
	float inside = step(0.715, y) * step(y, 0.845);
	float flame = sin(pow(mark.y, 1.6) * PI) * 0.62;
	float cut = inside * (1.0 - smoothstep(0.05, 0.16, abs(abs(mark.x) - flame)));
	float lip = smoothstep(0.955, 0.985, y);
	float grain = texture(noise, UV * vec2(3.0, 1.2)).r;

	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float rim = pow(1.0 - facing, 2.4);
	float shine = pow(0.5 + 0.5 * sin(UV.x * TAU * 2.0 + y * 3.0 + TIME * 0.9), 12.0);

	float fresh = birth < 1.0 ? 1.0 : 0.0;
	// In front of the body it steps aside.
	float hold = calm * mix(1.0, 0.55, ahead);
	float awake = max(max(fresh, hold), flash * (0.35 + 0.65 * near_blow));

	float crack = 0.0;
	if (broken > 0.0) {
		vec2 p = vec2(UV.x * 9.0, y * 4.4);
		float line = cell_line(p);
		float from = abs(fract(UV.x - struck / TAU + 0.5) - 0.5) * 2.0;
		crack = (1.0 - smoothstep(0.02, 0.08, line)) * (1.0 - smoothstep(broken * 1.4, broken * 1.4 + 0.2, from + abs(y - 0.55) * 0.5));
	}
	float left = 1.0;
	float burn = 0.0;
	if (undone > 0.0) {
		float eaten = grain * 0.5 + (1.0 - y) * 0.5 - undone * 1.05;
		left = smoothstep(0.0, 0.04, eaten);
		burn = left * (1.0 - smoothstep(0.03, 0.14, eaten));
	}
	// A ring of light goes from the lip to the crown with each blow.
	float ring = flash > 0.0 ? band(y, sqrt(flash), 0.02, 0.10) * 0.5 : 0.0;
	float light = bands * 0.85 + cut * 0.55 + lip * 0.9 + rim * 0.55 + shine * 0.12;
	light = light * awake + crack * (0.35 + flash * 1.3) + burn * 1.4 + ring;
	float cover = (0.16 + 0.46 * awake) * (0.75 + 0.5 * grain) * mix(1.0, 0.55, ahead) * smoothstep(0.02, 0.30, awake + 0.1);
	vec3 metal = tint * vec3(0.80, 0.62, 0.50) * (0.14 + 0.26 * grain + 0.30 * shine) * cover;
	float seen = left * smoothstep(0.0, 0.18, birth);
	ALBEDO = (metal + tint * light * power) * seen;
	ALPHA = clamp(cover * seen, 0.0, 1.0);
}
