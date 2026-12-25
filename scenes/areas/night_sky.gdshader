shader_type spatial;
// Dome around the arena: moon behind torn clouds, over a red horizon.
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

uniform vec3 top_color : source_color = vec3(0.012, 0.016, 0.035);
uniform vec3 low_color : source_color = vec3(0.17, 0.055, 0.045);
uniform vec3 cloud_color : source_color = vec3(0.10, 0.11, 0.16);
uniform vec3 moon_direction = vec3(-0.35, 0.42, -0.84);

varying vec3 direction;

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

float clouds(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.1 + 7.0) * 0.27 + noise(p * 4.3 + 19.0) * 0.15 + noise(p * 9.1) * 0.08;
}

void vertex() {
	direction = VERTEX;
}

void fragment() {
	vec3 d = normalize(direction);
	float height = max(d.y, 0.0);
	vec3 sky = mix(low_color, top_color, smoothstep(0.0, 0.42, height));
	float to_moon = dot(d, normalize(moon_direction));
	float disc = smoothstep(0.9952, 0.9958, to_moon);
	float halo = pow(max(to_moon, 0.0), 60.0) * 0.45 + pow(max(to_moon, 0.0), 8.0) * 0.12;
	vec2 p = d.xz / (height + 0.18) * 1.4 + vec2(TIME * 0.006, 0.0);
	float cover = smoothstep(0.42, 0.75, clouds(p));
	vec2 cell = floor(d.xz / (height + 0.3) * 90.0);
	float star = step(0.9965, hash(cell)) * smoothstep(0.1, 0.4, height);
	sky += star * 0.5 * (1.0 - cover);
	sky += vec3(0.85, 0.90, 1.0) * disc * (0.75 + 0.25 * noise(d.xy * 60.0)) * 1.3 * (1.0 - cover * 0.6);
	sky += vec3(0.45, 0.55, 0.85) * halo;
	sky = mix(sky, cloud_color * (0.45 + 2.4 * halo) + low_color * 0.35 * (1.0 - height), cover * 0.75);
	ALBEDO = sky;
}
