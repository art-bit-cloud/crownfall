shader_type sky;
// The panorama of the owner. The picture has the horizon below its middle: here it comes to the horizon of the world.
uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_enable;
// Where the picture begins, in turns, so that its sun is in the place of the light.
uniform float turn = 0.0;
uniform float power = 1.0;
uniform vec3 haze : source_color = vec3(0.60, 0.70, 0.82);

// How much of it the clouds of bad weather close.
uniform float cover = 0.0;
// The light of the sun in the air around it, so that the sky behind a mountain is not darker than the mist before it. Nothing outside the open world.
uniform vec3 to_sun = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_glow = vec3(0.0);

// The Fracture of the Crown. The pictures come from tools/bake_fracture.js; the numbers from CrownFracture. Below 0 there is none, and the
// sky is what it was. What changes in each picture is in fracture_beat (beat, how far from the heart the wave of the new crack is in degrees,
// drift), because a TIME here or a new uniform would make the engine draw the light of the whole sky again.
uniform sampler2D fracture : filter_linear, repeat_enable, hint_default_white;
// The next stage, only while it opens.
uniform sampler2D fracture_next : filter_linear, repeat_enable, hint_default_white;
uniform bool fracture_opens = false;
uniform vec3 fracture_heart = vec3(-0.2535, 0.2011, 0.9462);
// How far the closed pieces stand out of their place, in degrees; the light that falls from the heart; how dark the broken sky is; how deep the
// hole shines.
uniform float fracture_split = 0.0;
uniform float fracture_beams = 0.0;
uniform float fracture_gloom = 0.0;
uniform float fracture_abyss = 1.0;
uniform int fracture_level = -1;
uniform vec3 fracture_core : source_color = vec3(1.0, 0.96, 0.84);
uniform vec3 fracture_gold : source_color = vec3(0.95, 0.76, 0.40);
uniform float fracture_power = 1.0;
uniform float fracture_wide = 0.0;
uniform float fracture_motes = 1.0;
global uniform vec3 fracture_beat;

float sky_hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float sky_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(sky_hash(i), sky_hash(i + vec2(1, 0)), f.x), mix(sky_hash(i + vec2(0, 1)), sky_hash(i + vec2(1, 1)), f.x), f.y);
}

// How far the crack is, below 0 inside. plate: the number of a closed piece outside, and how deep inside.
float cracked(vec2 at, float shut, out float plate) {
	vec2 found = textureLod(fracture, at, 0.0).rg;
	plate = found.g;
	float away = found.r * found.r * 5.6 - 0.6 - fracture_wide;
	if (fracture_opens) {
		// the new crack is thin where the wave has just arrived. The old one is there all the time
		vec2 next = textureLod(fracture_next, at, 0.0).rg;
		float coming = next.r * next.r * 5.6 - 0.6 - fracture_wide + shut * 5.2;
		if (coming <= away) {
			away = coming;
			plate = next.g;
		}
	}
	return away;
}

// Where a closed piece stands, and how it takes the light: each one its own way, and it never stops moving.
vec3 moved(float plate) {
	float way = plate * 57.0;
	return vec3(vec2(cos(way), sin(way) * 0.7) * (0.75 + 0.25 * sin(fracture_beat.z * 1.7 + plate * 31.0)), fract(plate * 7.3) - 0.5) * smoothstep(0.12, 0.22, plate);
}

// What is behind the sky: the dark, thin threads of old gold in two depths, and one light far down. from: degrees to the side and over the heart.
vec3 abyss(vec2 from, float deep, float near_heart) {
	float drift = fracture_beat.z;
	vec2 bent = vec2(sky_noise(from * 0.31 + drift * 0.05), sky_noise(from * 0.29 + 31.0 - drift * 0.04)) * 5.0;
	float threads = 0.0;
	float size = 0.34;
	float strong = 1.0;
	for (int i = 0; i < 2; i++) {
		// thin where the noise passes its middle
		float one = 1.0 - abs(sky_noise(from * vec2(size, size * 1.7) + bent * size + float(i) * 19.0 + drift * 0.12 * strong) * 2.0 - 1.0);
		threads += pow(one, 8.0) * strong;
		size *= 1.9;
		strong *= 0.5;
	}
	vec3 color = mix(vec3(0.012, 0.008, 0.016), vec3(0.085, 0.036, 0.016), bent.x * 0.2);
	color += fracture_gold * threads * (0.26 + 0.75 * exp(-near_heart / 5.0));
	vec2 place = from * 7.0;
	color += fracture_core * step(0.975, sky_hash(floor(place) + 40.0)) * smoothstep(0.30, 0.05, length(fract(place) - 0.5)) * 0.9;
	color += mix(fracture_gold, fracture_core, 0.6) * (2.4 * exp(-near_heart / 0.8) + 0.30 * exp(-near_heart / 3.5));
	// the thickness of the sky, lit from below
	color += fracture_gold * 0.55 * exp(-deep / 0.22);
	return color * fracture_abyss;
}

