shader_type sky;
// Dusk over the circus: heavy blue clouds and a last pale light behind the great tent.
uniform vec3 last_light = vec3(0.10, 0.05, -1.0);
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float cloud(vec2 p) {
	float sum = 0.0; float part = 0.5;
	for (int i = 0; i < 5; i++) { sum += noise(p) * part; p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.05 + vec2(17.1, 9.2); part *= 0.5; }
	return sum;
}
void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 s = normalize(last_light);
	float up = max(d.y, 0.0);
	float near = pow(max(dot(normalize(vec3(d.x, d.y * 1.6, d.z)), s), 0.0), 3.0);
	vec3 color = mix(vec3(0.165, 0.200, 0.250), vec3(0.034, 0.055, 0.090), smoothstep(0.0, 0.50, up));
	color += vec3(0.86, 0.52, 0.30) * near * exp(-up * 5.0) * 0.85;
	if (!AT_CUBEMAP_PASS || d.y > 0.0) {
		vec2 p = d.xz / (up + 0.14) * vec2(0.55, 0.95) + vec2(TIME * 0.004, 0.0);
		float thick = cloud(p);
		float lit = thick - cloud(p + s.xz * 0.18);
		float cover = smoothstep(0.34, 0.56, thick) * smoothstep(0.015, 0.14, d.y);
		vec3 shade = mix(vec3(0.026, 0.040, 0.066), vec3(0.120, 0.160, 0.215), clamp(0.34 + lit * 4.0, 0.0, 1.0));
		shade += vec3(0.62, 0.34, 0.18) * near * exp(-up * 3.5) * clamp(0.35 + lit * 3.0, 0.0, 1.0);
		color = mix(color, shade, cover * 0.86);
	}
	color *= mix(0.34, 0.80, near * exp(-up * 3.0));
	COLOR = mix(color, vec3(0.05, 0.06, 0.075), smoothstep(0.0, -0.2, d.y));
}
