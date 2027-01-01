shader_type canvas_item;
// The small map: the land in relief, seen from behind the hero and turning with the view. A ray for each dot walks until it meets the ground,
// a rock, a wall or a pine.
#include "map_land.gdshaderinc"

uniform vec2 size = vec2(372.0, 250.0);
uniform vec2 hero = vec2(0.0);
// Where the view looks, on the ground.
uniform vec2 ahead = vec2(0.0, 1.0);
uniform float ground = 0.0;
uniform float distance_away = 135.0;
uniform float pitch = 0.92;
// In dots: how large, and how far from the top the hero stands.
uniform float focus = 245.0;
uniform float hero_down = 160.0;
uniform float raise = 1.25;
uniform float corner = 22.0;

const float CELL = 6.5;
const int STEPS = 84;

float chance(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

// One pine in most of the squares under the trees.
float pine(vec2 p) {
	vec2 cell = floor(p / CELL);
	float one = chance(cell * 1.7 + 3.0);
	vec2 at = (cell + 0.5 + (vec2(chance(cell + 11.0), chance(cell + 29.0)) - 0.5) * 0.24) * CELL;
	float big = 0.8 + 0.3 * fract(one * 7.0);
	float near = 1.0 - length(p - at) / (2.35 * big);
	if (near <= 0.0 || one > 0.74 || wood(at) < 0.55 || what(at).g > 0.05) {
		return 0.0;
	}
	return near * 9.0 * big;
}

float top(vec2 p) {
	return height(p) * raise + rock(p) * mix(4.0, 9.0, is_ruin(p)) + pine(p);
}

void fragment() {
	vec2 dot_at = UV * size;
	vec2 q = abs(dot_at - size * 0.5) - size * 0.5 + corner;
	float inside = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner;

	vec2 side = vec2(-ahead.y, ahead.x);
	float across = (dot_at.x - size.x * 0.5) / focus;
	float up = -(dot_at.y - hero_down) / focus;
	float forward = cos(pitch) + up * sin(pitch);
	vec3 way = vec3(ahead * forward + side * across, -sin(pitch) + up * cos(pitch));
	vec3 eye = vec3(hero - ahead * distance_away * cos(pitch), ground + distance_away * sin(pitch));
	float from = (eye.z - ground - 34.0) / max(-way.z, 0.05);
	float to = min((eye.z - ground + 28.0) / max(-way.z, 0.05), 460.0);
	float pace = (to - from) / float(STEPS);
	float t = from;
	for (int i = 0; i < STEPS; i++) {
		t += pace;
		vec3 at = eye + way * t;
		if (at.z < top(at.xy)) {
			break;
		}
	}
	float before = t - pace;
	for (int i = 0; i < 5; i++) {
		float half_way = (before + t) * 0.5;
		vec3 at = eye + way * half_way;
		if (at.z < top(at.xy)) {
			t = half_way;
		} else {
			before = half_way;
		}
	}
	vec2 p = (eye + way * t).xy;
	vec3 color = ground_color(p);
	float tree = pine(p);
	float lay = (top(p - 1.5) - top(p + 1.5)) * 0.12;
	if (tree > 0.0) {
		// lit from the left of the picture, as the mock was approved
		float turned = dot(vec2(pine(p + side * 0.6) - pine(p - side * 0.6), 0.0), vec2(1.0, 0.0));
		color = mix(vec3(0.184, 0.239, 0.176), vec3(0.318, 0.392, 0.278), smoothstep(-1.2, 1.2, turned));
	} else {
		color *= 1.0 + clamp(-lay, -0.5, 0.45);
		color = lay_road(color, p);
	}
	color = mix(vec3(0.075, 0.075, 0.070), color, known(p) * 0.94 + 0.06);
	COLOR = vec4(color, 1.0 - smoothstep(-1.0, 0.5, inside));
}
