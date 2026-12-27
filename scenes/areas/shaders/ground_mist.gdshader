shader_type fog;
// Mist that lies on the ground and drifts. Low enough to leave enemies and blows in sight.

uniform float thickness = 0.10;
uniform vec3 tint : source_color = vec3(0.70, 0.78, 0.90);
uniform float bottom = 0.0;
uniform float height = 1.3;

float hash3(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(0.0, 1.0, fract(p));
	vec2 e = vec2(0.0, 1.0);
	return mix(mix(mix(hash3(i), hash3(i + e.yxx), f.x), mix(hash3(i + e.xyx), hash3(i + e.yyx), f.x), f.y),
			mix(mix(hash3(i + e.xxy), hash3(i + e.yxy), f.x), mix(hash3(i + e.xyy), hash3(i + e.yyy), f.x), f.y), f.z);
}

void fog() {
	vec3 at = WORLD_POSITION;
	vec3 drift = vec3(TIME * 0.22, 0.0, TIME * 0.13);
	float smoke = noise3(at * vec3(0.16, 0.5, 0.16) + drift * 0.5) * 0.6 + noise3(at * vec3(0.55, 1.1, 0.55) + drift) * 0.4;
	float low = 1.0 - clamp((at.y - bottom) / height, 0.0, 1.0);
	vec2 rim = smoothstep(vec2(0.0), vec2(0.12), UVW.xz) * smoothstep(vec2(1.0), vec2(0.88), UVW.xz);
	DENSITY = thickness * low * low * smoothstep(0.40, 0.72, smoke) * rim.x * rim.y;
	ALBEDO = tint;
}
