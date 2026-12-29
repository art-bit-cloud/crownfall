// The places where the ground was broken. scenes/effects/ground_scars.gd fills them.
// scars: x, z, radius and strength from 0 to 1. scar_floors: the height of the ground there, a number of its own and how hot it is.
uniform vec4 scars[8];
uniform vec4 scar_floors[8];
uniform int scar_count = 0;

vec2 scar_hash(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// x: how far from the middle, in radiuses. y: strength. z: which one. w: how hot.
vec4 scar_at(vec3 at) {
	vec4 found = vec4(9.0, 0.0, 0.0, 0.0);
	for (int i = 0; i < scar_count; i++) {
		float r = distance(at.xz, scars[i].xy) / scars[i].z;
		if (r < found.x && abs(at.y - scar_floors[i].x) < 1.6) {
			found = vec4(r, scars[i].w, scar_floors[i].yz);
		}
	}
	return found;
}

// A shallow bowl with a rim: whoever steps on it stays at the old height.
float scar_height(vec3 at) {
	vec4 scar = scar_at(at);
	float bowl = -0.20 * (1.0 - smoothstep(0.10, 0.78, scar.x));
	float rim = 0.16 * smoothstep(0.62, 0.86, scar.x) * (1.0 - smoothstep(0.86, 1.12, scar.x));
	return (bowl + rim) * scar.y;
}
