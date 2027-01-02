shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled, blend_mix;
// The wound the seven scythes leave in the floor: long curved cuts from the middle, and a few straight ones across them.
// White, then violet, then only the scar. A box that paints whatever ground is inside it, flat or not.

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
uniform vec3 heart;
uniform float radius = 6.0;
uniform float age = 0.0;
uniform float wait = 0.5;
uniform float own = 0.0;
uniform float fades = 1.0;
uniform float power = 1.0;
// Where the first scythe goes.
uniform vec2 first = vec2(0.0, -1.0);
uniform vec3 violet : source_color = vec3(0.50, 0.18, 0.95);
uniform vec3 pale : source_color = vec3(0.95, 0.86, 1.0);

const float BLADES = 7.0;

float hash(float n) {
	return fract(sin(n * 127.1 + own * 31.7) * 43758.5453);
}

void fragment() {
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_texture, SCREEN_UV).r, 1.0);
	vec3 place = (INV_VIEW_MATRIX * vec4(view.xyz / view.w, 1.0)).xyz;
	vec2 p = place.xz - heart.xz;
	float r = length(p);
	float high = abs(place.y - heart.y);
	if (r > radius || high > 0.45) {
		discard;
	}
	float share = r / radius;
	float t = age - wait;
	float before = smoothstep(0.0, 1.0, clamp(age / wait, 0.0, 1.0));
	float rough = texture(noise_map, p * 0.35 + own).r - 0.5;
	float front = (1.0 - exp(-max(t, 0.0) * 13.0)) * 1.08;
	// The seven, each bent like a sickle.
	float turn = fract((atan(p.y, p.x) - atan(first.y, first.x) + 0.55 * share * share) / TAU + 1.0) * BLADES;
	float side = abs(turn - round(turn)) / BLADES * TAU * r + rough * 0.05;
	float long_to = mix(0.80, 1.0, hash(mod(round(turn), BLADES)));
	float wide = 0.19 * smoothstep(0.0, 0.22, share) * pow(clamp(1.0 - share / long_to, 0.0, 1.0), 0.7);
	float cut = (1.0 - smoothstep(wide * 0.45, wide + 0.012, side)) * step(0.001, wide);
	float core = (1.0 - smoothstep(0.0, wide * 0.55 + 0.004, side)) * step(0.001, wide);
	float halo = exp(-side * 4.5) * smoothstep(long_to, long_to * 0.5, share) * smoothstep(0.02, 0.2, share);
	// The ones across come a little later, one by one.
	float across = 0.0;
	float across_core = 0.0;
	for (int i = 0; i < 8; i++) {
		float k = float(i);
		float angle = hash(k + 20.0) * TAU;
		vec2 normal = vec2(cos(angle), sin(angle));
		float off = mix(0.12, 0.55, hash(k + 40.0)) * radius;
		float along = dot(p, vec2(-normal.y, normal.x));
		float half_long = mix(0.35, 0.62, hash(k + 60.0)) * radius;
		float runs = clamp((t - 0.05 - k * 0.022) / 0.07, 0.0, 1.0);
		float thin = 0.075 * clamp(1.0 - pow(abs(along) / half_long, 2.0), 0.0, 1.0);
		float away = abs(dot(p, normal) - off) + rough * 0.02;
		float drawn = step(along, mix(-half_long, half_long, runs)) * step(0.001, runs) * step(0.001, thin);
		across = max(across, (1.0 - smoothstep(thin * 0.5, thin + 0.010, away)) * drawn);
		across_core = max(across_core, (1.0 - smoothstep(0.0, thin * 0.55 + 0.004, away)) * drawn);
	}
	float lit = smoothstep(front, front - 0.08, share) * step(0.0, t);
	float line = max(cut * lit, across * 0.85);
	float inner = max(core * lit, across_core * 0.8);
	float cool = exp(-max(t - 0.10, 0.0) * (2.3 + 1.8 * share));
	vec3 fire = mix(violet * 1.1, pale * 2.9, smoothstep(0.35, 0.95, cool)) * smoothstep(0.0, 0.25, cool) * power;
	// A groove with dark lips: only the bottom of it burns, and it is the last to go out.
	vec3 body = mix(vec3(0.010, 0.008, 0.014), fire * 1.25, clamp(inner * 1.3, 0.0, 1.0) * clamp(cool * 1.6, 0.0, 1.0));
	float glow = halo * lit * cool * 0.34 * (1.0 - line);
	// Before the blow the floor under the body goes dark, and threads of light turn into it.
	float pool = t < 0.0 ? before * smoothstep(0.46, 0.05, share + rough * 0.16) : 0.0;
	float swirl = atan(p.y, p.x) / TAU;
	float thread = texture(noise_map, vec2(swirl * 2.0 + share * 2.6 + age * 0.55, share * 1.6 + age * 0.9)).r;
	float pulled = pool * smoothstep(0.60, 0.74, thread) * smoothstep(0.02, 0.10, share);
	float solid = clamp(line * 0.92 + glow, 0.0, 1.0);
	float dark = pool * 0.62 * (1.0 - solid);
	vec3 color = body * line * 0.92 + violet * 1.5 * power * glow + mix(vec3(0.008, 0.004, 0.016), mix(violet, pale, 0.35) * 1.3 * power, pulled) * dark;
	ALBEDO = color / max(line * 0.92 + glow + dark, 0.001);
	ALPHA = clamp(solid + dark, 0.0, 1.0) * fades * smoothstep(0.45, 0.25, high);
}
