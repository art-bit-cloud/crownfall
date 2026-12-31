shader_type sky;
// The panorama of the owner. The picture has the horizon below its middle: here it comes to the horizon of the world.
uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_enable;
// Where the picture begins, in turns, so that its sun is in the place of the light.
uniform float turn = 0.0;
uniform float power = 1.0;
uniform vec3 haze : source_color = vec3(0.60, 0.70, 0.82);

// How much of it the clouds of bad weather close.
uniform float cover = 0.0;

// The Fracture of the Crown. The picture comes from tools/bake_fracture.js; the numbers from CrownFracture. Below 0 there is none, and the
// sky is what it was. What changes in each picture is in fracture_beat (beat, how far it opened, drift), because a TIME here or a new
// uniform would make the engine draw the light of the whole sky again.
uniform sampler2D fracture : filter_linear, repeat_enable, hint_default_white;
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

float cracked(vec2 at, out float opens) {
	vec2 found = textureLod(fracture, at, 0.0).rg;
	opens = found.g * 7.0;
	return found.r * found.r * 5.6 - 0.6 - fracture_wide;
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
	float opens = 9.0;
	float soft = 0.05;
	float side = 0.0;
	if (is_cracked) {
		away = cracked(vec2(around - turn, 1.0 - up), opens);
		// what is not open yet closes from its edges
		away += 4.0 * pow(smoothstep(fracture_beat.y - 0.05, fracture_beat.y, opens), 3.0);
		is_cracked = away < 4.0 && opens < fracture_beat.y;
		soft = clamp(fwidth(away), 0.012, 0.12);
	}
	if (is_cracked && fracture_level > 1 && away < 1.2) {
		// the two sides do not meet any more: each one shows a sky a little out of its place
		vec2 texel = vec2(3.0 / 8192.0, 3.0 / 2048.0);
		float other;
		vec2 here = vec2(around - turn, 1.0 - up);
		vec2 slope = vec2(cracked(here + vec2(texel.x, 0.0), other) - cracked(here - vec2(texel.x, 0.0), other), cracked(here + vec2(0.0, texel.y), other) - cracked(here - vec2(0.0, texel.y), other));
		vec2 turned = normalize(slope + 0.00001);
		side = turned.y * 0.8 + turned.x * 0.6;
		at += turned * vec2(1.0 / 360.0, 1.0 / 90.0) * 0.55 * exp(-max(away, 0.0) / 0.30);
		at.y = clamp(at.y, 0.001, 0.985);
	}
	vec3 color = textureLod(panorama, at, AT_CUBEMAP_PASS ? 3.0 : 0.0).rgb;
	// the picture has no more than white: what is near it shines again
	float bright = max(color.r, max(color.g, color.b));
	color *= 1.0 + 1.6 * smoothstep(0.70, 1.0, bright);
	vec3 gold = vec3(0.0);
	if (is_cracked) {
		// clouds have less blue than the sky: they pass in part before the crack, and take some of its light
		float cloud = smoothstep(0.62, 0.25, (color.b - color.r) / max(color.b, 0.001)) * smoothstep(0.10, 0.45, bright);
		float seen = 1.0 - cloud * 0.55;
		float beat = fracture_beat.x;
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
		gold = inside * open * seen;
		color *= 1.0 - open * seen;
		if (fracture_level > 0) {
			float glow = 0.13 * exp(-far / 0.12) + 0.040 * exp(-far / 0.95) * smoothstep(4.0, 2.5, far) * (1.0 + cloud * 1.6);
			gold += fracture_gold * glow * life * beat * (1.0 - open);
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
	COLOR = color * power;
}
