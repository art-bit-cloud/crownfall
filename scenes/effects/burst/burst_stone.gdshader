shader_type spatial;
render_mode cull_disabled;
// Stone that a blow throws: everything comes from the age, so nothing is computed for each piece outside the graphics card.
// INSTANCE_CUSTOM: two numbers of its own, the kind (0 pebble that is pulled up, 1 thrown, 2 plate that stands up) and how far from the middle.

uniform sampler2D stone_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 heart;
uniform float radius = 6.0;
uniform float age = 0.0;
// Seconds of the preparation.
uniform float wait = 0.5;
uniform vec3 hot : source_color = vec3(1.0, 0.62, 0.20);

varying float tone;
varying float heat;
varying vec3 own_place;
varying float root;

vec3 luck(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453) - 0.5;
}

vec3 turned(vec3 v, vec3 axis, float angle) {
	return v * cos(angle) + cross(axis, v) * sin(angle) + axis * dot(axis, v) * (1.0 - cos(angle));
}

void vertex() {
	float a = INSTANCE_CUSTOM.x;
	float b = INSTANCE_CUSTOM.y;
	tone = b;
	VERTEX += luck(floor(VERTEX * 8.0 + 0.5) + a * 97.0) * vec3(0.44, 0.34, 0.44);
	root = 0.5 - VERTEX.y;
	if (INSTANCE_CUSTOM.z > 1.5) {
		// A plate is broken to a point, and leans to one side.
		float top = clamp(VERTEX.y + 0.5, 0.0, 1.0);
		VERTEX.xz *= mix(1.15, 0.28 + 0.35 * b, top);
		VERTEX.x += (a - 0.5) * 0.7 * top;
	}
	own_place = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)) + a * 7.0;
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 body = mat3(MODEL_MATRIX) * VERTEX;
	vec3 out_way = normalize(vec3(at.x - heart.x, 0.0, at.z - heart.z) + vec3(0.0001));
	vec3 axis = normalize(vec3(a - 0.5, b - 0.5, fract(a * 7.0) - 0.5));
	heat = 0.0;
	if (INSTANCE_CUSTOM.z < 0.5) {
		// The weight leaves it, little by little, and the blow throws it out.
		float t = clamp((age - a * 0.5 * wait) / (wait * (1.0 - a * 0.5)), 0.0, 1.0);
		float late = max(age - wait, 0.0);
		at += -out_way * t * t * 0.7 + vec3(0.0, t * t * (0.5 + 1.7 * b), 0.0);
		at += out_way * (1.0 - exp(-late * 5.0)) * (2.0 + 2.5 * a) + vec3(0.0, late * 2.0 - 9.0 * late * late, 0.0);
		body = turned(body, axis, age * (3.0 + 5.0 * b)) * smoothstep(0.0, 0.25, t);
		body *= step(heart.y - 0.3, at.y);
	} else if (INSTANCE_CUSTOM.z < 1.5) {
		float t = age - wait;
		float up = 3.4 + 5.2 * b;
		float run = 1.6 + 5.0 * a;
		// It falls, jumps once, low, and stays.
		float first = 2.0 * up / 18.0;
		float second = first + 2.0 * up * 0.28 / 18.0;
		float s = clamp(t, 0.0, second);
		float high = s < first ? up * s - 9.0 * s * s : up * 0.28 * (s - first) - 9.0 * (s - first) * (s - first);
		at += out_way * run * (min(s, first) + max(s - first, 0.0) * 0.4) + vec3(0.0, max(high, 0.0), 0.0);
		body = turned(body, axis, (6.0 + 9.0 * a) * s);
		float gone = smoothstep(1.7 + 0.7 * a, 2.5 + 0.7 * a, t);
		at.y -= gone * 0.5;
		body *= step(0.0, t) * (1.0 - gone);
		heat = exp(-t * 3.2);
	} else {
		// The plates stand up in a ring that runs outward, hold, and lie down again.
		float t = age - wait - INSTANCE_CUSTOM.w * 0.13;
		float s = clamp(t / 0.16, 0.0, 1.0);
		float up = 1.0 + 2.2 * pow(s - 1.0, 3.0) + 1.2 * pow(s - 1.0, 2.0);
		float down = smoothstep(0.55 + 0.35 * a, 1.25 + 0.5 * a, t);
		vec3 hinge = normalize(cross(out_way, vec3(0.0, 1.0, 0.0)));
		body = turned(body, hinge, -0.45 * up + 0.9 * down);
		at.y += mix(-1.3, 0.0, up) - down * 1.2;
		body *= step(0.0, t) * step(down, 0.98);
		heat = exp(-max(t, 0.0) * 2.4);
	}
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at + body, 1.0)).xyz;
}

void fragment() {
	vec3 flat_side = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	NORMAL = dot(flat_side, VIEW) < 0.0 ? -flat_side : flat_side;
	vec3 stone = texture(stone_a, own_place.xz * 0.5 + own_place.y * 0.31).rgb;
	float grain = dot(stone, vec3(0.333));
	ALBEDO = stone * (0.7 + 0.7 * tone);
	// The gold stays at the root, where the floor opened, and climbs by the veins.
	vec3 v = own_place * 2.6;
	float vein = 1.0 - smoothstep(0.0, 0.10, abs(sin(v.x * 1.7 + sin(v.y * 2.3) * 1.3 + v.z) * 0.6 + sin(v.y * 1.9 - v.x) * 0.4));
	float low = smoothstep(0.45, 1.0, root);
	EMISSION = hot * heat * (low * low * 1.5 + vein * (0.25 + low) * 1.6);
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
}
