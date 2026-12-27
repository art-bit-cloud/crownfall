shader_type sky;
// Never seen: only what metal and wet stone reflect. Cold light around, the moon on its side and dark ground below.

uniform vec3 moon_direction = vec3(-0.60, 0.50, -0.72);

void sky() {
	vec3 d = EYEDIR;
	vec3 color = mix(vec3(0.150, 0.172, 0.205), vec3(0.046, 0.055, 0.072), smoothstep(0.0, 0.7, d.y));
	color *= 0.75 + 0.5 * sin(d.x * 5.0 + sin(d.z * 4.0) * 1.5) * sin(d.y * 6.0 + d.z * 3.0);
	color = mix(color, vec3(0.058, 0.055, 0.053), smoothstep(0.02, -0.15, d.y));
	float moon = max(dot(d, normalize(moon_direction)), 0.0);
	color += vec3(0.72, 0.82, 1.0) * (pow(moon, 60.0) * 0.7 + pow(moon, 8.0) * 0.12);
	COLOR = color;
}
