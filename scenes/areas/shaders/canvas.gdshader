shader_type spatial;
// Old cloth of the tents: weave, seams, damp hem and patches.
render_mode cull_disabled;

varying vec3 local;
varying vec3 side;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float cloth(vec2 p) {
	return noise(p * vec2(1.4, 5.0)) * 0.5 + noise(p * vec2(6.0, 1.8)) * 0.3 + noise(p * 22.0) * 0.2;
}

void vertex() {
	local = VERTEX;
	side = NORMAL;
}

void fragment() {
	vec2 p = abs(side.x) > abs(side.z) ? vec2(local.z, local.y / max(abs(side.x), 0.4)) : vec2(local.x, local.y / max(abs(side.z), 0.4));
	float fold = cloth(p);
	float weave = 0.25 + 0.12 * (noise(p * vec2(90.0, 20.0)) - 0.5) + 0.12 * (noise(p * vec2(20.0, 90.0)) - 0.5);
	vec2 panel = vec2(0.85, 1.25);
	vec2 cell = fract(p / panel + vec2(0.3, 0.1)) * panel;
	float seam = 1.0 - smoothstep(0.012, 0.035, min(cell.x, cell.y));
	float patch_tone = hash(floor(p / panel + vec2(0.3, 0.1)));
	vec3 color = mix(vec3(0.150, 0.122, 0.090), vec3(0.27, 0.232, 0.175), fold) * (0.78 + 0.4 * patch_tone);
	color *= 0.8 + 0.5 * weave;
	color *= 1.0 - 0.6 * seam;
	float damp = smoothstep(0.75, 0.0, local.y + (fold - 0.5) * 0.6);
	color = mix(color, vec3(0.055, 0.060, 0.045), damp * 0.75);
	ALBEDO = color;
	BACKLIGHT = color * 0.5 * (1.0 - seam);
	float step_size = 0.03;
	vec2 slope = vec2(cloth(p + vec2(step_size, 0.0)) - fold, cloth(p + vec2(0.0, step_size)) - fold) / step_size;
	vec3 n = normalize(NORMAL);
	vec3 along = normalize(cross(n, abs(n.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	NORMAL = normalize(n + (along * slope.x + cross(along, n) * slope.y) * 0.10);
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
