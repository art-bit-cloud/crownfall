shader_type spatial;
// A banner on a tower of the valley, torn at the end.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 tint = vec3(0.085, 0.022, 0.026);
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

void vertex() {
	float free = UV.x;
	VERTEX.y += (sin(free * 7.0 - TIME * 4.1 + MODEL_MATRIX[3].x) * 0.10 + sin(free * 12.0 - TIME * 6.3) * 0.04 - free * 0.22) * free;
	VERTEX.x -= free * free * 0.12 * (0.5 + 0.5 * sin(TIME * 0.7));
}

void fragment() {
	if (UV.x > 0.72 + 0.28 * texture(noise, vec2(UV.y * 0.9, 0.3)).r) {
		discard;
	}
	ALBEDO = tint * (0.75 + 0.35 * sin(UV.x * 7.0 - TIME * 4.1));
}
