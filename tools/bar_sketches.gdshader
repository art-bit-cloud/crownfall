shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// Sketches of the bar over the enemies. Lengths in meters.

uniform int style = 0;
uniform vec2 size = vec2(2.2, 0.9);
uniform bool is_elite = true;
uniform float amount = 0.6;
uniform float lost = 0.75;
uniform vec3 blood : source_color = vec3(0.27, 0.05, 0.07);
uniform vec3 bright : source_color = vec3(0.60, 0.13, 0.13);
uniform vec3 pale : source_color = vec3(0.56, 0.36, 0.24);
uniform vec3 dark : source_color = vec3(0.05, 0.05, 0.06);
uniform vec3 empty : source_color = vec3(0.13, 0.07, 0.08);
uniform vec3 steel : source_color = vec3(0.44, 0.45, 0.48);
uniform vec3 gold : source_color = vec3(0.62, 0.47, 0.25);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

vec4 over(vec4 under, vec3 color, float a) {
	a = clamp(a, 0.0, 1.0);
	float all = a + under.a * (1.0 - a);
	return vec4((color * a + under.rgb * under.a * (1.0 - a)) / max(all, 0.0001), all);
}

float box(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

float gem(vec2 p, vec2 b) {
	return (abs(p.x) / b.x + abs(p.y) / b.y - 1.0) * min(b.x, b.y) * 0.75;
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

// What is inside of the bar at this share of the life.
vec3 life(float along, float light) {
	vec3 color = empty * mix(0.7, 1.2, light);
	color = mix(color, pale * 0.8, step(along, lost));
	return mix(color, mix(blood, bright, light), step(along, amount));
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * size;
	float s = max(fwidth(p.y), 0.0004) * 0.8;
	float k = is_elite ? 1.0 : 0.66;
	float w = is_elite ? 0.80 : 0.45;
	float along = p.x / (w * 2.0) + 0.5;
	vec4 c = vec4(0.0);
	#define IN(d) (1.0 - smoothstep(-s, s, d))

	if (style == 0) {
		// A thread: no frame, only a thin line over a soft shadow.
		float d = box(p, vec2(w, 0.017 * k));
		c = over(c, vec3(0.0), 0.62 * (1.0 - smoothstep(0.0, 0.05, d)));
		c = over(c, life(along, 0.55), IN(d));
		if (is_elite) {
			c = over(c, vec3(0.0), IN(gem(p - vec2(-w - 0.05, 0.0), vec2(0.05, 0.062))));
			c = over(c, gold, IN(gem(p - vec2(-w - 0.05, 0.0), vec2(0.033, 0.045))));
		}
	} else if (style == 1) {
		// A sword that loses its blood from the point to the guard.
		float from = -w + 0.27 * k;
		float reach = (p.x - from) / (w - from);
		float tall = 0.050 * k * mix(1.0, 0.72, clamp(reach, 0.0, 1.0)) * clamp((w - p.x) / (0.20 * k), 0.0, 1.0);
		float blade = max(abs(p.y) - tall, max(from - p.x, p.x - w));
		c = over(c, vec3(0.0), 0.5 * (1.0 - smoothstep(0.0, 0.04, blade)) * step(from, p.x));
		c = over(c, mix(steel * 1.15, steel * 0.55, step(p.y, 0.0)), IN(blade));
		float core = max(abs(p.y) - (tall - 0.013 * k), from - p.x);
		c = over(c, life(reach, p.y > 0.0 ? 0.75 : 0.12), IN(core));
		float grip = box(p - vec2(from - 0.10 * k, 0.0), vec2(0.10 * k, 0.017 * k));
		c = over(c, dark * (0.8 + 1.3 * step(0.5, fract((p.x + p.y * 0.6) / (0.032 * k)))), IN(grip));
		vec2 g = p - vec2(from, 0.0);
		g.x -= abs(g.y) * abs(g.y) * 2.4 / k;
		float guard = box(g, vec2(0.016 * k, 0.115 * k));
		vec3 metal = is_elite ? gold : steel;
		c = over(c, dark, IN(guard - 0.009));
		c = over(c, metal * (0.7 + 0.5 * step(0.0, p.y)), IN(guard));
		float pommel = gem(p - vec2(from - 0.225 * k, 0.0), vec2(0.040, 0.044) * k);
		c = over(c, dark, IN(pommel - 0.009));
		c = over(c, metal, IN(pommel));
	} else if (style == 2) {
		// A relic: a fine gold frame with finials and a stone in the middle.
		float d = box(p, vec2(w, 0.032 * k));
		vec3 metal = is_elite ? gold : steel * 0.8;
		c = over(c, vec3(0.0), 0.5 * (1.0 - smoothstep(0.0, 0.05, d)));
		c = over(c, metal * mix(0.55, 1.15, smoothstep(-0.05, 0.05, p.y)), IN(d - 0.017 * k));
		c = over(c, dark * 0.4, IN(d - 0.009 * k));
		c = over(c, life(along, smoothstep(-0.03, 0.03, p.y)), IN(d));
		vec2 q = vec2(abs(p.x) - w - 0.035 * k, p.y);
		float end = min(gem(q, vec2(0.050, 0.070) * k), gem(q - vec2(0.075 * k, 0.0), vec2(0.085, 0.016) * k));
		c = over(c, dark * 0.4, IN(end - 0.008));
		c = over(c, metal * (0.7 + 0.5 * step(0.0, p.y)), IN(end));
		if (is_elite) {
			vec2 m = vec2(abs(p.x), p.y - 0.055);
			float wing = max(gem(m - vec2(0.10, 0.0), vec2(0.17, 0.030)), -p.y + 0.045);
			float stone = gem(m, vec2(0.055, 0.075));
			c = over(c, dark * 0.4, IN(min(wing, stone) - 0.009));
			c = over(c, metal * (0.7 + 0.5 * step(0.055, p.y)), IN(min(wing, stone)));
			c = over(c, mix(blood, bright, step(0.0, m.y - p.x * 0.5)), IN(gem(m, vec2(0.034, 0.050))));
		}
	} else if (style == 3) {
		// Shards: slanted pieces that go out one by one.
		float count = is_elite ? 10.0 : 5.0;
		float lean = p.x - p.y * 0.55;
		float cell = (lean / (w * 2.0) + 0.5) * count;
		float id = floor(cell);
		float step_wide = w * 2.0 / count;
		float d = max((abs(fract(cell) - 0.5) - 0.5) * step_wide + 0.011, abs(p.y) - 0.040 * k);
		if (id >= 0.0 && id < count) {
			float full = clamp(amount * count - id, 0.0, 1.0);
			float had = clamp(lost * count - id, 0.0, 1.0);
			vec3 color = empty;
			color = mix(color, pale * 0.8, step(fract(cell), had));
			color = mix(color, mix(blood, bright, smoothstep(-0.04, 0.04, p.y)), step(fract(cell), full));
			c = over(c, vec3(0.0), 0.75 * IN(d - 0.009));
			c = over(c, color, IN(d));
			c = over(c, is_elite ? gold : steel, IN(max(d, abs(p.y + 0.040 * k) - 0.006)) * (is_elite ? 1.0 : 0.6));
		}
	} else if (style == 4) {
		// An arch over the head, like half a crown.
		float r = is_elite ? 0.78 : 0.50;
		float open = is_elite ? 0.86 : 0.78;
		vec2 q = p + vec2(0.0, r - 0.12);
		float turn = atan(q.x, q.y);
		float a = turn / (open * 2.0) + 0.5;
		float thin = 0.027 * k * smoothstep(0.0, 0.16, min(a, 1.0 - a));
		float d = max(abs(length(q) - r) - thin, (abs(turn) - open) * r);
		vec3 metal = is_elite ? gold : steel * 0.8;
		c = over(c, vec3(0.0), 0.5 * (1.0 - smoothstep(0.0, 0.045, d)));
		c = over(c, metal, IN(d - 0.012 * k));
		c = over(c, dark * 0.4, IN(d - 0.005 * k));
		c = over(c, life(a, smoothstep(-0.025, 0.025, length(q) - r)), IN(d));
		if (is_elite) {
			for (int i = -1; i <= 1; i++) {
				float at = float(i) * 0.26;
				vec2 t = mat2(vec2(cos(at), sin(at)), vec2(-sin(at), cos(at))) * q - vec2(0.0, r + 0.075);
				float tip = gem(t, i == 0 ? vec2(0.034, 0.085) : vec2(0.024, 0.056));
				c = over(c, dark * 0.4, IN(tip - 0.008));
				c = over(c, metal * (0.65 + 0.55 * step(0.0, t.x)), IN(tip));
			}
		}
	} else {
		// Embers: a torn stroke that burns where the life ends.
		float torn = noise(vec2(p.x * 26.0, 3.0)) * 0.020 + noise(p * vec2(60.0, 90.0)) * 0.014;
		float ends = smoothstep(0.0, 0.10, w - abs(p.x));
		float d = abs(p.y + (noise(vec2(p.x * 7.0, 9.0)) - 0.5) * 0.014) - (0.058 * k * ends - torn * k);
		c = over(c, vec3(0.0), 0.45 * (1.0 - smoothstep(0.0, 0.05, d)) * ends);
		c = over(c, empty * 0.7, IN(d));
		float core = d + 0.010 * k;
		float grain = noise(p * vec2(18.0, 70.0) + vec2(TIME * 0.4, 0.0));
		float ragged = along + (noise(p * 60.0) - 0.5) * 0.02;
		vec3 color = mix(blood * 0.75, bright, grain * 0.8);
		c = over(c, pale * 0.35, IN(core) * step(ragged, lost));
		c = over(c, color, IN(core) * step(ragged, amount));
		float hot = exp(-abs(ragged - amount) * w * 2.0 / 0.035);
		c = over(c, vec3(1.5, 0.62, 0.16), IN(core) * hot);
		c = over(c, vec3(1.2, 0.35, 0.08), 0.5 * hot * (1.0 - smoothstep(0.0, 0.07, d)));
		if (is_elite) {
			float line = abs(abs(p.y) - 0.080) - 0.004;
			c = over(c, gold, IN(line) * smoothstep(0.55, 0.05, abs(p.x)));
		}
	}
	ALBEDO = c.rgb;
	ALPHA = c.a;
}