// Dust and small splinters of gold, hung near the crack.
float dust(vec2 at, float scale, float share, float size) {
	vec2 place = at * scale + vec2(fracture_beat.z * 0.35, fracture_beat.z);
	vec2 cell = floor(place);
	float one = sky_hash(cell + 3.7);
	vec2 middle = vec2(sky_hash(cell + 11.3), sky_hash(cell + 27.1)) * 0.6 + 0.2;
	vec2 off = place - cell - middle;
	// longer than wide, each one turned its own way
	float turned = one * 40.0;
	off = vec2(off.x * cos(turned) - off.y * sin(turned), off.x * sin(turned) + off.y * cos(turned)) * vec2(1.0, 1.9);
	return step(1.0 - share, one) * smoothstep(size, size * 0.25, abs(off.x) + abs(off.y)) * (0.55 + 0.45 * sin(fracture_beat.z * 9.0 + one * 90.0));
}

void sky() {
	float up = asin(clamp(EYEDIR.y, -1.0, 1.0)) / (PI * 0.5);
	float around = atan(EYEDIR.x, -EYEDIR.z) / TAU + turn;
	// half a pixel inside, so that the top does not meet the bottom
	vec2 at = vec2(around, clamp(1.0 - max(up, 0.0), 0.001, 0.985));
	// the light of the world never sees the crack: no gold over the whole land
	bool is_cracked = fracture_level >= 0 && !AT_CUBEMAP_PASS && up > 0.0;
	float away = 5.0;
	float plate = 0.0;
	float soft = 0.05;
	float side = 0.0;
	float shut = 0.0;
	float wave = 0.0;
	vec3 loose = vec3(0.0);
	float from_heart = 0.0;
	bool is_broken_sky = is_cracked;
	if (is_cracked) {
		from_heart = degrees(acos(clamp(dot(EYEDIR, fracture_heart), -1.0, 1.0)));
		if (fracture_opens) {
			shut = smoothstep(fracture_beat.y - 16.0, fracture_beat.y, from_heart);
			wave = smoothstep(fracture_beat.y - 26.0, fracture_beat.y - 8.0, from_heart) * smoothstep(fracture_beat.y, fracture_beat.y - 8.0, from_heart);
		}
		away = cracked(vec2(around - turn, 1.0 - up), shut, plate);
		is_cracked = away < 4.0;
		soft = clamp(fwidth(away), 0.012, 0.12);
		if (fracture_split > 0.0 && away > -0.35) {
			// while the sky breaks, a piece goes from its old place to the new one as the wave passes
			vec2 here = vec2(around - turn, 1.0 - up);
			loose = fracture_opens ? mix(moved(textureLod(fracture_next, here, 0.0).g), moved(textureLod(fracture, here, 0.0).g), shut) : moved(plate);
			at += loose.xy * vec2(1.0 / 360.0, 1.0 / 90.0) * fracture_split;
			at.y = clamp(at.y, 0.001, 0.985);
		}
	}
	if (is_cracked && fracture_level > 1 && away < 1.2) {
		// the two sides do not meet any more: each one shows a sky a little out of its place
		vec2 texel = vec2(3.0 / 8192.0, 3.0 / 2048.0);
		float other;
		vec2 here = vec2(around - turn, 1.0 - up);
		vec2 slope = vec2(cracked(here + vec2(texel.x, 0.0), shut, other) - cracked(here - vec2(texel.x, 0.0), shut, other), cracked(here + vec2(0.0, texel.y), shut, other) - cracked(here - vec2(0.0, texel.y), shut, other));
		vec2 turned = normalize(slope + 0.00001);
		side = turned.y * 0.8 + turned.x * 0.6;
		at += turned * vec2(1.0 / 360.0, 1.0 / 90.0) * 0.55 * exp(-max(away, 0.0) / 0.30);
		at.y = clamp(at.y, 0.001, 0.985);
	}
	vec3 color = textureLod(panorama, at, AT_CUBEMAP_PASS ? 3.0 : 0.0).rgb;
	// the picture has no more than white: what is near it shines again
	float bright = max(color.r, max(color.g, color.b));
	color *= 1.0 + 1.6 * smoothstep(0.70, 1.0, bright);
	if (is_broken_sky) {
		// each piece takes the light its own way, and the sky around the cracks is ill
		color *= 1.0 + loose.z * min(fracture_split * 0.45, 0.72);
		color = mix(color, dot(color, vec3(0.30, 0.55, 0.15)) * vec3(0.80, 0.72, 0.84), fracture_gloom * 0.62) * (1.0 - fracture_gloom * 0.42);
	}
	vec3 gold = vec3(0.0);
	if (is_cracked) {
		// clouds have less blue than the sky: they pass in part before the crack, and take some of its light
		float cloud = smoothstep(0.62, 0.25, (color.b - color.r) / max(color.b, 0.001)) * smoothstep(0.10, 0.45, bright);
		float seen = 1.0 - cloud * 0.55;
		float beat = fracture_beat.x * (1.0 + 1.3 * wave);
		// a place in the sky with no seam: the angle around jumps at the south, where the heart is
		vec2 all_round = vec2(EYEDIR.x + EYEDIR.y, EYEDIR.z - EYEDIR.y) + 2.0;
		float far = max(away, 0.0);
		// uneven along its way, or it would be a tube of neon
		float life = fracture_level > 0 ? mix(0.15, 1.0, smoothstep(0.30, 0.72, sky_noise(all_round * 17.0 + 5.0))) : 0.8;
		float open = smoothstep(soft, -soft, away);
		float rim = smoothstep(0.07 + soft, 0.0, away) * (1.0 - open);
		// white only where it is wide: the rest is metal, and not light
		float hot = smoothstep(0.03, 0.22, -away);
		// the sky near it is bruised, and the old gold sits in a dark groove
		color *= 1.0 - (0.26 * exp(-far / 1.7) * smoothstep(4.0, 2.2, far) + 0.50 * exp(-far / 0.11)) * seen;
		// and one plate of the sky stands a little before the other
		color *= 1.0 + 0.34 * side * exp(-far / 0.42) * seen;
		color = mix(color, fracture_gold * 0.32, rim * 0.75 * seen);
		vec3 inside = mix(fracture_gold * mix(0.65, 1.55, life), fracture_core * 2.6, hot) * beat;
		if (fracture_level > 1 && away < -0.05) {
			// where it is wide there is no end behind it: layers that go down in the gold
			float deep = sky_noise(all_round * 410.0 + fracture_beat.z * 0.6) * 0.6 + sky_noise(all_round * 980.0 - fracture_beat.z) * 0.4;
			inside *= mix(1.0, 0.45 + 0.95 * deep, smoothstep(0.05, 0.25, -away));
		}
		// from the fourth stage on there is a hole with no bottom. Green tells it from a crack that is only wide
		float hole = smoothstep(0.45, 0.75, fracture_split) * smoothstep(0.07, 0.17, -away) * smoothstep(0.012, 0.03, plate);
		if (hole > 0.0) {
			seen = mix(seen, 1.0, hole);
			vec2 from = vec2(dot(EYEDIR, normalize(vec3(-fracture_heart.z, 0.0, fracture_heart.x))), EYEDIR.y - fracture_heart.y) * 57.3;
			inside = mix(inside, abyss(from, away > -0.5 ? -away : max(plate * 4.0, 0.5), from_heart) * mix(1.0, beat, 0.6), hole);
		}
		gold = inside * open * seen;
		color *= 1.0 - open * seen;
		if (fracture_level > 0) {
			float glow = 0.13 * exp(-far / 0.12) + 0.040 * exp(-far / 0.95) * smoothstep(4.0, 2.5, far) * (1.0 + cloud * 1.6);
			gold += fracture_gold * glow * life * beat * (1.0 - open);
			// while the sky breaks, the clouds around it take its light
			gold += fracture_gold * 0.16 * max(beat - 1.05, 0.0) * exp(-far / 1.8) * smoothstep(4.0, 2.0, far) * (0.35 + cloud) * (1.0 - open);
		}
		if (fracture_level > 1) {
			vec2 grid = vec2(fract(around - turn) * 340.0, up * 90.0);
			float motes = dust(grid, 2.6, 0.12, 0.24) * exp(-far / 0.9);
			if (fracture_level > 2) {
				motes += dust(grid + 41.0, 1.3, 0.16, 0.13) * exp(-far / 1.5) + dust(grid + 17.0, 5.0, 0.12, 0.20) * exp(-far / 0.6) * 0.7;
			}
			gold += mix(fracture_gold, fracture_core, 0.4) * motes * 1.5 * fracture_motes * seen;
		}
		gold *= fracture_power * smoothstep(0.02, 0.07, up);
	}
	if (is_broken_sky && fracture_beams > 0.0 && fracture_level > 1 && up < 0.13) {
		// light that falls from the hole to the land, some shafts at a time
		vec2 under = vec2(atan(EYEDIR.x, -EYEDIR.z) - atan(fracture_heart.x, -fracture_heart.z), 0.0);
		under = degrees(vec2(atan(sin(under.x), cos(under.x)), asin(fracture_heart.y) - up * PI * 0.5));
		float fan = under.x / (under.y + 9.0);
		float shaft = pow(sky_noise(vec2(fan * 9.0 + 20.0, fracture_beat.z * 0.5)), 3.0) * sky_noise(vec2(fan * 31.0 + 50.0, fracture_beat.z * 0.8));
		// sometimes there is none
		shaft *= smoothstep(0.35, 0.75, sky_noise(vec2(fracture_beat.z * 1.3, 4.0)));
		gold += fracture_gold * shaft * fracture_beams * fracture_beat.x * smoothstep(-0.5, 2.5, under.y) * smoothstep(1.5, 0.5, abs(fan)) * smoothstep(0.0, 0.03, up);
	}
	color += gold;
	vec3 low = mix(haze, vec3(0.36, 0.40, 0.43), cover);
	if (cover > 0.0) {
		vec2 roof = EYEDIR.xz / (max(EYEDIR.y, 0.0) + 0.22) * 1.6 + 40.0;
		float heavy = sky_noise(roof) * 0.50 + sky_noise(roof * 2.3 + 7.0) * 0.26 + sky_noise(roof * 5.1 + 3.0) * 0.15 + sky_noise(roof * 11.0) * 0.09;
		vec3 closed = mix(vec3(0.115, 0.130, 0.150), vec3(0.40, 0.43, 0.46), smoothstep(0.28, 0.74, heavy));
		// the blue holes close one by one
		float shut = smoothstep(0.0, 0.45, cover * 1.45 - (1.0 - heavy) * 0.55 * (1.0 - cover));
		color = mix(color, closed, shut);
		// through the thin parts of the bad weather it is still seen, and the thick ones keep a stain of it
		color += gold * shut * mix(0.10, 0.75, smoothstep(0.42, 0.68, heavy));
		if (is_cracked && fracture_level > 0) {
			color += fracture_gold * 0.055 * exp(-max(away, 0.0) / 1.5) * shut * fracture_power;
		}
	}
	color = mix(low, color, smoothstep(-0.005, 0.085, up));
	if (AT_CUBEMAP_PASS && up < 0.0) {
		color = mix(low, vec3(0.09, 0.10, 0.05), smoothstep(0.0, -0.12, up));
	}
	if (!AT_CUBEMAP_PASS) {
		float sunny = max(dot(EYEDIR, to_sun), 0.0);
		// a wide band low over the land, where there is most air, and a small round light at the sun itself: high up the sky stays blue
		float side = max(dot(normalize(EYEDIR.xz + 0.0001), normalize(to_sun.xz + 0.0001)), 0.0);
		float band = (pow(side, 3.0) * 0.42 + pow(side, 12.0) * 0.42) * smoothstep(0.42, 0.06, up);
		color += sun_glow * (band + pow(sunny, 20.0) * 0.28 + pow(sunny, 160.0) * 0.5);
	}
	COLOR = color * power;
}
