shader_type spatial;
// Wax that ran over a piece and set: thick on top, in long drips down the sides.
render_mode blend_mix, depth_draw_opaque, cull_back;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float top = 6.0;
varying vec3 place;
varying vec3 side;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = normalize(NORMAL);
	VERTEX += NORMAL * 0.025;
}

void fragment() {
	float across = texture(noise, vec2(place.x * 0.55 + place.z * 0.48, place.y * 0.018)).r;
	float drops = texture(noise, vec2(place.x * 1.1 + place.z * 0.9, place.y * 0.09 + 0.4)).r;
	float run = across * 0.6 + drops * 0.4;
	float cover = smoothstep(0.485, 0.53, run + (fract(0.999 * clamp(place.y / top, 0.0, 1.0))) * 0.20 - 0.05 + smoothstep(0.45, 0.9, side.y) * 0.25);
	ALBEDO = mix(vec3(0.42, 0.33, 0.21), vec3(0.78, 0.69, 0.52), smoothstep(0.48, 0.68, run));
	ROUGHNESS = 0.42;
	SPECULAR = 0.5;
	EMISSION = vec3(0.10, 0.045, 0.012) * 0.5;
	ALPHA = cover;
}
