shader_type spatial;
// The sky that the crown keeps under the court: a sheet of dark glass with stars at several depths below it.
// The look through the glass bends as in water, so that the depth holds from far and from the height of the hero.
render_mode cull_back;

#include "night.gdshaderinc"

uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float radius = 21.0;
uniform float power = 1.0;
// A star that falls under the glass: where it is, where it goes, and how far it has gone (0 to 1; 1 is gone).
uniform vec2 fall_from;
uniform vec2 fall_to;
uniform float fall = 1.0;
// x, z, seconds since the step (below 0: none) and strength.
uniform vec4 steps[8];
uniform vec3 deep : source_color = vec3(0.050, 0.046, 0.15);
uniform vec3 violet : source_color = vec3(0.46, 0.20, 0.95);
uniform vec3 blue : source_color = vec3(0.10, 0.30, 0.95);
uniform vec3 rose : source_color = vec3(0.95, 0.30, 0.70);

varying vec3 place;
varying vec3 heart;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	heart = MODEL_MATRIX[3].xyz;
}

vec3 hash3(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

// Round points on the screen at any slope. size: pixels at 1080 lines.
vec3 stars(vec2 p, float cell, float share, float size, float seed, float lines) {
	vec2 g = p / cell;
	mat2 slope = mat2(dFdx(g), dFdy(g));
	float foot = max(length(slope[0]), length(slope[1]));
	vec2 id = floor(g);
	vec2 off = g - id;
	vec3 a = hash3(id + seed);
	vec3 b = hash3(id * 1.7 + seed + 41.0);
	if (a.z > share || abs(determinant(slope)) < 1e-9) {
		return vec3(0.0);
	}
	off -= 0.3 + 0.4 * a.xy;
	vec2 pixel = inverse(slope) * off / (lines / 1080.0);
	float bright = pow(b.x, 3.0);
	float away = length(pixel) / (size * mix(0.55, 1.5, bright));
	float shape = exp(-away * away * 2.2) + 0.10 * bright / (0.25 + away * away * 0.6);
	// four thin rays on the greatest ones
	vec2 ray = abs(pixel) / size;
	shape += smoothstep(0.55, 1.0, b.x) * 0.35 * (exp(-ray.x * 3.5 - ray.y * 0.42) + exp(-ray.y * 3.5 - ray.x * 0.42));
	shape *= smoothstep(0.30, 0.12, length(off)) * smoothstep(0.16, 0.05, foot);
	float blink = 0.78 + 0.22 * sin(TIME * (0.6 + 2.6 * b.y) + b.z * 40.0);
	vec3 color = mix(vec3(0.62, 0.74, 1.0), vec3(0.86, 0.66, 1.0), b.y);
	color = mix(color, vec3(1.0, 0.72, 0.42), step(0.90, b.z));
	return color * shape * blink * (0.25 + 1.9 * bright);
}

float cloud(vec2 p) {
	return texture(noise, p).r;
}

void fragment() {
	vec3 look = normalize(place - CAMERA_POSITION_WORLD);
	vec3 under = refract(look, vec3(0.0, 1.0, 0.0), 0.75);
	vec2 lean = under.xz / max(-under.y, 0.2);
	vec2 at = place.xz - heart.xz;
	float away = length(at);

	// Each step leaves a ring of light that also bends what is under it.
	float wave = 0.0;
	vec2 bend = vec2(0.0);
	for (int i = 0; i < 8; i++) {
		if (steps[i].z < 0.0) {
			continue;
		}
		vec2 way = place.xz - steps[i].xy;
		float far = length(way);
		float ring = exp(-pow((far - 0.15 - steps[i].z * 0.95) / (0.035 + steps[i].z * 0.06), 2.0)) * exp(-steps[i].z * 4.2) * steps[i].w;
		wave += ring;
		bend += way / max(far, 0.01) * ring * 0.30;
	}
	vec2 feet = place.xz - hero_place.xz;
	float near = exp(-dot(feet, feet) / 3.2) * smoothstep(1.2, 0.0, abs(hero_place.y - 1.0 - place.y));
	float touch = exp(-dot(feet, feet) / 0.16) * smoothstep(1.2, 0.0, abs(hero_place.y - 1.0 - place.y));

	// The great clouds, far below, turn slowly around the crown.
	float turn = TIME * 0.006;
	mat2 spin = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	vec2 p = spin * (at + lean * 15.0 + bend);
	vec2 q = spin * (at + lean * 7.0 + bend);
	float push = cloud(p * 0.009 + vec2(TIME * 0.0011, 0.0));
	float great = cloud(p * 0.017 + push * 0.42);
	float fine = cloud(p * 0.052 + great * 0.20 - vec2(0.0, TIME * 0.0016));
	float veil = cloud(q * 0.030 + vec2(push, great) * 0.35 + 0.37);
	float grain = cloud(q * 0.115 + fine * 0.12);
	float gas = smoothstep(0.42, 0.84, great * 0.62 + fine * 0.38);
	float lit = smoothstep(0.50, 0.86, veil * 0.62 + grain * 0.38);
	float dust = smoothstep(0.40, 0.66, cloud(q * 0.041 + 0.71 + push * 0.3));
	vec3 sky = deep * (0.10 + 0.75 * great * great);
	sky += mix(blue, violet, smoothstep(0.30, 0.66, push * 0.5 + veil * 0.5)) * gas * gas * 0.75;
	sky += mix(violet, rose, smoothstep(0.5, 0.9, fine)) * lit * gas * 1.0;
	sky *= mix(0.12, 1.0, dust);
	// The captive star shines through from the middle.
	sky += violet * (0.40 * exp(-away * 0.34) + 0.035 * exp(-away * 0.09)) * (0.5 + veil);

	float lines = VIEWPORT_SIZE.y;
	vec3 points = stars(at + lean * 30.0 + bend, 1.5, 0.75, 1.0, 3.0, lines) * 0.55;
	points += stars(at + lean * 14.0 + bend, 2.1, 0.60, 1.6, 17.0, lines) * 1.0;
	points += stars(at + lean * 5.5 + bend, 3.2, 0.42, 2.5, 29.0, lines) * 1.5;
	points += stars(at + lean * 2.0 + bend, 5.4, 0.30, 4.2, 53.0, lines) * 2.0;

	if (fall < 1.0) {
		vec2 on = at + lean * 6.0 + bend;
		vec2 along = fall_to - fall_from;
		float reach = length(along);
		along /= max(reach, 0.01);
		float head = reach * fall;
		float gone = dot(on - fall_from, along);
		float side = abs(dot(on - fall_from, vec2(-along.y, along.x)));
		float tail = smoothstep(head - 7.0, head, gone) * step(gone, head);
		float thick = 0.018 + fwidth(side) * 0.8;
		points += mix(violet, vec3(1.0), tail) * tail * tail * tail * exp(-side * side / (thick * thick)) * 1.3 * smoothstep(1.0, 0.75, fall) * smoothstep(0.0, 0.1, fall);
		points += vec3(0.9, 0.9, 1.0) * exp(-dot(on - fall_from - along * head, on - fall_from - along * head) * 90.0) * 1.2 * smoothstep(1.0, 0.75, fall);
	}

	// The glass itself: thin cracks and worn stains that stay where they are. They say where the foot lands.
	float worn = cloud(at * 0.085);
	float crack = 1.0 - smoothstep(0.0, 0.0045 + fwidth(worn) * 0.8, abs(worn - 0.5));
	crack *= smoothstep(0.56, 0.72, cloud(at * 0.043 + 0.2)) * smoothstep(26.0, 8.0, length(VERTEX));
	float stain = cloud(at * 0.34) * 0.6 + cloud(at * 1.1) * 0.4;
	float rim = smoothstep(radius, radius - 3.0, away);

	vec3 light = sky * power + points * power * mix(0.55, 1.0, dust);
	light *= mix(0.86, 1.0, smoothstep(0.3, 0.7, stain));
	light += vec3(0.30, 0.34, 0.80) * crack * 0.10;
	light *= 1.0 + near * 0.55;
	light += vec3(0.42, 0.34, 1.0) * wave * 0.42;
	// The hero stands on it: dark under the feet.
	light *= 1.0 - 0.80 * touch;
	EMISSION = light * mix(0.12, 1.0, rim);
	ALBEDO = vec3(0.020, 0.020, 0.032) + vec3(0.05) * crack;
	ROUGHNESS = mix(0.17, 0.30, smoothstep(0.2, 0.8, stain));
	METALLIC = 0.0;
	SPECULAR = 0.40;
	// The air here is violet too, and would lie over the stars like milk.
	AO = 0.12;
	AO_LIGHT_AFFECT = 0.0;
}
