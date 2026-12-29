shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The plates of the guard: they come from outside, close around the body, crack with each blow and go away.
// One mesh has all of them. UV2.x is the number of the plate, and each vertex is written from the middle of its plate.

const float PLATES = 5.0;

uniform sampler2D eagle : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(0.74, 0.86, 1.0);
/// 1: plates of smoke with an edge of ash.
uniform float shadow = 0.0;
/// How dark they stay while nothing happens.
uniform float shadow_calm = 0.62;
uniform float radius = 0.92;
/// From 0 to 1: the plates arrive.
uniform float birth = 1.0;
/// How much is seen while nothing happens.
uniform float calm = 0.0;
/// The light of a blow, and where it came from (radians).
uniform float flash = 0.0;
uniform float struck = 0.0;
/// Share of the guard that is gone.
uniform float broken = 0.0;
/// From 0 to 1: the time is over and they come undone.
uniform float undone = 0.0;
uniform float spin = 0.0;
uniform float power = 1.0;

varying float near_blow;
varying float arrived;
varying float number;
// 1 for the plates between the eye and the body: they stay out of the way.
varying float ahead;

float back_out(float t) {
	float u = t - 1.0;
	return 1.0 + 2.4 * u * u * u + 1.4 * u * u;
}

void vertex() {
	number = UV2.x;
	float late = number / PLATES * 0.42;
	float t = clamp((birth - late) / 0.58, 0.0, 1.0);
	arrived = t;
	float a = number * TAU / PLATES + spin + (1.0 - t) * (1.0 - t) * 1.5;
	near_blow = max(cos(a - struck), 0.0);
	near_blow *= near_blow;
	float far = mix(2.5, radius, back_out(t)) - flash * near_blow * 0.12 + undone * 0.25;
	float tip = (1.0 - t) * 0.7 - 0.10;
	// Bent around the body, then leaned with the point inwards.
	float around = VERTEX.x / radius;
	vec3 p = vec3(sin(around) * radius, VERTEX.y, (cos(around) - 1.0) * radius);
	vec3 n = vec3(sin(around), 0.0, cos(around));
	p.yz = mat2(vec2(cos(tip), sin(tip)), vec2(-sin(tip), cos(tip))) * p.yz;
	n.yz = mat2(vec2(cos(tip), sin(tip)), vec2(-sin(tip), cos(tip))) * n.yz;
	p.z += far;
	p.y += (1.0 - t) * 0.8 + undone * 0.35 + sin(TIME * 1.6 + number * 1.9) * 0.015;
	mat2 turn = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a)));
	p.xz = turn * p.xz;
	n.xz = turn * n.xz;
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	ahead = smoothstep(-0.1, 0.7, dot(normalize(p.xz), normalize(eye.xz)));
	VERTEX = p;
	NORMAL = n;
}

// Distance to the walls of a pattern of cells: the lines of the cracks.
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

