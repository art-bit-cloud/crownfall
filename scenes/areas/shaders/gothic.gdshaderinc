// The finish of the night: little color, cold stone, deep shadows and dark corners.
// It is drawn before everything transparent, so effects, warnings, bars and light beams keep their own colors.
uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float saturation = 0.18;
uniform float contrast = 1.65;
uniform float middle = 0.22;
uniform vec3 cold = vec3(0.965, 1.0, 1.045);
uniform float corners = 0.28;
uniform float grain = 0.018;

const vec3 WEIGHTS = vec3(0.2126, 0.7152, 0.0722);

float shine(vec3 color) {
	return dot(color, WEIGHTS);
}

// Contrast as the eye sees it, on light that has not been through the tonemapper yet. The darkest parts keep some shape.
float lift(float light) {
	float seen = pow(min(light, 1.0), 1.0 / 2.2);
	float bent = (seen - middle) * contrast + middle;
	bent = max(bent, seen * 0.76);
	bent = mix(bent, seen, smoothstep(0.55, 1.0, seen));
	return pow(bent / max(seen, 0.001), 2.2);
}

float far(vec2 uv, mat4 inverse_projection) {
	float depth = texture(depth_map, uv).r;
	if (depth <= 0.000001) {
		return -1.0;
	}
	vec4 view = inverse_projection * vec4(uv * 2.0 - 1.0, depth, 1.0);
	return -view.z / view.w;
}

float finish_edges(vec2 uv) {
	vec2 q = uv - 0.5;
	return 1.0 - corners * smoothstep(0.16, 0.52, dot(q, q) * 1.05);
}

float speck(vec2 pixel, float time) {
	return fract(sin(dot(floor(pixel) + floor(time * 24.0) * 7.13, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
}

vec3 gothic(vec3 color, float away) {
	float light = shine(color);
	float high = max(color.r, max(color.g, color.b));
	float low = min(color.r, min(color.g, color.b));
	float chroma = (high - low) / max(high, 0.001);
	// Capes, embers and lava are what is left of the color; eyes, crystals and runes shine by themselves.
	float red = smoothstep(0.35, 0.95, (color.r - max(color.g, color.b) * 0.75) / max(color.r, 0.001) * 1.35) * smoothstep(0.40, 0.85, chroma);
	float shines = smoothstep(0.55, 0.90, chroma) * smoothstep(0.55, 1.2, high);
	float left = mix(saturation, 0.62, smoothstep(22.0, 75.0, away));
	// Fire still warms the stone around it.
	left = max(left, 0.52 * smoothstep(0.15, 0.6, (color.r - color.b) / max(high, 0.001)));
	// Crystal, runes and enchanted metal near the hero. Moonlit stone never gets this blue.
	shines = max(shines, smoothstep(0.46, 0.66, chroma) * smoothstep(0.02, 0.10, high) * step(color.r, color.b) * (1.0 - smoothstep(16.0, 30.0, away)));
	left = mix(left, 1.0, shines);
	left = mix(left, 1.2, red);
	vec3 plain = light * mix(cold, vec3(1.0), max(red, shines));
	return max(mix(plain, color, left), vec3(0.0)) * lift(light);
}
