shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back, fog_disabled;

// The power that runs through a pair of wings, over their own paint: the veins of one color burn, and waves go from the back to the points.
// As a ghost it is a larger pair of light around the first one, seen only when they awake.

uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0, 0.4, 0.1);
/// What the color of the paint is multiplied by: the sum says how much that place burns.
uniform vec3 veins = vec3(1.0, -0.5, -0.5);
uniform float power = 0.3;
uniform bool is_ghost = false;
/// How much larger the ghost is.
uniform float reach = 0.0;

varying vec3 place;

void vertex() {
	place = VERTEX;
	if (is_ghost) {
		VERTEX.xy *= 1.0 + reach;
		VERTEX += NORMAL * 0.02;
	}
}

void fragment() {
	float far = length(place.xy);
	float edge = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float cloud = texture(noise, place.xy * 0.9 - vec2(0.0, TIME * 0.22)).r;
	float wave = pow(0.5 + 0.5 * sin(far * 7.0 - TIME * 3.0 + cloud * 3.0), 4.0);
	float light;
	if (is_ghost) {
		light = power * (0.10 + 0.55 * pow(edge, 1.6)) * smoothstep(0.25, 0.75, cloud + 0.25 * wave) * smoothstep(0.1, 0.5, far);
	} else {
		float vein = smoothstep(0.06, 0.35, dot(texture(paint, UV).rgb, veins));
		light = power * (vein * (0.55 + 1.6 * wave) + pow(edge, 3.0) * (0.35 + 0.9 * wave) + 0.06 * wave);
	}
	ALBEDO = mix(tint, vec3(1.0), 0.25 * wave * power) * light * 1.8;
}
