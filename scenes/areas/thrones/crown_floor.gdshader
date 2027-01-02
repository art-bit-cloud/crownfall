shader_type spatial;
// The floor inside the Crown: rings of worn black stone, and a crack of gold from each throne to the middle. The gold runs when the king falls.

uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float lit[7];
uniform vec3 gold : source_color = vec3(1.0, 0.60, 0.20);
const float TURN = 6.2831853;
uniform vec2 heart;
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - heart;
}

float rough_way(vec2 p) {
	return texture(noise, p).r;
}

void fragment() {
	float away = length(at);
	float turn = atan(at.x, -at.y);
	float big = rough_way(at * 0.05);
	float fine = rough_way(at * 0.43);
	float grain = rough_way(at * 1.9);
	// slabs in rings, each ring with its own count
	float ring = away / 1.55 + 0.1;
	float row = floor(ring);
	float many = floor(row * 5.0 + 6.0);
	float slab = fract(turn / TURN + 1.0 + row * 0.137) * many;
	float id = fract(sin(row * 17.13 + floor(slab) * 7.77) * 4375.5);
	float side = min(fract(slab), 1.0 - fract(slab)) / many * TURN * away;
	float end = min(fract(ring), 1.0 - fract(ring)) * 1.55;
	float joint = smoothstep(0.018, 0.050, min(side, end) + (grain - 0.5) * 0.03);
	vec3 stone = mix(vec3(0.030, 0.031, 0.037), vec3(0.105, 0.102, 0.108), fine * 0.6 + grain * 0.4) * (0.55 + 0.75 * id) * (0.5 + big);
	stone *= mix(0.15, 1.0, joint);
	// the cracks
	float fire = 0.0;
	float groove = 0.0;
	for (int i = 0; i < 7; i++) {
		float a = float(i) / 7.0 * TURN;
		vec2 way = vec2(sin(a), -cos(a));
		float along = dot(at, way);
		if (along < 2.9 || along > 9.6) continue;
		float apart = dot(at, vec2(-way.y, way.x));
		float bend = (rough_way(vec2(along * 0.11, float(i) * 0.31)) - 0.5) * 1.5 + (rough_way(vec2(along * 0.5, float(i) * 0.17)) - 0.5) * 0.45;
		bend *= smoothstep(2.9, 4.2, along) * smoothstep(9.6, 8.4, along);
		float wide = 0.050 + 0.050 * rough_way(vec2(along * 0.6, 0.3 + float(i) * 0.2));
		float off = abs(apart - bend);
		// two thin branches on each side
		float twig = abs(apart - bend - (along - 5.2) * 0.55 * smoothstep(5.2, 5.3, along)) + step(along, 5.2) * 9.0 + smoothstep(6.0, 7.2, along) * 0.2;
		float other = abs(apart - bend + (along - 6.7) * 0.60 * smoothstep(6.7, 6.8, along)) + step(along, 6.7) * 9.0 + smoothstep(7.4, 8.3, along) * 0.2;
		float line = max(smoothstep(wide, wide * 0.5, off), max(smoothstep(0.04, 0.015, twig), smoothstep(0.04, 0.015, other)) * 0.8);
		groove = max(groove, line);
		float flow = 0.70 + 0.55 * rough_way(vec2(along * 0.16 + TIME * 0.09, float(i) * 0.4));
		fire += lit[i] * (line * 3.6 * flow + 0.20 * exp(-off * 2.6) * smoothstep(9.6, 8.2, along));
	}
	// the ring around the heart, one seventh for each king
	float part = fract(turn / TURN + 1.0 + 0.5 / 7.0) * 7.0;
	float seventh = smoothstep(0.0, 0.05, fract(part)) * smoothstep(1.0, 0.95, fract(part));
	float hoop = smoothstep(0.085, 0.055, abs(away - 2.9)) * seventh;
	groove = max(groove, hoop);
	fire += hoop * 2.8 * lit[int(clamp(part, 0.0, 6.0))];
	ALBEDO = mix(stone, vec3(0.006), groove);
	EMISSION = gold * fire;
	ROUGHNESS = mix(0.74, 0.46, smoothstep(0.35, 0.75, big * 0.7 + id * 0.3)) + grain * 0.15;
	SPECULAR = 0.5;
	AO = mix(0.4, 1.0, joint);
}
