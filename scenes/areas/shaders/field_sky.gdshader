shader_type sky;
// The panorama of the owner. The picture has the horizon below its middle: here it comes to the horizon of the world.
uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_enable;
// Where the picture begins, in turns, so that its sun is in the place of the light.
uniform float turn = 0.0;
uniform float power = 1.0;
uniform vec3 haze : source_color = vec3(0.60, 0.70, 0.82);

// How much of it the clouds of bad weather close.
uniform float cover = 0.0;
// The light of the sun in the air around it, so that the sky behind a mountain is not darker than the mist before it. Nothing outside the open world.
uniform vec3 to_sun = vec3(0.0, 1.0, 0.0);
uniform vec3 glow = vec3(0.0);

float sky_hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float sky_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(sky_hash(i), sky_hash(i + vec2(1, 0)), f.x), mix(sky_hash(i + vec2(0, 1)), sky_hash(i + vec2(1, 1)), f.x), f.y);
}

void sky() {
	float up = asin(clamp(EYEDIR.y, -1.0, 1.0)) / (PI * 0.5);
	float around = atan(EYEDIR.x, -EYEDIR.z) / TAU + turn;
	// half a pixel inside, so that the top does not meet the bottom
	vec2 at = vec2(around, clamp(1.0 - max(up, 0.0), 0.001, 0.985));
	vec3 color = textureLod(panorama, at, AT_CUBEMAP_PASS ? 3.0 : 0.0).rgb;
	// the picture has no more than white: what is near it shines again
	float bright = max(color.r, max(color.g, color.b));
	color *= 1.0 + 1.6 * smoothstep(0.70, 1.0, bright);
	vec3 low = mix(haze, vec3(0.36, 0.40, 0.43), cover);
	if (cover > 0.0) {
		vec2 roof = EYEDIR.xz / (max(EYEDIR.y, 0.0) + 0.22) * 1.6 + 40.0;
		float heavy = sky_noise(roof) * 0.50 + sky_noise(roof * 2.3 + 7.0) * 0.26 + sky_noise(roof * 5.1 + 3.0) * 0.15 + sky_noise(roof * 11.0) * 0.09;
		vec3 closed = mix(vec3(0.115, 0.130, 0.150), vec3(0.40, 0.43, 0.46), smoothstep(0.28, 0.74, heavy));
		// the blue holes close one by one
		color = mix(color, closed, smoothstep(0.0, 0.45, cover * 1.45 - (1.0 - heavy) * 0.55 * (1.0 - cover)));
	}
	color = mix(low, color, smoothstep(-0.005, 0.085, up));
	if (AT_CUBEMAP_PASS && up < 0.0) {
		color = mix(low, vec3(0.09, 0.10, 0.05), smoothstep(0.0, -0.12, up));
	}
	if (!AT_CUBEMAP_PASS) {
		float sunny = max(dot(EYEDIR, to_sun), 0.0);
		// a wide band low over the land, where there is most air, and a small round light at the sun itself: high up the sky stays blue
		float side = max(dot(normalize(EYEDIR.xz + 0.0001), normalize(to_sun.xz + 0.0001)), 0.0);
		float band = (pow(side, 3.0) * 0.42 + pow(side, 12.0) * 0.42) * smoothstep(0.42, 0.06, up);
		color += glow * (band + pow(sunny, 20.0) * 0.28 + pow(sunny, 160.0) * 0.5);
	}
	COLOR = color * power;
}
