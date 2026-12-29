shader_type spatial;
render_mode cull_disabled;

#include "night.gdshaderinc"
#include "scars.gdshaderinc"

uniform vec3 root_color : source_color = vec3(0.110, 0.120, 0.080);
uniform vec3 tip_color : source_color = vec3(0.330, 0.375, 0.220);
uniform vec3 moss_color : source_color = vec3(0.235, 0.300, 0.190);
uniform vec3 dry_color : source_color = vec3(0.420, 0.365, 0.240);

varying float tone;
varying float rise;
varying vec2 where;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	where = origin.xz;
	tone = fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453);
	rise = UV.y;
	float gust = sin(TIME * 1.5 + origin.x * 0.45 + origin.z * 0.35) * 0.6 + sin(TIME * 3.1 + origin.x * 1.7) * 0.25;
	VERTEX += vec3(gust, 0.0, gust * 0.6) * 0.07 * UV.y * UV.y;
	// Far blades sink into the ground instead of turning see-through.
	VERTEX *= 1.0 - smoothstep(36.0, 46.0, distance(origin, CAMERA_POSITION_WORLD));
	if (scar_count > 0) {
		vec4 scar = scar_at(origin);
		VERTEX *= 1.0 - scar.y * smoothstep(1.15, 0.85, scar.x + tone * 0.15);
	}
	// lit as the ground is
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.72));
}

void fragment() {
	// Whole patches change together, as real grass does, and a few blades are dead.
	float patch_tone = night_noise(where * 0.28) * 0.65 + night_noise(where * 1.1) * 0.35;
	vec3 tip = mix(moss_color, tip_color, smoothstep(0.30, 0.70, patch_tone));
	tip = mix(tip, dry_color, smoothstep(0.62, 1.0, tone * 0.6 + patch_tone * 0.5) * 0.8);
	ALBEDO = mix(root_color, tip, rise * rise * 0.85 + 0.1) * (0.70 + 0.45 * tone);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	BACKLIGHT = tip * 0.42 * rise;
	ROUGHNESS = mix(0.80, 0.55, rise * damp);
	SPECULAR = 0.20;
	AO = 0.35 + 0.65 * rise;
	AO_LIGHT_AFFECT = 0.35;
}
