shader_type spatial;
// Pieces of the floor that a blow threw up. Six-sided slabs that each instance breaks in its own way.

uniform sampler2D stone_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.98, 0.95, 0.90);
// A stone that flies: the picture goes with it.
uniform bool is_loose = false;
instance uniform float age = 9.0;
instance uniform float gone = 0.0;

varying vec3 place;
varying float tone;

vec3 luck(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453) - 0.5;
}

void vertex() {
	float own = INSTANCE_CUSTOM.x;
	tone = INSTANCE_CUSTOM.y;
	VERTEX += luck(floor(VERTEX * 8.0 + 0.5) + own * 97.0) * vec3(0.42, 0.30, 0.42);
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// They jump out of the ground, the nearest first, pass their place and fall back to it.
	float t = clamp((age - INSTANCE_CUSTOM.z * 0.10) / 0.30, 0.0, 1.0);
	float up = 1.0 + 2.4 * pow(t - 1.0, 3.0) + 1.4 * pow(t - 1.0, 2.0);
	world.y -= (1.0 - up) * 0.9 + gone * 1.1;
	place = is_loose ? VERTEX * 1.2 + 3.0 : world;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	vec3 flat_side = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	NORMAL = dot(flat_side, VIEW) < 0.0 ? -flat_side : flat_side;
	vec3 side = abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (is_loose) {
		side = vec3(0.0, 1.0, 0.0);
	}
	vec2 uv = side.y > 0.55 ? place.xz : side.x > side.z ? place.zy : place.xy;
	vec4 stone = texture(stone_a, uv * 0.55 + tone * 3.0);
	ALBEDO = stone.rgb * tint * (0.62 + 0.55 * tone) * mix(0.75, 1.15, smoothstep(0.2, 0.8, side.y));
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
}
