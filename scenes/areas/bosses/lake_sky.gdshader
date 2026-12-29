shader_type sky;
// A silver night with an enormous moon. Under the horizon it is the same sky turned over, so that the water shows it without a second draw.
uniform vec3 moon = vec3(0.38, 0.215, -0.87);
uniform sampler2D face : source_color, filter_linear_mipmap, repeat_disable;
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
	d.y = abs(d.y);
	vec3 m = normalize(moon);
	float near = max(dot(d, m), 0.0);
	vec3 color = mix(vec3(0.052, 0.070, 0.108), vec3(0.004, 0.006, 0.015), smoothstep(0.0, 0.5, d.y));
	color += vec3(0.42, 0.50, 0.66) * (pow(near, 8.0) * 0.10 + pow(near, 60.0) * 0.30);
	vec2 cell = floor(vec2(atan(d.x, d.z) * 90.0, d.y * 150.0));
	float star = step(0.985, hash(cell)) * hash(cell + 3.0);
	vec2 in_cell = fract(vec2(atan(d.x, d.z) * 90.0, d.y * 150.0)) - 0.5;
	color += vec3(0.5, 0.58, 0.7) * star * smoothstep(0.22, 0.02, length(in_cell)) * smoothstep(0.08, 0.3, d.y);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), m));
	vec2 q = vec2(-dot(d, side), dot(d, cross(m, side))) / 0.16;
	float disc = 0.0;
	if (dot(d, m) > 0.0 && dot(q, q) < 1.0) {
		vec4 seen = textureLod(face, vec2(q.x, -q.y) * 0.5 + 0.5, 0.0);
		disc = seen.a;
		color = mix(color, seen.rgb * vec3(0.60, 0.66, 0.76), seen.a);
	}
	vec2 p = d.xz / (d.y + 0.14);
	vec2 flow = vec2(TIME * 0.005, TIME * 0.002);
	float thick = cloud(p * vec2(0.8, 1.9) + flow);
	float edge = thick - cloud(p * vec2(0.8, 1.9) + flow + m.xz * 0.14);
	float cover = smoothstep(0.47, 0.74, thick) * smoothstep(0.015, 0.12, d.y);
	vec3 lit = mix(vec3(0.012, 0.017, 0.030), vec3(0.34, 0.40, 0.52), clamp(0.12 + edge * 3.0, 0.0, 1.0) * (0.25 + 0.75 * pow(near, 2.0)));
	COLOR = mix(color, lit, cover * mix(0.85, 0.45, disc));
}
