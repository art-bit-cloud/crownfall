shader_type spatial;
// The sign of the rarity drawn on the ground with light: a fine line, a second one inside, a glow around and a wave that leaves now and then.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// The drawing reaches this far, in units of the sign.
const float REACH = 1.9;

uniform vec3 color = vec3(1.0);
uniform float power = 1.0;
uniform float open = 1.0;
uniform vec2 points[20];
uniform int amount = 20;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

// Distance to the outline, negative inside.
float outline(vec2 p) {
	float d = dot(p - points[0], p - points[0]);
	float s = 1.0;
	int j = amount - 1;
	for (int i = 0; i < amount; i++) {
		vec2 e = points[j] - points[i];
		vec2 w = p - points[i];
		vec2 b = w - e * clamp(dot(w, e) / dot(e, e), 0.0, 1.0);
		d = min(d, dot(b, b));
		bvec3 c = bvec3(p.y >= points[i].y, p.y < points[j].y, e.x * w.y > e.y * w.x);
		if (all(c) || !any(c)) {
			s = -s;
		}
		j = i;
	}
	return s * sqrt(d);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * REACH;
	float d = outline(p / mix(0.35, 1.0, open));
	float grain = textureLod(noise, p * 0.18 + vec2(TIME * 0.02, -TIME * 0.015), 2.5).r;
	float pixel = max(fwidth(p.x) + fwidth(p.y), 0.001);
	// Burnt into the stone: the line is worn here and there.
	float worn = mix(0.30, 1.0, smoothstep(0.25, 0.6, textureLod(noise, p * 0.55, 1.5).r));
	float line = (1.0 - smoothstep(0.006, 0.018 + pixel, abs(d))) * worn;
	float inner = 1.0 - smoothstep(0.004, 0.014 + pixel, abs(d + 0.15));
	// A glint runs along the line.
	float glint = pow(0.5 + 0.5 * cos(atan(p.y, p.x) - TIME * 1.6), 10.0);
	float glow = exp(-abs(d) * 6.0) * (0.03 + 0.30 * grain * grain);
	float wave_at = fract(TIME * 0.45);
	float wave = exp(-pow((d - wave_at * 0.7) * 22.0, 2.0)) * pow(1.0 - wave_at, 2.0) * 0.16;
	float flash = (1.0 - open) * exp(-dot(p, p) * 1.5) * 2.0;
	float light = line * (0.50 + 0.9 * glint) + inner * worn * 0.16 + glow + wave + flash;
	ALBEDO = (color + vec3(0.18) * line * glint) * light * power;
	ALPHA = (1.0 - smoothstep(REACH * 0.7, REACH, length(p))) * smoothstep(0.0, 0.25, open);
}
