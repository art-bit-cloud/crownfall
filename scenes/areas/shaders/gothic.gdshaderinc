// The finish of the night: the picture stays as the lights made it, with a little more shape in the dark and cold in the shadows.
// It is drawn before everything transparent, so effects, warnings, bars and light beams keep their own colors.
uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float saturation = 0.94;
uniform float contrast = 1.14;
uniform float middle = 0.22;
// Light given back to what the tonemapper would close to black.
uniform float toe = 0.55;
uniform vec3 cold = vec3(0.95, 0.99, 1.06);
uniform float corners = 0.13;
uniform float grain = 0.004;

const vec3 WEIGHTS = vec3(0.2126, 0.7152, 0.0722);

// Contrast as the eye sees it, on light that has not been through the tonemapper yet.
float lift(float light) {
	float seen = pow(clamp(light, 0.0, 1.0), 1.0 / 2.2);
	float bent = (seen - middle) * contrast + middle;
	bent = max(bent, seen * 0.95);
	bent = mix(bent, seen, smoothstep(0.45, 0.9, seen));
	return pow(bent / max(seen, 0.001), 2.2) * (1.0 + toe * exp(-light * 26.0));
}

float finish_edges(vec2 uv) {
	vec2 q = uv - 0.5;
	return 1.0 - corners * smoothstep(0.16, 0.52, dot(q, q) * 1.05);
}

float speck(vec2 pixel, float time) {
	return fract(sin(dot(floor(pixel) + floor(time * 24.0) * 7.13, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
}

vec3 gothic(vec3 color) {
	float light = dot(color, WEIGHTS);
	float high = max(color.r, max(color.g, color.b));
	float chroma = (high - min(color.r, min(color.g, color.b))) / max(high, 0.001);
	// Wine, gold, fire and crystal have strong color and keep all of it; the grey of the stone loses the little it has too much.
	vec3 done = mix(vec3(light), color, mix(saturation, 1.06, smoothstep(0.35, 0.70, chroma)));
	// Only the dark goes cold, and never over a warm color.
	float dark = exp(-light * 18.0) * (1.0 - smoothstep(0.0, 0.35, (color.r - color.b) / max(high, 0.001)));
	done *= mix(vec3(1.0), cold, dark);
	return max(done, vec3(0.0)) * lift(light);
}