void fragment() {
	// A shield: straight at the top, round to the point.
	vec2 at = vec2(UV.x * 2.0 - 1.0, UV.y);
	float low = clamp((at.y - 0.42) / 0.58, 0.0, 1.0);
	float wide = max(1.0 - pow(low, 1.75), 0.0) * 0.96;
	// Two dips between the corners and the middle.
	float top = at.y - 0.02 - 0.045 * (0.5 - 0.5 * cos(at.x * TAU));
	float inside = min((wide - abs(at.x)) * 0.36, top * 1.05);
	float torn = texture(noise, UV * vec2(0.7, 1.1) + number * 0.31 + vec2(0.0, TIME * 0.05 * shadow)).r;
	// The edge of the smoke is eaten, and more of it near the point.
	inside -= shadow * torn * (0.09 + 0.10 * at.y);
	if (inside < 0.0) {
		discard;
	}
	float soft = max(fwidth(inside), 0.002);
	float edge = 1.0 - smoothstep(0.012, 0.012 + soft * 1.5, inside);
	float groove = (1.0 - smoothstep(0.0, soft * 1.5 + 0.004, abs(inside - 0.040)));
	// The eagle is cut in the metal: a light line where the relief turns.
	vec2 mark = (vec2(at.x, (at.y - 0.40) * 1.78 * 1.15)) * 0.56 + 0.5;
	vec4 bird = texture(eagle, mark);
	float relief = bird.a * bird.r;
	float line = clamp(abs(bird.r - textureLod(eagle, mark, 3.0).r) * bird.a * 1.6, 0.0, 1.0);

	vec3 n = normalize(NORMAL);
	float facing = abs(dot(n, normalize(VIEW)));
	float rim = pow(1.0 - facing, 2.0);
	// Bands of light that go over the steel when it turns.
	float shine = pow(0.5 + 0.5 * sin((at.y * 2.2 + at.x * 0.9 + n.x * 3.0 + TIME * 0.7) * 2.4), 10.0);

	float gone = birth < 1.0 ? 1.0 : 0.0;
	float hold = calm * mix(1.0, mix(0.45, 1.0, smoothstep(0.3, 1.0, calm)), ahead);
	float awake = max(max(gone, hold), flash * (0.35 + 0.65 * near_blow));
	float line_of_crack = 0.0;
	float thin_crack = 0.0;
	if (broken > 0.0) {
		vec2 p = at * vec2(1.0, 1.5);
		vec2 seed = vec2(fract(number * 0.37) - 0.5, 0.35 + fract(number * 0.61) * 0.5);
		float reach = length(p - seed);
		float cut = cell_line(p * 2.7 + number * 7.0);
		thin_crack = (1.0 - smoothstep(0.006, 0.032, cut)) * (1.0 - smoothstep(broken * 1.7, broken * 1.7 + 0.25, reach));
		line_of_crack = (1.0 - smoothstep(0.02, 0.07, cut)) * (1.0 - smoothstep(broken * 1.7, broken * 1.7 + 0.25, reach));
	}
	float left = 1.0;
	float burn = 0.0;
	if (undone > 0.0) {
		float eaten = torn * 0.75 + (1.0 - at.y) * 0.25 - undone * 1.05;
		left = smoothstep(0.0, 0.04, eaten);
		burn = left * (1.0 - smoothstep(0.03, 0.12, eaten));
	}
	float seen = left * smoothstep(0.0, 0.25, arrived);
	float landing = (1.0 - smoothstep(0.0, 0.35, abs(arrived - 0.92) * 4.0)) * gone;

	// While it waits, only the edges are left.
	float solid = smoothstep(0.2, 0.9, awake);
	float light = edge * 1.15 + groove * 0.35 + line * 0.75 + relief * 0.16 + shine * 0.22 + rim * 0.35;
	light = light * awake + line_of_crack * (0.26 + flash * 1.4) * mix(1.0, 0.6, ahead) + burn * 1.6 + landing * 0.28 + flash * near_blow * 0.30;
	float cover = (mix(0.20, 0.66, solid) + relief * 0.12) * awake;
	vec3 metal = tint * (0.13 + 0.22 * shine + 0.10 * (1.0 - at.y)) * cover;
	vec3 smoke = vec3(0.006, 0.006, 0.010);
	// Even while it waits, the smoke is there. In front of the body it steps aside.
	float there = max(awake, shadow_calm * mix(1.0, 0.45, ahead));
	float dark = clamp((0.95 - relief * 0.35) * (0.60 + torn * 0.8) * there * smoothstep(0.0, 0.10, inside), 0.0, 0.94);
	float ash = edge * 0.50 + line * 0.26 + rim * 0.10;
	ash = ash * max(awake, shadow_calm * 0.62 * mix(1.0, 0.55, ahead)) + thin_crack * (0.34 + flash * 0.9) * mix(1.0, 0.6, ahead) + burn * 0.5 + landing * 0.25;
	vec3 color = mix(metal + tint * light * power, smoke * dark + vec3(0.62, 0.64, 0.74) * ash * power, shadow);
	float alpha = mix(cover, dark, shadow);
	ALBEDO = color * seen;
	ALPHA = clamp(alpha * seen, 0.0, 1.0);
}
