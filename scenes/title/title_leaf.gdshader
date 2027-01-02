shader_type spatial;
// Grass, bushes and ivy of the ruin. Each tuft bends its own way, and a gust passes now and then.
render_mode cull_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_white;
uniform bool has_picture = false;
uniform vec3 foot = vec3(0.020, 0.026, 0.012);
uniform vec3 tip = vec3(0.13, 0.14, 0.065);
uniform float tall = 0.5;
uniform float wind = 0.06;
// The ivy brings its colors, and hangs from above.
uniform bool is_ivy = false;
uniform float still = 1.0;
uniform vec2 dark = vec2(-9.0, -1.5);

varying vec3 tint;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float seed = is_ivy ? floor(at.x * 9.0) + floor(at.y * 7.0) * 3.1 : root.x * 7.3 + root.z * 5.1;
	float high = is_ivy ? 0.35 : clamp(VERTEX.y / tall, 0.0, 1.0);
	float gust = 0.45 + 0.55 * sin(TIME * 0.37 + at.x * 0.35) * sin(TIME * 0.23 + 1.0);
	float sway = (sin(TIME * (1.3 + 0.5 * fract(seed * 0.37)) + seed) * 0.5 + sin(TIME * 3.1 + seed * 2.0) * 0.18 - 0.35) * (0.35 + gust) * wind * high * high * still;
	if (is_ivy) {
		sway *= 2.2;
	}
	VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(sway, 0.0, sway * 0.4);
	float chance = fract(sin(seed * 12.9898) * 43758.5453);
	tint = is_ivy ? COLOR.rgb * (0.6 + 0.6 * chance) : mix(foot, tip * mix(0.7, 1.3, chance), clamp(VERTEX.y / tall, 0.0, 1.0));
	tint *= mix(0.45, 1.0, smoothstep(dark.x, dark.y, at.x));
}

void fragment() {
	vec3 color = tint;
	if (has_picture) {
		vec4 image = texture(picture, UV);
		if (image.a < 0.4) {
			discard;
		}
		color *= 0.45 + dot(image.rgb, vec3(0.5));
	}
	ALBEDO = color;
	BACKLIGHT = color * 0.7;
	ROUGHNESS = 0.62;
	SPECULAR = 0.25;
}
