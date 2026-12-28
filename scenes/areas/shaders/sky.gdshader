shader_type spatial;
// Painted night all around, with slow clouds. The moon is drawn apart: sharp, and low enough to be seen.
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, depth_draw_never;

uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D moon : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 moon_direction = vec3(-0.55, 0.33, -0.77);
uniform float moon_radius = 0.105;
// Turn of the painting where its own moonlit clouds meet the moon.
uniform float turn = 0.0;
uniform float brightness = 1.0;
// Less than 1 takes the wine out of the clouds, but not out of the moon.
uniform float saturation = 1.0;
// A closed night: the foot of the sky is the haze that hides what is far, and the clouds go down. 0 leaves the painting as it is.
uniform float night = 0.0;
uniform vec3 haze = vec3(0.012, 0.016, 0.026);

// How much of the red of the painting turns into cold dusk. 0 leaves it as it is.
uniform float calm = 0.0;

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

void vertex() {
	direction = VERTEX;
}

void fragment() {
	vec3 d = normalize(direction);
	vec2 uv = vec2(atan(d.x, -d.z) / TAU + turn, acos(clamp(d.y, -1.0, 1.0)) / PI);
	vec2 p = d.xz / (abs(d.y) + 0.35);
	// The clouds drift: the painting is pushed by a slow noise.
	vec2 push = vec2(noise(p * 2.0 + TIME * 0.012), noise(p * 2.0 + 31.0 - TIME * 0.010)) - 0.5;
	uv += push * vec2(0.012, 0.008);
	vec3 sky = textureLod(panorama, uv, 0.0).rgb;
	float red = clamp((sky.r - max(sky.g, sky.b)) * 3.0, 0.0, 1.0) * calm;
	sky = mix(sky, vec3(0.30, 0.13, 0.20) * dot(sky, vec3(0.5)), red);
	// Finer grain than the image has.
	float detail = noise(p * 14.0 + push * 6.0) * 0.5 + noise(p * 33.0 + push * 9.0) * 0.3 + noise(p * 71.0) * 0.2;
	float light = dot(sky, vec3(0.33));
	sky = mix(vec3(dot(sky, vec3(0.30, 0.59, 0.11))) * vec3(0.94, 1.0, 1.12), sky, saturation);
	sky *= 0.80 + 0.42 * detail;
	vec3 m = normalize(moon_direction);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), m));
	vec3 up = cross(m, side);
	float facing = dot(d, m);
	vec2 q = vec2(-dot(d, side), dot(d, up)) / moon_radius;
	float veil = smoothstep(0.10, 0.45, light) * 0.6;
	sky += vec3(0.42, 0.52, 0.78) * (pow(max(facing, 0.0), 90.0) * 0.34 + pow(max(facing, 0.0), 14.0) * 0.08);
	if (facing > 0.0 && dot(q, q) < 1.0) {
		vec4 disc = textureLod(moon, vec2(q.x, -q.y) * 0.5 + 0.5, 0.0);
		// thin clouds pass in front of it
		float cloud = smoothstep(0.50, 0.80, noise(p * 5.0 + vec2(TIME * 0.02, 0.0)) * 0.65 + noise(p * 13.0 + TIME * 0.02) * 0.35);
		sky = mix(sky, disc.rgb * vec3(0.95, 1.0, 1.1) * 0.86, disc.a * (1.0 - 0.75 * cloud));
	}
	vec3 closed = sky * mix(0.40, 0.95, smoothstep(0.25, 0.7, dot(sky, vec3(0.33))));
	closed = mix(haze, closed, smoothstep(0.10, 0.34, d.y));
	ALBEDO = mix(sky, closed, night) * brightness;
}
