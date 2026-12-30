shader_type spatial;
// Shafts of low sun that pass between the dead trees.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
#include "marsh.gdshaderinc"
uniform float power = 0.10;
varying float number;

void vertex() {
	number = MODEL_MATRIX[3].x;
}

void fragment() {
	float edge = smoothstep(0.0, 0.5, UV.x) * smoothstep(1.0, 0.5, UV.x);
	float ends = smoothstep(0.0, 0.30, UV.y) * smoothstep(1.0, 0.45, UV.y);
	float dust = marsh_noise(vec2(UV.x * 7.0 + number + TIME * 0.05, UV.y * 0.8 + TIME * 0.03));
	// it goes away before the eye enters it
	ALBEDO = MARSH_GLOW;
	ALPHA = edge * ends * mix(0.35, 1.0, dust) * power * smoothstep(6.0, 16.0, -VERTEX.z);
}
