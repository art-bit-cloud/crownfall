shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The wind around the legs: lines that turn and climb. The mesh is a tube, open at both ends, and UV.y is 1 on the ground.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(0.30, 0.92, 1.0);
uniform float power = 1.0;
/// How much is seen.
uniform float light = 0.0;
/// From 0 to 1: it opens and goes up.
uniform float undone = 0.0;

void vertex() {
	VERTEX.xz *= 1.0 + undone * 0.7;
	VERTEX.y += undone * 0.7;
}

void fragment() {
	float up = 1.0 - UV.y;
	float around = UV.x + up * 0.55;
	float broad = texture(noise, vec2(around * 1.0 + TIME * 0.95, up * 0.9 - TIME * 0.12)).r;
	float fine = texture(noise, vec2(around * 2.0 + TIME * 1.6, up * 2.6 + 0.4)).r;
	float line = smoothstep(0.56, 0.86, broad * 0.6 + fine * 0.45);
	// Where the tube turns away from the eye it would pile up as glass.
	float facing = smoothstep(0.10, 0.75, abs(dot(normalize(NORMAL), normalize(VIEW))));
	// Two lines that are always complete, so that the wind has a shape: each one climbs in one turn.
	float band = 0.0;
	for (int i = 0; i < 2; i++) {
		float turn = fract(UV.x - TIME * 1.1 + float(i) * 0.5);
		band += exp(-pow((up - 0.08 - turn * 0.72) / 0.026, 2.0)) * smoothstep(0.0, 0.3, turn) * smoothstep(1.0, 0.65, turn);
	}
	float ends = smoothstep(0.0, 0.12, up) * smoothstep(1.0, 0.55, up);
	ALBEDO = mix(tint, vec3(1.0), band * 0.5) * (line * 0.34 * ends + band * 0.95) * facing * light * power * (1.0 - undone);
}
