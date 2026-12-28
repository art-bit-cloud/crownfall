shader_type spatial;
// What stands beyond the walls of the court: a dark shape against the sky, with mist at its foot. No light and no fog reach it, so that it never comes out brighter than the night.
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D color_map : source_color, filter_linear_mipmap, repeat_disable, hint_default_white;
uniform vec3 dark = vec3(0.0042, 0.0050, 0.0092);
uniform vec3 mist = vec3(0.017, 0.019, 0.034);
uniform float mist_top = 16.0;
// x, z and radius where the plain is open, for what is dug under it. 0 is no hole.
uniform vec3 hole = vec3(0.0);

varying float high;
varying float far;
varying vec3 own;

void vertex() {
	own = VERTEX;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	high = at.y;
	far = distance(at, CAMERA_POSITION_WORLD);
}

void fragment() {
	if (texture(color_map, UV).a < 0.42 || distance(own.xz, hole.xy) < hole.z) {
		discard;
	}
	float low = smoothstep(mist_top, -1.0, high);
	ALBEDO = mix(dark, mist, clamp(low * 0.85 + smoothstep(60.0, 190.0, far) * 0.35, 0.0, 1.0));
}
