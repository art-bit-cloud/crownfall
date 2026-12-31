shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// Embers: a torn stroke that burns where the life ends. The elite has two fine lines of gold. Lengths in meters.

uniform vec2 size = vec2(1.8, 0.8);
uniform float half_width = 0.8;
uniform float thick = 1.0;
uniform bool is_elite = true;
uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform float lost : hint_range(0.0, 1.0) = 1.0;
uniform float seen : hint_range(0.0, 1.0) = 1.0;
// 1 right after a blow, then falls to 0.
uniform float struck : hint_range(0.0, 1.0) = 0.0;
// So that two bars are not torn in the same way.
uniform float luck = 0.0;
uniform vec3 blood : source_color = vec3(0.24, 0.045, 0.06);
uniform vec3 bright : source_color = vec3(0.60, 0.13, 0.13);
uniform vec3 pale : source_color = vec3(0.35, 0.22, 0.145);
uniform vec3 empty : source_color = vec3(0.10, 0.055, 0.06);
uniform vec3 gold : source_color = vec3(0.62, 0.47, 0.25);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

vec4 over(vec4 under, vec3 color, float a) {
	a = clamp(a, 0.0, 1.0);
	float all = a + under.a * (1.0 - a);
	return vec4((color * a + under.rgb * under.a * (1.0 - a)) / max(all, 0.0001), all);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * size;
	vec2 q = p + vec2(luck * 10.0, 0.0);
	float s = max(fwidth(p.y), 0.0004) * 0.8;
	float along = p.x / (half_width * 2.0) + 0.5;
	float torn = noise(vec2(q.x * 26.0, 3.0)) * 0.020 + noise(q * vec2(60.0, 90.0)) * 0.014;
	float ends = smoothstep(0.0, 0.10, half_width - abs(p.x));
	// Distance to the torn edge, negative inside.
	float d = abs(p.y + (noise(vec2(q.x * 7.0, 9.0)) - 0.5) * 0.014) - (0.058 * ends - torn) * thick;
	float inside = 1.0 - smoothstep(-s, s, d);
	float core = 1.0 - smoothstep(-s, s, d + 0.010 * thick);
	float ragged = along + (noise(q * 60.0) - 0.5) * 0.02;

	vec4 c = vec4(vec3(0.0), 0.45 * (1.0 - smoothstep(0.0, 0.05, d)) * ends);
	c = over(c, empty, inside * 0.72);
	c = over(c, pale, core * step(ragged, lost));
	float grain = noise(q * vec2(18.0, 70.0) + vec2(TIME * 0.4, 0.0));
	c = over(c, mix(blood, bright, grain * 0.8), core * step(ragged, amount));
	// It only burns after the first wound, and breathes a little.
	float hot = exp(-abs(ragged - amount) * half_width * 2.0 / 0.035) * (1.0 - smoothstep(0.985, 1.0, amount));
	// The less life, the more it burns.
	float wound = smoothstep(0.0, 0.015, 1.0 - amount);
	float heat = wound * clamp(mix(0.35, 1.0, 1.0 - amount) + struck * 0.35, 0.0, 1.2);
	hot *= (0.55 + 0.55 * heat) * (0.85 + 0.3 * (noise(vec2(TIME * 5.0, luck * 50.0)) - 0.5) + struck * 0.5);

	// A small flame over the burning point, that leans and tears as it goes up.
	vec2 f = vec2(p.x - (amount - 0.5) * half_width * 2.0, p.y) / thick;
	float tall = 0.05 + 0.13 * heat;
	float up = clamp(f.y / tall, 0.0, 1.0);
	float sway = (noise(vec2(f.y * 16.0 - TIME * 3.2, luck * 30.0)) - 0.5) * 0.07 * up;
	float tongue = 1.0 - smoothstep(0.35, 1.0, abs(f.x - sway) / (0.050 * (1.0 - up * 0.85)));
	tongue *= smoothstep(-0.01, 0.02, f.y) * (1.0 - smoothstep(0.55, 1.0, up + (noise(vec2(f.x * 40.0, f.y * 30.0 - TIME * 5.0)) - 0.5) * 0.7));
	c = over(c, mix(vec3(1.4, 0.55, 0.13), vec3(0.85, 0.16, 0.04), up), tongue * 0.75 * heat);
	c = over(c, vec3(1.5, 0.62, 0.16), core * hot);
	c = over(c, vec3(1.2, 0.35, 0.08), 0.5 * hot * (1.0 - smoothstep(0.0, 0.07, d)));
	// Sparks that go up from it and die on the way.
	for (int i = 0; i < 9; i++) {
		float id = float(i) + luck * 40.0;
		float pace = mix(0.55, 1.0, hash(vec2(id, 1.0)));
		float beat = TIME * pace + hash(vec2(id, 2.0));
		float age = fract(beat);
		float turn = floor(beat);
		float side = hash(vec2(id, turn)) - 0.5;
		vec2 at = vec2(side * 0.07 + side * age * 0.16 + sin(age * 7.0 + id) * 0.012, 0.01 + age * mix(0.14, 0.30, heat) * (0.6 + 0.4 * hash(vec2(turn, id))));
		float is_lit = step(float(i), heat * 9.0 - 1.0);
		float grown = 0.0075 * (1.0 - age * 0.7);
		float spark = 1.0 - smoothstep(grown * 0.4, grown + s, length((f - at) * vec2(1.0, 0.7)));
		c = over(c, mix(vec3(1.8, 0.95, 0.35), vec3(1.0, 0.22, 0.05), age), spark * is_lit * wound * (1.0 - age * age));
	}
	if (is_elite) {
		float line = abs(abs(p.y) - 0.080) - 0.004;
		c = over(c, gold, (1.0 - smoothstep(-s, s, line)) * smoothstep(0.55, 0.05, abs(p.x)));
	}
	ALBEDO = c.rgb;
	ALPHA = c.a * seen;
}
