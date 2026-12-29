shader_type spatial;
// The dark glass of the hall, which outside the ring becomes a lake one palm deep. What is under it is the image of what stands on it.
render_mode blend_mix, depth_draw_always, cull_back, fog_disabled;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
varying vec3 where;
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float wave(vec2 p) {
	return noise(p * 0.55 + TIME * 0.10) * 0.6 + noise(p * 1.7 - vec2(TIME * 0.16, TIME * 0.07)) * 0.3 + noise(p * 5.0 + TIME * 0.2) * 0.1;
}
void vertex() {
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float far = length(where.xz);
	float away = distance(where, CAMERA_POSITION_WORLD);
	float wet = smoothstep(12.2, 17.0, far + (noise(where.xz * 0.5) - 0.5) * 3.0);
	vec2 slope = vec2(wave(where.xz + vec2(0.12, 0.0)) - wave(where.xz - vec2(0.12, 0.0)), wave(where.xz + vec2(0.0, 0.12)) - wave(where.xz - vec2(0.0, 0.12)));
	float calm = exp(-away * 0.018);
	vec2 push = slope * wet * vec2(0.05, 0.16) * mix(0.35, 1.0, calm);
	vec3 seen = textureLod(screen, SCREEN_UV + push, wet * 0.6).rgb;
	// The inlay of the ballroom: a star of silver threads between the rings, worn away toward the water.
	float line = fwidth(where.x) + fwidth(where.z);
	float turn = atan(where.z, where.x) / TAU;
	float spoke = abs(fract(turn * 16.0) - 0.5) / 16.0 * TAU * far;
	float petal = abs(far - (7.2 + 2.6 * cos(turn * TAU * 8.0)));
	float thin = 0.022 + line * 0.7;
	float worn = smoothstep(0.30, 0.55, noise(where.xz * 1.3));
	float seam = max(smoothstep(thin, thin * 0.3, spoke) * step(3.0, far) * step(far, 11.4), smoothstep(thin * 1.8, thin * 0.6, petal)) * worn * exp(-line * 9.0);
	float ring = (smoothstep(0.05, 0.03, abs(far - 11.4)) + smoothstep(0.05, 0.03, abs(far - 11.8)) + smoothstep(0.04, 0.02, abs(far - 3.0))) * (1.0 - wet);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float keeps = mix(mix(0.50, 0.46, wet), 0.94, fresnel);
	vec3 deep = mix(vec3(0.010, 0.011, 0.014), vec3(0.008, 0.016, 0.026), wet);
	EMISSION = (deep + seen * keeps) * (1.0 - clamp(ring + seam * 0.35, 0.0, 1.0));
	ALBEDO = vec3(0.20, 0.19, 0.16) * clamp(ring + seam * 0.35, 0.0, 1.0);
	METALLIC = clamp(ring, 0.0, 1.0) * 0.8;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-slope.x * 0.5 * wet, 1.0, -slope.y * 0.5 * wet)), 0.0)).xyz);
	ROUGHNESS = mix(0.24, 0.12, wet);
	SPECULAR = 0.4 * (1.0 - wet);
}
