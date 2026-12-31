// What time does to a surface. One tone and one shine over the whole body is what makes it look like clay: here the dirt, the grease
// and the rubbing change from place to place, in large stains and in small ones.

float wear_hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float wear_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(wear_hash(i), wear_hash(i + vec2(1, 0)), f.x), mix(wear_hash(i + vec2(0, 1)), wear_hash(i + vec2(1, 1)), f.x), f.y);
}

// x: large stains, y: small ones, from 0 to 1.
vec2 wear(vec2 uv) {
	return vec2(smoothstep(0.25, 0.75, wear_noise(uv * 21.0) * 0.65 + wear_noise(uv * 57.0) * 0.35),
			smoothstep(0.22, 0.78, wear_noise(uv * 150.0) * 0.6 + wear_noise(uv * 390.0) * 0.4));
}
