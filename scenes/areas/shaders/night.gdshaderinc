// What every surface of the night shares: the hero that must be seen, the damp of the place and soft noise.
// The three values are set by scenes/areas/atmosphere.gd.
global uniform vec3 hero_place;
global uniform float hero_open;
global uniform float damp;

float night_hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float night_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(night_hash(i), night_hash(i + vec2(1, 0)), f.x), mix(night_hash(i + vec2(0, 1)), night_hash(i + vec2(1, 1)), f.x), f.y);
}

float screen_dots(vec2 pixel) {
	return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}

// True for what stands between the lens and the hero: a round window with a soft rim, as wide as hero_open meters around him.
// wide: leaves open more than stones. behind: how far in front of him it starts.
bool covers_hero(vec3 at, vec3 eye, float dots, float wide, float before) {
	vec3 way = hero_place - eye;
	float reach = length(way);
	way /= max(reach, 0.001);
	float ahead = dot(at - eye, way);
	if (hero_open < 0.01 || ahead > reach - before) {
		return false;
	}
	float side = length(at - eye - way * ahead) * reach / max(ahead, 0.3);
	return side < hero_open * wide * mix(0.72, 1.0, dots) * smoothstep(before, before + 1.2, reach - ahead);
}

// Damp in stains and streaks, never on the whole surface.
float soaked(vec3 at) {
	float stain = night_noise(at.xz * 0.21 + at.y * 0.17) * 0.6 + night_noise(at.xz * 1.1 + at.y * 0.9) * 0.4;
	return clamp(damp, 0.0, 1.0) * smoothstep(0.40, 0.68, stain);
}
