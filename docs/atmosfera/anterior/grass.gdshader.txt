shader_type spatial;
render_mode cull_disabled;
// Marks the grass for the finish of the picture (gothic_grass.gdshader).
stencil_mode write, compare_always, 1;

uniform vec3 root_color : source_color = vec3(0.085, 0.095, 0.070);
uniform vec3 tip_color : source_color = vec3(0.34, 0.37, 0.27);
uniform vec3 dry_color : source_color = vec3(0.42, 0.37, 0.26);

varying float tone;
varying float rise;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	tone = fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453);
	rise = UV.y;
	float gust = sin(TIME * 1.5 + origin.x * 0.45 + origin.z * 0.35) * 0.6 + sin(TIME * 3.1 + origin.x * 1.7) * 0.25;
	VERTEX += vec3(gust, 0.0, gust * 0.6) * 0.07 * UV.y * UV.y;
	// Far blades sink into the ground instead of turning see-through, which the finish could not reach.
	VERTEX *= 1.0 - smoothstep(36.0, 46.0, distance(origin, CAMERA_POSITION_WORLD));
	// lit as the ground is
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.8));
}

void fragment() {
	vec3 tip = mix(tip_color, dry_color, smoothstep(0.55, 0.95, tone));
	ALBEDO = mix(root_color, tip, rise * rise * 0.9 + 0.1) * (0.7 + 0.5 * tone);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	BACKLIGHT = tip * 0.25 * rise;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	AO = 0.4 + 0.6 * rise;
}
