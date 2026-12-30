shader_type spatial;
// The castle beyond the woods: a dark shape that comes out of the haze, with a few lit windows. No light and no fog reach it.
render_mode unshaded, cull_back, fog_disabled, shadows_disabled, depth_draw_always;

#include "night.gdshaderinc"

uniform vec3 haze = vec3(0.012, 0.016, 0.026);
uniform float height = 76.0;
// How dark the towers are against the sky, and where they leave the haze.
uniform float share = 0.30;
uniform vec2 rise = vec2(0.42, 0.78);
uniform vec3 window_light = vec3(1.30, 0.62, 0.20);

varying vec3 place;
varying vec3 side;
varying float high;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	high = (place.y - MODEL_MATRIX[3].y) / height;
}

void fragment() {
	vec3 shape = haze * mix(1.0, share, smoothstep(rise.x, rise.y, high));
	// the moon touches one side of the towers
	shape += haze * 0.9 * max(dot(normalize(side), normalize(vec3(-0.60, 0.36, -0.72))), 0.0) * smoothstep(rise.x, rise.y, high);
	// Tall and narrow windows, few of them lit, only on the walls.
	vec2 wall = vec2(abs(side.x) > abs(side.z) ? place.z : place.x, place.y) / vec2(2.6, 4.2);
	vec2 cell = floor(wall);
	vec2 in_cell = abs(fract(wall) - 0.5);
	float lit = step(0.90, night_hash(cell + 3.0)) * step(abs(side.y), 0.35);
	float pane = smoothstep(0.17, 0.10, in_cell.x) * smoothstep(0.30, 0.22, in_cell.y);
	float beat = 0.85 + 0.15 * sin(TIME * 1.7 + cell.x * 9.0 + cell.y * 5.0);
	ALBEDO = shape + window_light * lit * pane * beat * smoothstep(0.50, 0.60, high) * smoothstep(0.86, 0.72, high);
	ALPHA = 1.0;
}
