// What the marsh shares: soft noise that does not show squares, and the colours of its air.
const vec3 MARSH_HAZE = vec3(0.105, 0.138, 0.108);
const vec3 MARSH_GLOW = vec3(0.78, 0.52, 0.22);
// Where the sun is, seen from the arena. The same as the light Key of the scene.
const vec3 MARSH_SUN = vec3(0.427, 0.515, -0.743);

float marsh_hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float marsh_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(marsh_hash(i), marsh_hash(i + vec2(1, 0)), f.x), mix(marsh_hash(i + vec2(0, 1)), marsh_hash(i + vec2(1, 1)), f.x), f.y);
}

// Each layer turned, so that the grid of one hides the grid of the other.
float marsh_cloud(vec2 p) {
	const mat2 turn = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	float sum = marsh_noise(p) * 0.5;
	p = turn * p * 2.03 + 3.1;
	sum += marsh_noise(p) * 0.27;
	p = turn * p * 2.01 + 7.7;
	sum += marsh_noise(p) * 0.15;
	p = turn * p * 2.05 + 1.3;
	return sum + marsh_noise(p) * 0.08;
}
