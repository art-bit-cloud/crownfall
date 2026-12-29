shader_type sky;
// The end of an afternoon that never ends: a low sun behind smoke, long clouds lit from below.
uniform vec3 sun = vec3(-0.42, 0.10, -0.90);
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float cloud(vec2 p) {
	float sum = 0.0; float part = 0.5;
	for (int i = 0; i < 5; i++) { sum += noise(p) * part; p = p * 2.03 + vec2(17.1, 9.2); part *= 0.5; }
	return sum;
}
void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 s = normalize(sun);
	float up = max(d.y, 0.0);
	float near = max(dot(d, s), 0.0);
	vec3 low = mix(vec3(0.30, 0.13, 0.065), vec3(1.05, 0.50, 0.17), pow(near, 3.0));
	vec3 color = mix(low, vec3(0.085, 0.055, 0.075), smoothstep(0.0, 0.55, up));
	color += vec3(1.0, 0.55, 0.2) * pow(near, 40.0) * 0.8;
	color += vec3(1.0, 0.72, 0.40) * smoothstep(0.9985, 0.9992, dot(d, s)) * 2.0;
	if (!AT_CUBEMAP_PASS || d.y > 0.0) {
		vec2 p = d.xz / (up + 0.16);
		float thick = cloud(p * vec2(0.9, 1.7) + vec2(TIME * 0.004, 0.0));
		float edge = thick - cloud(p * vec2(0.9, 1.7) + vec2(TIME * 0.004, 0.0) + s.xz * 0.16);
		float cover = smoothstep(0.42, 0.68, thick) * smoothstep(0.02, 0.16, d.y);
		vec3 lit = mix(vec3(0.075, 0.045, 0.05), vec3(1.0, 0.42, 0.14), clamp(0.18 + edge * 3.4, 0.0, 1.0) * (0.35 + 0.65 * near));
		color = mix(color, lit, cover * 0.88);
	}
	COLOR = mix(color, vec3(0.20, 0.095, 0.05), smoothstep(0.0, -0.25, d.y));
}
