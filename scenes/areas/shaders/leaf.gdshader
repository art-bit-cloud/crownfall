shader_type spatial;
// Needles, ferns, bushes and cloth: images with holes, light from both sides, wind, and no leaf in front of the lens.
render_mode cull_disabled;

uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float cut = 0.42;
uniform float saturation = 0.6;
uniform vec3 tint = vec3(0.86, 0.96, 1.05);
uniform float wind = 0.06;
// Cloth hangs from the top of the image; plants hold by the bottom.
uniform bool hangs = false;
uniform float glow_through = 0.35;

varying float tone;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tone = fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float loose = hangs ? UV.y * UV.y : clamp(VERTEX.y * 0.25, 0.0, 1.5);
	float gust = sin(TIME * 1.1 + at.x * 0.35 + at.z * 0.28) + 0.5 * sin(TIME * 2.3 + at.x * 0.9 + at.y * 1.3);
	VERTEX += vec3(gust * 0.7, 0.0, gust) * wind * loose;
}

void fragment() {
	vec4 image = texture(color_map, UV);
	float near = length(VERTEX);
	float dots = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (image.a < cut || near < mix(0.8, 2.6, dots)) {
		discard;
	}
	float grey = dot(image.rgb, vec3(0.30, 0.59, 0.11));
	ALBEDO = mix(vec3(grey), image.rgb, saturation) * tint * (0.75 + 0.5 * tone);
	BACKLIGHT = ALBEDO * glow_through;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
